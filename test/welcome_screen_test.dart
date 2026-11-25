import 'package:customer_app/features/onboarding/welcome_screen.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:localization/localization.dart';

Widget _wrap(Widget child) {
  final router = GoRouter(
    initialLocation: '/',
    routes: [
      GoRoute(path: '/', builder: (context, state) => child),
      GoRoute(
        path: '/login',
        builder: (context, state) => const Scaffold(body: Text('Login Screen Content')),
      ),
    ],
  );
  return MaterialApp.router(
    routerConfig: router,
    theme: RaftarTheme.light,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('CustomerWelcomeScreen renders 3 slides and navigates to login', (tester) async {
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(_wrap(const CustomerWelcomeScreen()));
    await tester.pumpAndSettle();

    // 1. Verify Slide 1
    expect(find.text('Move Anything\nAnywhere'), findsOneWidget);
    expect(find.text('Book reliable transport\nfor your goods with ease.'), findsOneWidget);
    expect(find.text('Next'), findsOneWidget);
    expect(find.text('Skip'), findsWidgets);

    // 2. Tap Next -> Slide 2
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();

    expect(find.text('Real-Time\nLive Tracking'), findsOneWidget);
    expect(
      find.text('Track your shipment every step of the way\nwith live GPS and accurate arrival times.'),
      findsOneWidget,
    );
    expect(find.text('Live GPS Tracking'), findsOneWidget);
    expect(find.text('ETA: 12 min'), findsOneWidget);
    expect(find.text('Next'), findsOneWidget);

    // 3. Tap Next -> Slide 3
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();

    expect(find.text('Verified Drivers &\nTransparent Fares'), findsOneWidget);
    expect(
      find.text('Affordable upfront pricing with\n100% background-verified partner drivers.'),
      findsOneWidget,
    );
    expect(find.text('Verified Drivers'), findsOneWidget);
    expect(find.text('Fixed Upfront Fares'), findsOneWidget);
    expect(find.text('Get Started'), findsOneWidget);
    expect(find.text('Already have an account? Log In'), findsOneWidget);

    // 4. Tap Get Started -> Login Screen
    await tester.tap(find.text('Get Started'));
    await tester.pumpAndSettle();

    expect(find.text('Login Screen Content'), findsOneWidget);
  });

  testWidgets('Skip button navigates directly to login from first slide', (tester) async {
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(_wrap(const CustomerWelcomeScreen()));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Skip').first);
    await tester.pumpAndSettle();

    expect(find.text('Login Screen Content'), findsOneWidget);
  });
}
