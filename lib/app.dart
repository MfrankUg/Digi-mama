import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'core/design_system/digimama_widgets.dart';
import 'core/design_system/floating_asha_sos.dart';
import 'core/localization/tr.dart';
import 'core/notifications/reminder_pop_host.dart';
import 'core/theme/digimama_theme.dart';
import 'features/asha/asha_mind_dump_screen.dart';
import 'features/asha/asha_notebook_screen.dart';
import 'features/asha/asha_screen.dart';
import 'features/baby_growth/baby_growth_screen.dart';
import 'features/care_navigation/care_screen.dart';
import 'features/connect/connect_screen.dart';
import 'features/dashboard/home_screen.dart';
import 'features/empowerment/empowerment_screen.dart';
import 'features/insights/insights_screen.dart';
import 'features/learning/learning_screen.dart';
import 'features/maternal_journey/care_journey_screen.dart';
import 'features/nutrition/nutrition_screen.dart';
import 'features/onboarding/onboarding_screen.dart';
import 'features/profile/profile_support_screen.dart';
import 'features/settings/voice_packs_screen.dart';
import 'features/sos/sos_screen.dart';
import 'features/splash/splash_screen.dart';
import 'shared/providers/app_providers.dart';

class _AppRouteObserver extends NavigatorObserver {
  _AppRouteObserver(this.onChanged);

  final VoidCallback onChanged;
  final List<Route<dynamic>> _routes = [];

  PageRoute<dynamic>? get topPageRoute =>
      _routes.whereType<PageRoute<dynamic>>().lastOrNull;

  bool get hasPopup => _routes.isNotEmpty && _routes.last is! PageRoute;

  bool get canPop => _routes.whereType<PageRoute<dynamic>>().length > 1;

  String? get currentPageName => topPageRoute?.settings.name;

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    _routes.add(route);
    onChanged();
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    _routes.remove(route);
    onChanged();
  }

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) {
    _routes.remove(route);
    onChanged();
  }

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    final idx = oldRoute != null ? _routes.indexOf(oldRoute) : -1;
    if (idx != -1 && newRoute != null) {
      _routes[idx] = newRoute;
    } else if (newRoute != null) {
      _routes.add(newRoute);
    }
    onChanged();
  }
}

class DigiMamaApp extends ConsumerStatefulWidget {
  const DigiMamaApp({
    super.key,
    this.skipOnboardingForTesting = false,
    this.skipSplashForTesting = false,
  });

  final bool skipOnboardingForTesting;
  final bool skipSplashForTesting;

  @override
  ConsumerState<DigiMamaApp> createState() => _DigiMamaAppState();
}

class _DigiMamaAppState extends ConsumerState<DigiMamaApp> {
  final _navigatorKey = GlobalKey<NavigatorState>();
  final _shellKey = GlobalKey<_DigiMamaShellState>();
  late final _AppRouteObserver _routeObserver;
  late bool _showSplash;

  @override
  void initState() {
    super.initState();
    _showSplash = !widget.skipSplashForTesting;
    _routeObserver = _AppRouteObserver(() {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) setState(() {});
      });
    });
  }

  void _openAshaFromOverlay() {
    if (_routeObserver.currentPageName == '/asha') return;
    final nav = _navigatorKey.currentState;
    if (nav == null) return;
    nav.push(
      MaterialPageRoute<void>(
        settings: const RouteSettings(name: '/asha'),
        builder: (_) => AshaScreen(
          onBack: () => nav.maybePop(),
          onOpenCare: () {
            nav.popUntil((r) => r.isFirst);
            _shellKey.currentState?._selectTab(DigiMamaNavTab.care);
          },
        ),
      ),
    );
  }

  void _openVisitsFromReminder() {
    _navigatorKey.currentState?.popUntil((r) => r.isFirst);
    _shellKey.currentState?._selectTab(DigiMamaNavTab.journey);
  }

  void _openSosFromOverlay() {
    if (_routeObserver.currentPageName == '/sos') return;
    final nav = _navigatorKey.currentState;
    if (nav == null) return;
    nav.push(
      MaterialPageRoute<void>(
        settings: const RouteSettings(name: '/sos'),
        builder: (_) => SosScreen(onBack: () => nav.maybePop()),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(userProfileProvider);
    final language = ref.watch(appLanguageProvider);
    if (language != currentAppLanguage) {
      currentAppLanguage = language;
      // Refresh text everywhere (state, tabs and open pages are kept).
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) rebuildAllForLanguage(context);
      });
    }
    final showShell =
        widget.skipOnboardingForTesting || profile.onboardingComplete;

    return MaterialApp(
      title: 'DigiMama',
      debugShowCheckedModeBanner: false,
      navigatorKey: _navigatorKey,
      navigatorObservers: [_routeObserver],
      theme: DigiMamaTheme.buildTheme(highContrast: profile.highContrast),
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [Locale('en'), Locale('sw')],
      builder: (context, child) {
        final routeName = _routeObserver.currentPageName;
        final hideAll =
            _showSplash ||
            !showShell ||
            _routeObserver.hasPopup ||
            routeName == '/sos' ||
            // The live call has its own SOS button in its top bar.
            routeName == '/asha-live';
        final showSos = !hideAll;
        final showAsha =
            !hideAll && routeName != '/asha' && routeName != '/asha-live';
        // Raised so SOS clears in-screen action buttons (e.g. Connect's "+",
        // which sits ~94-150px from the bottom).
        final bottomOffset = !_routeObserver.canPop && showShell
            ? 166.0
            : 162.0;

        return Stack(
          children: [
            if (child != null) child,
            FloatingAshaSosCluster(
              showAsha: showAsha,
              showSos: showSos,
              bottomOffset: bottomOffset,
              onTapAsha: _openAshaFromOverlay,
              onTapSos: _openSosFromOverlay,
            ),
            ReminderPopHost(
              active: !hideAll,
              onOpenVisits: _openVisitsFromReminder,
            ),
          ],
        );
      },
      home: _showSplash
          ? SplashScreen(
              onComplete: () {
                if (mounted) setState(() => _showSplash = false);
              },
            )
          : showShell
          ? DigiMamaShell(key: _shellKey)
          : OnboardingScreen(onFinished: () {}),
    );
  }
}

class DigiMamaShell extends StatefulWidget {
  const DigiMamaShell({super.key});

  @override
  State<DigiMamaShell> createState() => _DigiMamaShellState();
}

class _DigiMamaShellState extends State<DigiMamaShell> {
  DigiMamaNavTab _activeTab = DigiMamaNavTab.home;

  void _selectTab(DigiMamaNavTab tab) {
    setState(() => _activeTab = tab);
  }

  void _pushScreen(Widget screen, {String? routeName}) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        settings: routeName != null ? RouteSettings(name: routeName) : null,
        builder: (_) => screen,
      ),
    );
  }

  void _openAsha() {
    _pushScreen(
      AshaScreen(
        onBack: () => Navigator.of(context).pop(),
        onOpenCare: () {
          Navigator.of(context).pop();
          _selectTab(DigiMamaNavTab.care);
        },
      ),
      routeName: '/asha',
    );
  }

  void _openAshaMindDump() {
    _pushScreen(
      AshaMindDumpScreen(
        onBack: () => Navigator.of(context).pop(),
        onOpenCare: () {
          Navigator.of(context).pop();
          _selectTab(DigiMamaNavTab.care);
        },
      ),
    );
  }

  void _openAshaNotebook() {
    _pushScreen(AshaNotebookScreen(onBack: () => Navigator.of(context).pop()));
  }

  void _openBabyGrowth() {
    _pushScreen(
      BabyGrowthScreen(
        onBack: () => Navigator.of(context).pop(),
        onOpenAsha: _openAsha,
      ),
    );
  }

  void _openNutrition() {
    _pushScreen(
      NutritionScreen(
        onBack: () => Navigator.of(context).pop(),
        onOpenAsha: _openAsha,
      ),
    );
  }

  void _openLearning() {
    _pushScreen(LearningScreen(onBack: () => Navigator.of(context).pop()));
  }

  void _openEmpowerment() {
    _pushScreen(EmpowermentScreen(onBack: () => Navigator.of(context).pop()));
  }

  void _openVoicePacks() {
    _pushScreen(VoicePacksScreen(onBack: () => Navigator.of(context).pop()));
  }

  void _openInsights() {
    _pushScreen(
      InsightsScreen(
        onBack: () => Navigator.of(context).pop(),
        onSelectTab: (tab) {
          Navigator.of(context).pop();
          _selectTab(tab);
        },
        onOpenAsha: _openAsha,
        onOpenBabyGrowth: _openBabyGrowth,
        onOpenNutrition: _openNutrition,
        onOpenLearning: _openLearning,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return IndexedStack(
      index: _activeTab.index,
      children: [
        HomeScreen(
          onSelectTab: _selectTab,
          onOpenAsha: _openAsha,
          onOpenMindDump: _openAshaMindDump,
          onOpenNotebook: _openAshaNotebook,
          onOpenInsights: _openInsights,
          onOpenBabyGrowth: _openBabyGrowth,
          onOpenNutrition: _openNutrition,
          onOpenLearning: _openLearning,
          onOpenEmpowerment: _openEmpowerment,
        ),
        ConnectScreen(
          onSelectTab: _selectTab,
        ),
        CareScreen(
          onSelectTab: _selectTab,
        ),
        CareJourneyScreen(
          onSelectTab: _selectTab,
          onOpenAsha: _openAsha,
        ),
        ProfileSupportScreen(
          onSelectTab: _selectTab,
          onOpenVoicePacks: _openVoicePacks,
          onOpenNotebook: _openAshaNotebook,
        ),
      ],
    );
  }
}
