import 'package:digimama_app/app.dart';
import 'package:digimama_app/core/database/digimama_database.dart';
import 'package:digimama_app/core/notifications/antenatal_reminder_planner.dart';
import 'package:digimama_app/core/notifications/local_reminder_service.dart';
import 'package:digimama_app/shared/providers/app_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

void _setPhoneViewport(WidgetTester tester) {
  tester.view.physicalSize = const Size(393, 844);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    GoogleFonts.config.allowRuntimeFetching = false;
    await DigiMamaDatabase.instance.initialize(forceInMemory: true);
  });

  setUp(() async {
    await DigiMamaDatabase.instance.deleteAllUserData();
  });

  testWidgets('Onboarding welcome renders and can skip into Home Dashboard', (
    WidgetTester tester,
  ) async {
    _setPhoneViewport(tester);
    await tester.pumpWidget(
      const ProviderScope(child: DigiMamaApp(skipSplashForTesting: true)),
    );
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Hi there, I am Asha'), findsOneWidget);
    expect(find.textContaining('Welcome to DigiMama'), findsOneWidget);
    expect(find.text('Get Started'), findsOneWidget);

    await tester.tap(find.text('Skip'));
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('DigiMama'), findsOneWidget);
    expect(find.bySemanticsLabel('DigiMama logo'), findsOneWidget);
    expect(find.text('Hello, Sarah'), findsOneWidget);
    expect(find.text('Baby growth\nOverview'), findsOneWidget);
    // Insight cards sit at the bottom of Home (no Mind Dump / tracker cards).
    expect(find.text('Mind Dump'), findsNothing);
    expect(find.text('Baby Growth'), findsOneWidget);
    // Onboarding no longer asks for a due date; Home asks instead.
    expect(find.text('How far along are you?'), findsOneWidget);
  });

  testWidgets('Home dashboard navigates to Asha companion and sends message', (
    WidgetTester tester,
  ) async {
    _setPhoneViewport(tester);
    await tester.pumpWidget(
      const ProviderScope(
        child: DigiMamaApp(
          skipOnboardingForTesting: true,
          skipSplashForTesting: true,
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));

    final ashaTap = find.bySemanticsLabel('Open Asha companion');
    await tester.tap(ashaTap);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.bySemanticsLabel('Back'), findsOneWidget);
    expect(find.bySemanticsLabel('Live video chat with Asha'), findsOneWidget);
    expect(find.bySemanticsLabel('Explore topics'), findsOneWidget);

    // Video button starts a live call with Asha; End call returns.
    await tester.tap(find.bySemanticsLabel('Live video chat with Asha'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.bySemanticsLabel('End call'), findsOneWidget);
    expect(find.textContaining('LIVE'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('End call'));
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }
    expect(find.bySemanticsLabel('End call'), findsNothing);

    await tester.tap(find.bySemanticsLabel('Explore topics'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('Nutrition guidance'), findsOneWidget);

    await tester.tap(find.text('Nutrition guidance'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.textContaining('dodo or nakati'), findsOneWidget);
  });

  testWidgets(
    '5-tab bottom navigation switches across Learn, Care, Journey, and Profile',
    (WidgetTester tester) async {
      _setPhoneViewport(tester);
      await tester.pumpWidget(
        const ProviderScope(
          child: DigiMamaApp(
            skipOnboardingForTesting: true,
            skipSplashForTesting: true,
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('DigiMama').hitTestable(), findsOneWidget);
      expect(
        find.bySemanticsLabel('DigiMama logo').hitTestable(),
        findsOneWidget,
      );

      await tester.tap(find.bySemanticsLabel('Connect').first);
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Community'), findsOneWidget);
      expect(find.text('Insurance'), findsOneWidget);

      // Switch to Insurance tab and verify Savings Tracker & Policy Application
      await tester.tap(find.text('Insurance'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      expect(find.text('Maternal Savings Tracker'), findsOneWidget);
      expect(find.text('Apply for Medical Health Policy'), findsOneWidget);

      await tester.tap(find.bySemanticsLabel('Care').first);
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Dr. Grace Nambasa'), findsOneWidget);
      expect(find.text('DigiMama').hitTestable(), findsNothing);

      await tester.tap(find.bySemanticsLabel('Journey').first);
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('CARELOOP'), findsOneWidget);
      expect(find.text('DigiMama').hitTestable(), findsNothing);

      await tester.tap(find.bySemanticsLabel('Profile').first);
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Request private help'), findsOneWidget);
      expect(find.text('DigiMama').hitTestable(), findsNothing);

      // Switch language to Luganda in Profile and verify live UI update across Profile & Home
      await tester.tap(find.text('Oluganda'));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Obuyambi bwa Maama'), findsOneWidget);
      expect(find.text('OLULIMI'), findsOneWidget);

      await tester.tap(find.bySemanticsLabel('Awaka').first);
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Oli otya, Sarah'), findsOneWidget);
      expect(find.text('Wiiki 16 · Ekitundu 2'), findsOneWidget);
      // Insight cards follow the language too.
      expect(find.text('Wiiki 16 · Obunene bwa ova'), findsOneWidget);
    },
  );

  testWidgets(
    'Home dashboard renders cleanly under 1.5x accessibility text scale',
    (WidgetTester tester) async {
      _setPhoneViewport(tester);
      await tester.pumpWidget(
        const ProviderScope(
          child: MediaQuery(
            data: MediaQueryData(
              size: Size(393, 844),
              textScaler: TextScaler.linear(1.5),
            ),
            child: DigiMamaApp(
              skipOnboardingForTesting: true,
              skipSplashForTesting: true,
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Hello, Sarah'), findsOneWidget);
    },
  );

  testWidgets('Antenatal reminder pops up as an in-app banner', (
    WidgetTester tester,
  ) async {
    _setPhoneViewport(tester);
    await tester.pumpWidget(
      const ProviderScope(
        child: DigiMamaApp(
          skipOnboardingForTesting: true,
          skipSplashForTesting: true,
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));

    final container = ProviderScope.containerOf(
      tester.element(find.byType(DigiMamaShell)),
    );
    container
        .read(manualReminderProvider.notifier)
        .state = ScheduledReminderPlan(
      id: 42,
      title: 'Iron & folic acid',
      body: 'Time for today\'s tablet.',
      scheduledAt: DateTime.now(),
      channelId: 'digimama_daily',
      category: ReminderCategory.medication,
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('ASHA REMINDER'), findsOneWidget);
    expect(find.text('Iron & folic acid'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.close_rounded));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Iron & folic acid'), findsNothing);
  });
}
