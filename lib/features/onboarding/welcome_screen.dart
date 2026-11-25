import 'package:customer_app/app/router/routes.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// Data model representing an onboarding step.
class _OnboardingSlide {
  final Widget artwork;
  final String title;
  final String subtitle;

  const _OnboardingSlide({
    required this.artwork,
    required this.title,
    required this.subtitle,
  });
}

/// Customer Welcome / Onboarding Screen with 3 interactive slides
/// matching Image 2 reference design with animated pagination dots.
class CustomerWelcomeScreen extends StatefulWidget {
  const CustomerWelcomeScreen({super.key});

  @override
  State<CustomerWelcomeScreen> createState() => _CustomerWelcomeScreenState();
}

class _CustomerWelcomeScreenState extends State<CustomerWelcomeScreen> {
  final PageController _pageController = PageController();
  int _currentPage = 0;

  static const List<_OnboardingSlide> _slides = [
    // Slide 1: Move Anything Anywhere
    _OnboardingSlide(
      artwork: RaftarCustomerWelcomeArt(),
      title: 'Move Anything\nAnywhere',
      subtitle: 'Book reliable transport\nfor your goods with ease.',
    ),
    // Slide 2: Real-Time Live Tracking
    _OnboardingSlide(
      artwork: _RaftarTrackingWelcomeArt(),
      title: 'Real-Time\nLive Tracking',
      subtitle: 'Track your shipment every step of the way\nwith live GPS and accurate arrival times.',
    ),
    // Slide 3: Verified Drivers & Transparent Fares
    _OnboardingSlide(
      artwork: _RaftarSecurityWelcomeArt(),
      title: 'Verified Drivers &\nTransparent Fares',
      subtitle: 'Affordable upfront pricing with\n100% background-verified partner drivers.',
    ),
  ];

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _onNext() {
    if (_currentPage < _slides.length - 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeInOut,
      );
    } else {
      context.go(Routes.login);
    }
  }

  void _onSkip() {
    context.go(Routes.login);
  }

  @override
  Widget build(BuildContext context) {
    final isLastPage = _currentPage == _slides.length - 1;

    return Scaffold(
      backgroundColor: RaftarColors.white,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: RaftarSpacing.xl),
          child: Column(
            children: [
              const SizedBox(height: RaftarSpacing.md),

              // Top row: Brand Logo and Skip shortcut
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const RaftarLogo(
                    height: 38,
                    onNavyPanel: false,
                  ),
                  if (!isLastPage)
                    TextButton(
                      onPressed: _onSkip,
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      child: const Text(
                        'Skip',
                        style: TextStyle(
                          color: RaftarColors.textSecondary,
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                        ),
                      ),
                    )
                  else
                    const SizedBox(width: 48),
                ],
              ),

              // Middle: Swipeable PageView with 3 Onboarding Slides
              Expanded(
                child: PageView.builder(
                  controller: _pageController,
                  itemCount: _slides.length,
                  onPageChanged: (index) {
                    setState(() {
                      _currentPage = index;
                    });
                  },
                  itemBuilder: (context, index) {
                    final slide = _slides[index];
                    return Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Spacer(),
                        // Hero Artwork
                        slide.artwork,
                        const Spacer(),
                        // Title
                        Text(
                          slide.title,
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                                fontSize: 28,
                                fontWeight: FontWeight.w800,
                                color: RaftarColors.navy,
                                height: 1.2,
                              ),
                        ),
                        const SizedBox(height: RaftarSpacing.md),
                        // Subtitle
                        Text(
                          slide.subtitle,
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                color: RaftarColors.textSecondary,
                                fontSize: 15,
                                height: 1.4,
                              ),
                        ),
                        const SizedBox(height: RaftarSpacing.sm),
                      ],
                    );
                  },
                ),
              ),

              const SizedBox(height: RaftarSpacing.md),

              // Pagination Dots: Interactive & Animated (Active green pill + 2 dots)
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(_slides.length, (index) {
                  final isActive = index == _currentPage;
                  return GestureDetector(
                    onTap: () {
                      _pageController.animateToPage(
                        index,
                        duration: const Duration(milliseconds: 350),
                        curve: Curves.easeInOut,
                      );
                    },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 250),
                      curve: Curves.easeInOut,
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                      width: isActive ? 24 : 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: isActive ? RaftarColors.green : RaftarColors.borderStrong,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  );
                }),
              ),

              const SizedBox(height: RaftarSpacing.xl),

              // Green Primary Action Button
              RaftarButton(
                label: isLastPage ? 'Get Started' : 'Next',
                onPressed: _onNext,
              ),

              const SizedBox(height: RaftarSpacing.sm),

              // Secondary Button / Login Link
              TextButton(
                onPressed: _onSkip,
                child: Text(
                  isLastPage ? 'Already have an account? Log In' : 'Skip',
                  style: const TextStyle(
                    color: RaftarColors.textSecondary,
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                  ),
                ),
              ),

              const SizedBox(height: RaftarSpacing.md),
            ],
          ),
        ),
      ),
    );
  }
}

/// Hero artwork for Slide 2: Real-Time Live GPS Tracking
class _RaftarTrackingWelcomeArt extends StatelessWidget {
  const _RaftarTrackingWelcomeArt();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 240,
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Background soft radar glow circle
          Positioned(
            top: 20,
            child: Container(
              width: 190,
              height: 190,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    RaftarColors.green.withValues(alpha: 0.16),
                    RaftarColors.primaryContainer.withValues(alpha: 0.05),
                  ],
                ),
              ),
            ),
          ),
          // Radar concentric outer ring
          Positioned(
            top: 40,
            child: Container(
              width: 150,
              height: 150,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: RaftarColors.green.withValues(alpha: 0.25),
                  width: 1.5,
                ),
              ),
            ),
          ),
          // Radar concentric inner ring
          Positioned(
            top: 65,
            child: Container(
              width: 100,
              height: 100,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: RaftarColors.green.withValues(alpha: 0.4),
                  width: 1.5,
                ),
              ),
            ),
          ),
          // City skyline silhouette in soft background
          Positioned(
            bottom: 60,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                _buildBuilding(35, 75),
                const SizedBox(width: 5),
                _buildBuilding(50, 105),
                const SizedBox(width: 6),
                _buildBuilding(35, 85),
                const SizedBox(width: 8),
                _buildBuilding(45, 95),
              ],
            ),
          ),
          // Delivery truck hero
          const Positioned(
            bottom: 10,
            left: 20,
            right: 20,
            child: RaftarHeroTruck(height: 150, isDark: false),
          ),
          // Floating Live GPS status badge (top right)
          Positioned(
            top: 25,
            right: 20,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.12),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: const BoxDecoration(
                      color: RaftarColors.green,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 6),
                  const Text(
                    'Live GPS Tracking',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: RaftarColors.navy,
                    ),
                  ),
                ],
              ),
            ),
          ),
          // Floating ETA pill badge (top left)
          Positioned(
            top: 45,
            left: 20,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
              decoration: BoxDecoration(
                color: RaftarColors.navy,
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.15),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.navigation_rounded,
                    color: RaftarColors.green,
                    size: 14,
                  ),
                  SizedBox(width: 6),
                  Text(
                    'ETA: 12 min',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  static Widget _buildBuilding(double width, double height) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: const Color(0xFFE2E8F0).withValues(alpha: 0.7),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
      ),
    );
  }
}

/// Hero artwork for Slide 3: Verified Drivers & Transparent Fares
class _RaftarSecurityWelcomeArt extends StatelessWidget {
  const _RaftarSecurityWelcomeArt();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 240,
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Background soft warm circle glow
          Positioned(
            top: 20,
            child: Container(
              width: 190,
              height: 190,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    RaftarColors.primaryContainer.withValues(alpha: 0.4),
                    Colors.white.withValues(alpha: 0.05),
                  ],
                ),
              ),
            ),
          ),
          // Verified Shield in center background
          Positioned(
            top: 30,
            child: Container(
              width: 76,
              height: 76,
              decoration: BoxDecoration(
                color: RaftarColors.green.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: const Center(
                child: Icon(
                  Icons.shield_rounded,
                  size: 46,
                  color: RaftarColors.green,
                ),
              ),
            ),
          ),
          // Delivery truck hero
          const Positioned(
            bottom: 10,
            left: 20,
            right: 20,
            child: RaftarHeroTruck(height: 150, isDark: false),
          ),
          // Floating Verified Partner pill (top right)
          Positioned(
            top: 25,
            right: 18,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.12),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.verified_user_rounded,
                    color: RaftarColors.green,
                    size: 16,
                  ),
                  SizedBox(width: 6),
                  Text(
                    'Verified Drivers',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: RaftarColors.navy,
                    ),
                  ),
                ],
              ),
            ),
          ),
          // Floating Upfront Fares badge (top left)
          Positioned(
            top: 45,
            left: 18,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
              decoration: BoxDecoration(
                color: RaftarColors.navy,
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.15),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.currency_rupee_rounded,
                    color: RaftarColors.green,
                    size: 15,
                  ),
                  SizedBox(width: 4),
                  Text(
                    'Fixed Upfront Fares',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
