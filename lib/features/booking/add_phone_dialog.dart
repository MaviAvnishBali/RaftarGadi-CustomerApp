import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:repositories/repositories.dart';

/// Collects and verifies a mobile number for a Google sign-in account.
/// Pops with the verified number, or null when cancelled.
class AddPhoneDialog extends ConsumerStatefulWidget {
  const AddPhoneDialog({super.key});

  @override
  ConsumerState<AddPhoneDialog> createState() => _AddPhoneDialogState();
}

class _AddPhoneDialogState extends ConsumerState<AddPhoneDialog> {
  final _number = TextEditingController();
  final _code = TextEditingController();
  bool _codeSent = false;
  bool _busy = false;
  String? _error;

  String get _phone => '+91${_number.text.trim()}';

  @override
  void dispose() {
    _number.dispose();
    _code.dispose();
    super.dispose();
  }

  Future<void> _next() async {
    if (!RegExp(r'^[6-9][0-9]{9}$').hasMatch(_number.text.trim())) {
      setState(() => _error = 'Enter a 10-digit mobile number.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    final repo = ref.read(authRepositoryProvider);
    final verifying = _codeSent;
    final result = verifying
        ? await repo.addPhone(_phone, _code.text.trim())
        : await repo.requestOtp(_phone);
    if (!mounted) return;
    result.match(
      (failure) => setState(() {
        _busy = false;
        _error = failure.message;
      }),
      (_) {
        if (verifying) {
          Navigator.pop(context, _phone);
        } else {
          setState(() {
            _busy = false;
            _codeSent = true;
          });
        }
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Add your phone number'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text('Your driver needs it to reach you.'),
          const SizedBox(height: RaftarSpacing.md),
          TextField(
            controller: _number,
            enabled: !_codeSent,
            keyboardType: TextInputType.phone,
            maxLength: 10,
            decoration: const InputDecoration(prefixText: '+91 ', hintText: 'Mobile number'),
          ),
          if (_codeSent)
            TextField(
              controller: _code,
              keyboardType: TextInputType.number,
              maxLength: 6,
              decoration: const InputDecoration(hintText: 'Code sent to your phone'),
            ),
          if (_error != null)
            Text(_error!, style: const TextStyle(color: RaftarColors.error)),
        ],
      ),
      actions: [
        TextButton(
          onPressed: _busy ? null : () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        if (_codeSent)
          TextButton(
            onPressed: _busy ? null : () => setState(() => _codeSent = false),
            child: const Text('Change number'),
          ),
        FilledButton(
          onPressed: _busy ? null : _next,
          child: Text(_codeSent ? 'Verify' : 'Send code'),
        ),
      ],
    );
  }
}
