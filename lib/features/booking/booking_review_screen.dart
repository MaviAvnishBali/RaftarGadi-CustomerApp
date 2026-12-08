import 'package:customer_app/app/router/routes.dart';
import 'package:customer_app/features/booking/add_phone_dialog.dart';
import 'package:customer_app/features/booking/booking_draft_controller.dart';
import 'package:customer_app/features/bookings/bookings_screen.dart';
import 'package:customer_app/session/session_controller.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:repositories/repositories.dart';
import 'package:shared_models/shared_models.dart';
import 'package:shared_widgets/shared_widgets.dart';

/// Booking step 3: review pickup/drop, the fare breakdown, and confirm — which
/// creates the booking through `BookingRepository`.
class BookingReviewScreen extends ConsumerStatefulWidget {
  const BookingReviewScreen({super.key});

  @override
  ConsumerState<BookingReviewScreen> createState() =>
      _BookingReviewScreenState();
}

class _BookingReviewScreenState extends ConsumerState<BookingReviewScreen> {
  bool _busy = false;
  final _code = TextEditingController();
  List<Map<String, dynamic>> _offers = [];
  Map<String, dynamic>? _quote;
  String? _appliedCode;
  String? _promoError;
  bool _applying = false;

  @override
  void initState() {
    super.initState();
    _loadPrice();
    _loadOffers();
  }

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _loadOffers() async {
    final result = await ref.read(couponRepositoryProvider).getMyOffers();
    if (!mounted) return;
    // Offers are a convenience: a typed code still works if this fails.
    result.match((_) {}, (offers) => setState(() => _offers = offers));
  }

  /// Asks the server for the price, with [code] when one is being applied.
  Future<void> _loadPrice([String? code]) async {
    final draft = ref.read(bookingDraftControllerProvider);
    final vehicle = draft.selectedVehicle;
    final fare = draft.fare;
    if (vehicle == null || fare == null || !draft.hasRoute) return;
    setState(() {
      _applying = true;
      _promoError = null;
    });
    final result = await ref.read(couponRepositoryProvider).quote(
          vehicleTypeId: vehicle.id,
          pickup: draft.pickup!,
          drop: draft.drop!,
          distanceKm: fare.distanceKm,
          durationMinutes: fare.durationMinutes,
          couponCode: code,
        );
    if (!mounted) return;
    setState(() {
      _applying = false;
      result.match(
        (failure) => _promoError = failure.message,
        (quote) {
          _quote = quote;
          _appliedCode = quote['couponCode'] as String?;
        },
      );
    });
  }

  void _removeCode() {
    _code.clear();
    setState(() => _appliedCode = null);
    _loadPrice();
  }

  String _offerLabel(Map<String, dynamic> offer) {
    final value = (offer['discountValue'] as num).toStringAsFixed(0);
    final cap = offer['maxDiscount'] as num?;
    final off = offer['discountType'] == 'FLAT'
        ? '₹$value off'
        : '$value% off up to ₹${cap?.toStringAsFixed(0)}';
    return '${offer['code']} • $off';
  }

  Widget _promoSection(BuildContext context) {
    return RaftarCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Promo code', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: RaftarSpacing.sm),
          if (_appliedCode != null)
            Row(
              children: [
                const Icon(Icons.check_circle_rounded, color: RaftarColors.primary),
                const SizedBox(width: RaftarSpacing.sm),
                Expanded(child: Text('$_appliedCode applied')),
                TextButton(onPressed: _removeCode, child: const Text('Remove')),
              ],
            )
          else ...[
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _code,
                    textCapitalization: TextCapitalization.characters,
                    decoration: const InputDecoration(hintText: 'Enter code'),
                  ),
                ),
                const SizedBox(width: RaftarSpacing.sm),
                OutlinedButton(
                  onPressed: _applying
                      ? null
                      : () {
                          final code = _code.text.trim();
                          if (code.isNotEmpty) _loadPrice(code);
                        },
                  child: const Text('Apply'),
                ),
              ],
            ),
            Wrap(
              spacing: RaftarSpacing.sm,
              children: [
                for (final offer in _offers)
                  ActionChip(
                    label: Text(_offerLabel(offer)),
                    onPressed: _applying ? null : () => _loadPrice(offer['code'] as String),
                  ),
              ],
            ),
          ],
          if (_promoError != null)
            Padding(
              padding: const EdgeInsets.only(top: RaftarSpacing.sm),
              child: Text(_promoError!, style: const TextStyle(color: RaftarColors.error)),
            ),
        ],
      ),
    );
  }

  Future<void> _confirm() async {
    final user = ref.read(sessionControllerProvider).user;
    // 'g_…' marks a Google account that has no phone number yet.
    if (user != null && user.phone.startsWith('g_')) {
      final phone = await showDialog<String>(
        context: context,
        barrierDismissible: false,
        builder: (_) => const AddPhoneDialog(),
      );
      if (phone == null || !mounted) return;
      await ref
          .read(sessionControllerProvider.notifier)
          .updateUser(user.copyWith(phone: phone, isPhoneVerified: true));
      if (!mounted) return;
    }
    setState(() => _busy = true);
    final customerId = ref.read(sessionControllerProvider).user?.id ?? 'usr_1';
    final result = await ref
        .read(bookingDraftControllerProvider.notifier)
        .confirm(
          customerId,
          couponCode: _appliedCode,
        );
    if (!mounted) return;
    setState(() => _busy = false);

    result.match(
      (failure) => RaftarFeedback.showSnackbar(
        context,
        message: failure.message,
        status: RaftarStatus.error,
      ),
      (booking) {
        ref.read(bookingDraftControllerProvider.notifier).reset();
        ref.invalidate(bookingsProvider);
        context.go('${Routes.bookingConfirmed}?id=${booking.id}');
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final draft = ref.watch(bookingDraftControllerProvider);
    final quoted = _quote?['totalFare'] as num?;
    final fare = quoted == null
        ? draft.fare
        : draft.fare?.copyWith(
            serverTotal: quoted.toDouble(),
            toll: (_quote!['tollAmount'] as num?)?.toDouble() ?? 0,
            discount: (_quote!['discountAmount'] as num).toDouble(),
          );

    return Scaffold(
      appBar: AppBar(title: const Text('Review booking')),
      body: ListView(
        padding: const EdgeInsets.all(RaftarSpacing.lg),
        children: [
          if (draft.pickup != null && draft.drop != null)
            TripMap(
              pickupLat: draft.pickup!.location.latitude,
              pickupLng: draft.pickup!.location.longitude,
              dropLat: draft.drop!.location.latitude,
              dropLng: draft.drop!.location.longitude,
            ),
          const SizedBox(height: RaftarSpacing.xl),
          RaftarCard(
            child: Column(
              children: [
                _RouteRow(
                  icon: Icons.trip_origin_rounded,
                  title: draft.pickup?.title ?? '',
                  subtitle: draft.pickup?.formattedAddress ?? '',
                ),
                const Divider(height: RaftarSpacing.xl),
                _RouteRow(
                  icon: Icons.location_on_rounded,
                  title: draft.drop?.title ?? '',
                  subtitle: draft.drop?.formattedAddress ?? '',
                ),
              ],
            ),
          ),
          const SizedBox(height: RaftarSpacing.xl),
          if (draft.selectedVehicle != null) _promoSection(context),
          const SizedBox(height: RaftarSpacing.xl),
          Text(
            'Fare breakdown',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: RaftarSpacing.md),
          if (fare != null) _FareBreakdown(fare: fare),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(RaftarSpacing.lg),
          child: RaftarButton(
            // Only the server knows the toll, so there is nothing to confirm without its price.
            label: _quote == null
                ? (_applying ? 'Getting price…' : 'Retry price')
                : 'Confirm • ₹${fare!.payable.toStringAsFixed(0)}',
            icon: _quote == null ? Icons.refresh_rounded : Icons.check_rounded,
            isLoading: _busy,
            // Wait for the price in flight so the button never confirms an old one.
            onPressed: _applying ? null : (_quote == null ? _loadPrice : _confirm),
          ),
        ),
      ),
    );
  }
}

class _RouteRow extends StatelessWidget {
  const _RouteRow({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: RaftarColors.primary, size: 20),
        const SizedBox(width: RaftarSpacing.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: Theme.of(context).textTheme.titleSmall),
              Text(subtitle, style: Theme.of(context).textTheme.bodySmall),
            ],
          ),
        ),
      ],
    );
  }
}

class _FareBreakdown extends StatelessWidget {
  const _FareBreakdown({required this.fare});

  final FareEstimate fare;

  double get _fees => fare.serverTotal == null
      ? 0
      : fare.serverTotal! -
          fare.toll -
          (fare.baseFare + fare.distanceFare + fare.timeFare) * fare.surgeMultiplier;

  @override
  Widget build(BuildContext context) {
    return RaftarCard(
      child: Column(
        children: [
          _row(context, 'Base fare', fare.baseFare),
          _row(context, 'Distance (${fare.distanceKm} km)', fare.distanceFare),
          _row(context, 'Time (${fare.durationMinutes} min)', fare.timeFare),
          if (_fees > 0.5) _row(context, 'Fees, tax and minimum fare', _fees),
          if (fare.toll > 0) _row(context, 'Highway toll (estimated)', fare.toll),
          if (fare.discount > 0) _row(context, 'Promo discount', -fare.discount),
          const Divider(height: RaftarSpacing.xl),
          _row(context, 'To pay in cash', fare.payable, emphasize: true),
        ],
      ),
    );
  }

  Widget _row(
    BuildContext context,
    String label,
    double amount, {
    bool emphasize = false,
  }) {
    final style = emphasize
        ? Theme.of(context).textTheme.titleMedium
        : Theme.of(context).textTheme.bodyMedium;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: RaftarSpacing.xs),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: style),
          Text('${amount < 0 ? '−' : ''}₹${amount.abs().toStringAsFixed(0)}', style: style),
        ],
      ),
    );
  }
}
