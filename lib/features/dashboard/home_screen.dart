import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/design_system/digimama_icons.dart';
import '../../core/design_system/digimama_widgets.dart';
import '../../core/theme/digimama_colors.dart';
import '../../core/theme/digimama_theme.dart';
import '../../core/theme/digimama_typography.dart';
import '../../shared/models/maternal_models.dart';
import '../../shared/providers/app_providers.dart';
import 'package:intl/intl.dart';
import '../../shared/data/digimama_content.dart';
import '../../shared/data/pregnancy_week_guide.dart';
import '../../core/notifications/antenatal_reminder_planner.dart';
import '../asha/asha_controller.dart';
import '../baby_growth/baby_growth_learn_screen.dart';
import '../nutrition/nutrition_learn_screen.dart';
import 'pregnancy_week_screen.dart';
import '../../core/localization/tr.dart';

/// Iconic DigiMama Home Dashboard:
/// - Top brand bar (HomeScreen only) with DigiMama logo, name & notification bell
/// - Greeting row with profile avatar & "Hello, `<name>`"
/// - "Baby growth Overview" + Month/Week/Trimester selector
/// - Translucent 3D baby-in-womb centerpiece + two tilted frosted-glass stat cards
/// - Mint-green rounded bottom panel with the "How far along" week bar
/// - Insight cards matched to the mother's pregnancy week
/// - Floating black rounded pill bottom navigation bar
class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({
    super.key,
    required this.onSelectTab,
    required this.onOpenAsha,
    required this.onOpenMindDump,
    required this.onOpenNotebook,
    required this.onOpenInsights,
    required this.onOpenBabyGrowth,
    required this.onOpenNutrition,
    required this.onOpenLearning,
    required this.onOpenEmpowerment,
  });

  final ValueChanged<DigiMamaNavTab> onSelectTab;
  final VoidCallback onOpenAsha;
  final VoidCallback onOpenMindDump;
  final VoidCallback onOpenNotebook;
  final VoidCallback onOpenInsights;
  final VoidCallback onOpenBabyGrowth;
  final VoidCallback onOpenNutrition;
  final VoidCallback onOpenLearning;
  final VoidCallback onOpenEmpowerment;

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  void _openWeekScreen() {
    openPregnancyWeekScreen(
      context,
      onOpenJourney: () => widget.onSelectTab(DigiMamaNavTab.journey),
    );
  }

  void _showTimeframePicker() {
    final current = ref.read(timeframeProvider);
    final strings = ref.read(appStringsProvider);

    showDigiMamaSheet(
      context: context,
      builder: (ctx) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            strings.babyGrowthOverview.replaceAll('\n', ' '),
            style: DigiMamaTypography.cardTitle(),
          ),
          const SizedBox(height: 12),
          for (final opt in TimeframeOption.values)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18),
                ),
                tileColor: current == opt
                    ? DigiMamaColors.lightMint
                    : DigiMamaColors.canvas,
                title: Text(
                  switch (opt) {
                    TimeframeOption.month => strings.timeframeMonth,
                    TimeframeOption.week => strings.timeframeWeek,
                    TimeframeOption.trimester => strings.timeframeTrimester,
                  },
                  style: DigiMamaTypography.bodyMedium().copyWith(
                    fontWeight: current == opt
                        ? FontWeight.w700
                        : FontWeight.w500,
                  ),
                ),
                trailing: current == opt
                    ? const Icon(
                        Icons.check_circle_rounded,
                        color: DigiMamaColors.primaryTeal,
                      )
                    : null,
                onTap: () {
                  ref.read(timeframeProvider.notifier).state = opt;
                  Navigator.of(ctx).pop();
                },
              ),
            ),
        ],
      ),
    );
  }

  void _showNotificationsSheet() {
    final profile = ref.read(userProfileProvider);
    final strings = ref.read(appStringsProvider);
    final metrics = ref.read(pregnancyMetricsProvider);
    final appts = ref.read(appointmentsProvider);
    final nextVisit = appts
        .where((a) => a.status == AppointmentStatus.nextUp)
        .firstOrNull;

    showDigiMamaSheet(
      context: context,
      builder: (ctx) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  strings.updatesFor(profile.preferredName),
                  style: DigiMamaTypography.cardTitle(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(),
                child: Text(strings.close),
              ),
            ],
          ),
          const SizedBox(height: 8),
          InkWell(
            onTap: () {
              Navigator.of(ctx).pop();
              widget.onOpenAsha();
            },
            borderRadius: BorderRadius.circular(20),
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: DigiMamaColors.lightMint,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                children: [
                  Image.asset(
                    AshaMood.waveHello.assetPath,
                    width: 48,
                    height: 48,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      '${strings.weekLabel(metrics.completedWeeks)} · ${strings.askAsha}',
                      style: DigiMamaTypography.bodyMedium(),
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (nextVisit != null) ...[
            const SizedBox(height: 10),
            InkWell(
              onTap: () {
                Navigator.of(ctx).pop();
                widget.onSelectTab(DigiMamaNavTab.journey);
              },
              borderRadius: BorderRadius.circular(20),
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: DigiMamaColors.butterTint,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  children: [
                    Image.asset(
                      AshaMood.showingReminder.assetPath,
                      width: 48,
                      height: 48,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        '${nextVisit.title} · ${nextVisit.timingLabel}',
                        style: DigiMamaTypography.bodyMedium(),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(userProfileProvider);
    final strings = ref.watch(appStringsProvider);
    final metrics = ref.watch(pregnancyMetricsProvider);
    final timeframe = ref.watch(timeframeProvider);
    final journey = ref.watch(journeyStatusProvider);
    final stage = profile.stage;
    final isPregnantStage = stage == MaternalStage.pregnant;
    final isBabyStage =
        stage == MaternalStage.postpartum ||
        stage == MaternalStage.caringForBaby;
    final isHealthStage = stage == MaternalStage.information;
    final hasDueDate = journey.isPregnant;
    final hasBaby = journey.isPostpartum;
    final isSet = hasDueDate || hasBaby;

    final navLabels = {
      DigiMamaNavTab.home: strings.navHome,
      DigiMamaNavTab.learn: strings.navLearn,
      DigiMamaNavTab.care: strings.navCare,
      DigiMamaNavTab.journey: strings.navJourney,
      DigiMamaNavTab.profile: strings.navProfile,
    };

    final homeTitle = switch (stage) {
      MaternalStage.pregnant => strings.babyGrowthOverview,
      MaternalStage.postpartum => strings.homeTitlePostpartum,
      MaternalStage.caringForBaby => strings.homeTitleBabyCare,
      MaternalStage.information => strings.homeTitleHealth,
    };

    final timeframeLabel = switch (timeframe) {
      TimeframeOption.month => strings.timeframeMonth,
      TimeframeOption.week => strings.timeframeWeek,
      TimeframeOption.trimester => strings.timeframeTrimester,
    };

    // Stat cards: pregnancy progress, or baby's age + next check after birth.
    final nextEvent = hasBaby
        ? AntenatalReminderPlanner.nextPostnatalEvent(journey.birthDate!)
        : null;
    final String completedVal;
    final String completedLine1;
    final String completedUnit;
    final String remainingVal;
    final String remainingLine1;
    final String remainingUnit;
    if (isBabyStage) {
      completedVal = hasBaby ? '${journey.week}' : '–';
      completedLine1 = strings.babyLabel;
      completedUnit = strings.weeksOld;
      remainingVal = nextEvent != null ? '${nextEvent.inDays}' : '–';
      remainingLine1 = strings.nextCheckLabel;
      remainingUnit = strings.inDaysLabel;
    } else {
      completedLine1 = strings.completed;
      remainingLine1 = strings.remaining;
      completedVal = !hasDueDate
          ? '–'
          : switch (timeframe) {
              TimeframeOption.month => '${metrics.completedWeeks}',
              TimeframeOption.week => '${metrics.completedDays}',
              TimeframeOption.trimester => metrics.trimesterLabel,
            };
      completedUnit = switch (timeframe) {
        TimeframeOption.month => strings.weeks,
        TimeframeOption.week => strings.days,
        TimeframeOption.trimester => strings.timeframeTrimester,
      };
      remainingVal = !hasDueDate
          ? '–'
          : switch (timeframe) {
              TimeframeOption.month => '${metrics.remainingWeeks}',
              TimeframeOption.week => '${metrics.remainingDays}',
              TimeframeOption.trimester => '${metrics.progressPercent}%',
            };
      remainingUnit = switch (timeframe) {
        TimeframeOption.month => strings.weeks,
        TimeframeOption.week => strings.days,
        TimeframeOption.trimester => strings.completed,
      };
    }
    final statTap = isSet ? widget.onOpenBabyGrowth : _openWeekScreen;

    // The bar in the mint panel.
    final guide = journey.guide;
    final (barTitle, barSubtitle) = switch (journey.phase) {
      JourneyPhase.pregnant => (
        '${strings.weekLabel(journey.week)} · ${strings.trimesterFullLabel(metrics.trimester)}',
        strings.dueAround(
          DateFormat('d MMM yyyy').format(metrics.estimatedDueDate),
        ),
      ),
      JourneyPhase.postpartum => (
        strings.babyAge(journey.week),
        guide?.headline ?? strings.firstYearNote,
      ),
      JourneyPhase.notSet => switch (stage) {
        MaternalStage.pregnant => (
          strings.howFarAlongTitle,
          strings.howFarAlongPrompt,
        ),
        MaternalStage.information => (
          strings.healthBarTitle,
          strings.healthBarSubtitle,
        ),
        _ => (strings.howOldIsBaby, strings.firstYearNote),
      },
    };

    // Insight cards follow the week; general ones until it is known.
    var articles = isSet
        ? insightArticlesForJourney(journey)
        : DigiMamaContent.insightArticles;
    if (stage == MaternalStage.postpartum && hasBaby && articles.length >= 2) {
      // Mother's nutrition & recovery first, then baby.
      articles = [articles[1], articles[0]];
    }

    return Scaffold(
      backgroundColor: DigiMamaColors.canvas,
      // 3. Floating Black Rounded Pill Bottom Navigation Bar, pinned outside
      // the scroll view so it stays visible on shorter phones.
      bottomNavigationBar: ColoredBox(
        color: DigiMamaColors.mintBottom,
        child: DigiMamaFloatingBottomNav(
          activeTab: DigiMamaNavTab.home,
          onSelect: widget.onSelectTab,
          labels: navLabels,
        ),
      ),
      body: SafeArea(
        bottom: false,
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    // 1. Top Airy Off-White Canvas Section
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Brand Header (HomeScreen only): Centered Logo
                          Center(
                            child: Image.asset(
                              'assets/images/Mother-and-Baby-Embrace-Logo.png',
                              width: 48,
                              height: 48,
                              fit: BoxFit.contain,
                              semanticLabel: '${strings.appName} logo',
                            ),
                          ),

                          const SizedBox(height: 10),

                          // Top Header: Avatar + Hello, <name> + Bell
                          Row(
                            children: [
                              Expanded(
                                child: Semantics(
                                  button: true,
                                  label:
                                      tr('Open profile for {preferredName}', {'preferredName': profile.preferredName}),
                                  child: InkWell(
                                    onTap: () => widget.onSelectTab(
                                      DigiMamaNavTab.profile,
                                    ),
                                    borderRadius: BorderRadius.circular(
                                      DigiMamaRadii.pill,
                                    ),
                                    child: Row(
                                      children: [
                                        Container(
                                          width: 48,
                                          height: 48,
                                          decoration: BoxDecoration(
                                            shape: BoxShape.circle,
                                            border: Border.all(
                                              color: Colors.white,
                                              width: 2.5,
                                            ),
                                            boxShadow: DigiMamaShadows.softCard,
                                          ),
                                          child: ClipOval(
                                            child: Image.asset(
                                              'assets/images/avatar-sarah.jpg',
                                              fit: BoxFit.cover,
                                              semanticLabel:
                                                  '${profile.preferredName} avatar',
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Text(
                                            strings.greeting(
                                              profile.preferredName,
                                            ),
                                            style:
                                                DigiMamaTypography.subtitle(
                                                  color: DigiMamaColors
                                                      .textHeading,
                                                ).copyWith(
                                                  fontSize: 16.5,
                                                  fontWeight: FontWeight.w500,
                                                ),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              DigiMamaCircleIconButton(
                                icon: const Icon(
                                  Icons.notifications_none_rounded,
                                  size: 22,
                                ),
                                onTap: _showNotificationsSheet,
                                semanticLabel: tr('Notifications'),
                                showBadge: true,
                                size: 48,
                              ),
                            ],
                          ),

                          const SizedBox(height: 12),

                          // Title ("Baby growth Overview") + "Month v" pill
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Expanded(
                                child: Text(
                                  homeTitle,
                                  style:
                                      DigiMamaTypography.heroTitle(
                                        color: DigiMamaColors.textHeading,
                                      ).copyWith(
                                        fontSize: 30,
                                        height: 1.12,
                                        fontWeight: FontWeight.w600,
                                        letterSpacing: -0.6,
                                      ),
                                ),
                              ),
                              if (isPregnantStage) ...[
                                const SizedBox(width: 10),
                                Semantics(
                                  button: true,
                                  label: tr('Select timeframe: {timeframeLabel}', {'timeframeLabel': timeframeLabel}),
                                  child: InkWell(
                                    onTap: _showTimeframePicker,
                                    borderRadius: BorderRadius.circular(
                                      DigiMamaRadii.pill,
                                    ),
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 16,
                                        vertical: 10,
                                      ),
                                      decoration: BoxDecoration(
                                        color: Colors.white,
                                        borderRadius: BorderRadius.circular(
                                          DigiMamaRadii.pill,
                                        ),
                                        boxShadow: DigiMamaShadows.softCard,
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Text(
                                            timeframeLabel,
                                            style:
                                                DigiMamaTypography.body(
                                                  color: DigiMamaColors
                                                      .textHeading,
                                                ).copyWith(
                                                  fontSize: 13.5,
                                                  fontWeight: FontWeight.w500,
                                                ),
                                          ),
                                          const SizedBox(width: 4),
                                          const Icon(
                                            Icons.keyboard_arrow_down_rounded,
                                            size: 18,
                                            color: DigiMamaColors.textHeading,
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),

                          const SizedBox(height: 8),

                          // Centerpiece 3D Baby-in-Womb + Two Tilted Frosted Stat Cards + Large Bouncing Asha flush above mint card
                          SizedBox(
                            height: 292,
                            width: double.infinity,
                            child: Stack(
                              alignment: Alignment.center,
                              clipBehavior: Clip.none,
                              children: [
                                Positioned(
                                  top: 4,
                                  child: _FloatingVibrateMotion(
                                    amplitude: 3.2,
                                    breathScale: 0.014,
                                    onTap: isHealthStage
                                        ? widget.onOpenLearning
                                        : widget.onOpenBabyGrowth,
                                    child: RadialFadeMask(
                                      child: Image.asset(
                                        isPregnantStage
                                            ? 'assets/images/fetus-womb.png'
                                            : 'assets/images/Mother-and-Baby-Embrace-Logo.png',
                                        width: 224,
                                        height: 224,
                                        fit: BoxFit.contain,
                                      ),
                                    ),
                                  ),
                                ),
                                // Top-right tilted frosted card: 16 Completed Weeks
                                if (!isHealthStage)
                                  Positioned(
                                    top: 0,
                                    right: 0,
                                    child: _FloatingVibrateMotion(
                                      child: DigiMamaFrostedStatCard(
                                        value: completedVal,
                                        labelLine1: completedLine1,
                                        labelLine2: completedUnit,
                                        badgeColor: DigiMamaColors.coralCircle,
                                        badgeIcon: const Icon(
                                          Icons.check_rounded,
                                          size: 18,
                                          color: DigiMamaColors.textHeading,
                                        ),
                                        angleRadians: -6 * math.pi / 180,
                                        onTap: () {
                                          HapticFeedback.vibrate();
                                          statTap();
                                        },
                                        semanticLabel:
                                            '$completedVal $completedLine1 $completedUnit',
                                      ),
                                    ),
                                  ),
                                // Bottom-left tilted frosted card: 24 Remaining Weeks
                                if (!isHealthStage)
                                  Positioned(
                                    bottom: 24,
                                    left: 0,
                                    child: _FloatingVibrateMotion(
                                      child: DigiMamaFrostedStatCard(
                                        value: remainingVal,
                                        labelLine1: remainingLine1,
                                        labelLine2: remainingUnit,
                                        badgeColor: DigiMamaColors.skyCircle,
                                        badgeIcon: const FetusOutlineIcon(
                                          size: 18,
                                          color: DigiMamaColors.textHeading,
                                        ),
                                        angleRadians: 6 * math.pi / 180,
                                        onTap: () {
                                          HapticFeedback.vibrate();
                                          statTap();
                                        },
                                        semanticLabel:
                                            '$remainingVal $remainingLine1 $remainingUnit',
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),

                    // 2. Iconic Mint-Green Rounded Bottom Sheet Panel
                    Container(
                      width: double.infinity,
                      decoration: const BoxDecoration(
                        gradient: DigiMamaColors.mintPanelGradient,
                        borderRadius: BorderRadius.vertical(
                          top: Radius.circular(36),
                        ),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Padding(
                            padding: const EdgeInsets.fromLTRB(20, 20, 20, 14),
                            child: Column(
                              children: [
                                // How far along / baby's age, for every stage
                                _PregnancyWeekBar(
                                  hasDueDate: isSet,
                                  title: barTitle,
                                  subtitle: barSubtitle,
                                  actionLabel: strings.changeLabel,
                                  onTap: _openWeekScreen,
                                ),
                                if (isHealthStage) ...[
                                  const SizedBox(height: 14),
                                  Row(
                                    children: [
                                      _HealthShortcut(
                                        icon: Icons.restaurant_rounded,
                                        label: strings.nutritionTab,
                                        onTap: widget.onOpenNutrition,
                                      ),
                                      const SizedBox(width: 10),
                                      _HealthShortcut(
                                        icon: Icons.school_rounded,
                                        label: strings.learningJourney,
                                        onTap: widget.onOpenLearning,
                                      ),
                                      const SizedBox(width: 10),
                                      _HealthShortcut(
                                        icon: Icons.local_hospital_rounded,
                                        label: strings.navCare,
                                        onTap: () => widget.onSelectTab(
                                          DigiMamaNavTab.care,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ],
                            ),
                          ),

                          // Insights for the mother's current week.
                          _HomeInsightsRow(
                            articles: articles,
                            onOpenAsha: widget.onOpenAsha,
                          ),

                          const SizedBox(height: 16),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

/// Gently floating bounce + press vibration wrapper shared by the fetus and
/// the 16/24 stat cards so all three move in harmony at the exact same rate.
class _FloatingVibrateMotion extends StatefulWidget {
  const _FloatingVibrateMotion({
    required this.child,
    this.onTap,
    this.amplitude = 1.0,
    this.breathScale = 0.004,
  });

  final Widget child;
  final VoidCallback? onTap;
  final double amplitude;
  final double breathScale;

  @override
  State<_FloatingVibrateMotion> createState() => _FloatingVibrateMotionState();
}

class _FloatingVibrateMotionState extends State<_FloatingVibrateMotion>
    with TickerProviderStateMixin {
  late final AnimationController _floatCtrl;
  late final AnimationController _pressCtrl;

  @override
  void initState() {
    super.initState();
    _floatCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 5600),
    )..repeat();
    _pressCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 220),
    );
  }

  @override
  void dispose() {
    _floatCtrl.dispose();
    _pressCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.of(context).disableAnimations;

    Widget content = AnimatedBuilder(
      animation: Listenable.merge([_floatCtrl, _pressCtrl]),
      builder: (context, child) {
        final wave = reduceMotion
            ? 0.0
            : math.sin(_floatCtrl.value * 2 * math.pi);
        final dy = -widget.amplitude * wave;
        final floatScale = 1.0 + widget.breathScale * wave;
        final pressScale = 1.0 - 0.025 * _pressCtrl.value;

        return Transform.translate(
          offset: Offset(0, dy),
          child: Transform.scale(
            scale: floatScale * pressScale,
            child: child,
          ),
        );
      },
      child: widget.child,
    );

    if (widget.onTap != null) {
      content = GestureDetector(
        onTap: () {
          HapticFeedback.vibrate();
          widget.onTap!();
        },
        child: content,
      );
    }

    return Listener(
      onPointerDown: (_) {
        HapticFeedback.mediumImpact();
        _pressCtrl.forward();
      },
      onPointerUp: (_) => _pressCtrl.reverse(),
      onPointerCancel: (_) => _pressCtrl.reverse(),
      child: content,
    );
  }
}

/// Mint-panel bar: "Week 16 · 2nd trimester / Due around ..." or, before the
/// mother has said how far along she is, a prompt to tell Asha.
class _PregnancyWeekBar extends StatelessWidget {
  const _PregnancyWeekBar({
    required this.hasDueDate,
    required this.title,
    required this.subtitle,
    required this.actionLabel,
    required this.onTap,
  });

  final bool hasDueDate;
  final String title;
  final String subtitle;
  final String actionLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: '$title. $subtitle',
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(24),
        child: Row(
          children: [
            Container(
              width: 50,
              height: 50,
              decoration: const BoxDecoration(
                color: DigiMamaColors.charcoal,
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: Icon(
                hasDueDate
                    ? Icons.event_available_rounded
                    : Icons.pregnant_woman_rounded,
                size: 24,
                color: Colors.white,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: DigiMamaTypography.subtitle(
                      color: Colors.white,
                    ).copyWith(fontSize: 16.5, fontWeight: FontWeight.w600),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: DigiMamaTypography.caption(
                      color: Colors.white,
                    ).copyWith(fontSize: 13),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            hasDueDate
                ? Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 9,
                    ),
                    decoration: BoxDecoration(
                      color: DigiMamaColors.charcoal,
                      borderRadius: BorderRadius.circular(DigiMamaRadii.pill),
                    ),
                    child: Text(
                      actionLabel,
                      style: DigiMamaTypography.caption(
                        color: Colors.white,
                      ).copyWith(fontWeight: FontWeight.w700),
                    ),
                  )
                : Container(
                    width: 50,
                    height: 50,
                    decoration: const BoxDecoration(
                      color: DigiMamaColors.charcoal,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.north_east_rounded,
                      color: Colors.white,
                      size: 22,
                    ),
                  ),
          ],
        ),
      ),
    );
  }
}

/// Balanced 2-up insight cards (Development & Nutrition) at the bottom of Home.
/// Uses responsive width so both cards fit cleanly edge-to-edge on every screen
/// without clipping, while remaining horizontally scrollable if 3+ articles exist.
class _HomeInsightsRow extends StatelessWidget {
  const _HomeInsightsRow({required this.articles, required this.onOpenAsha});

  final List<InsightArticle> articles;
  final VoidCallback onOpenAsha;

  void _openLearnStudio(BuildContext context, InsightArticle article) {
    final isNutrition =
        article.category.toLowerCase().contains('nutrition') ||
        article.id.contains('nutrition') ||
        article.id.contains('food');
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => isNutrition
            ? NutritionLearnScreen(onOpenAsha: onOpenAsha)
            : BabyGrowthLearnScreen(onOpenAsha: onOpenAsha),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (articles.isEmpty) return const SizedBox.shrink();
    final textScale = MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 1.35);
    final cardHeight = 100 + 96 * textScale;

    return LayoutBuilder(
      builder: (context, constraints) {
        const horizontalPadding = 20.0;
        const gap = 12.0;
        final availableWidth =
            (constraints.maxWidth - horizontalPadding * 2 - gap).clamp(
              220.0,
              double.infinity,
            );
        final cardWidth = availableWidth / 2;

        if (articles.length <= 2) {
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: horizontalPadding),
            child: SizedBox(
              height: cardHeight,
              child: Row(
                children: [
                  for (var i = 0; i < articles.length; i++) ...[
                    if (i > 0) const SizedBox(width: gap),
                    Expanded(
                      child: _InsightArticleCard(
                        article: articles[i],
                        onTap: () => _openLearnStudio(context, articles[i]),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          );
        }

        return SizedBox(
          height: cardHeight,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: horizontalPadding),
            itemCount: articles.length,
            separatorBuilder: (_, _) => const SizedBox(width: gap),
            itemBuilder: (context, i) {
              final article = articles[i];
              return SizedBox(
                width: cardWidth,
                child: _InsightArticleCard(
                  article: article,
                  onTap: () => _openLearnStudio(context, article),
                ),
              );
            },
          ),
        );
      },
    );
  }
}

class _InsightArticleCard extends StatelessWidget {
  const _InsightArticleCard({required this.article, required this.onTap});

  final InsightArticle article;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: '${article.title}: ${article.summary}',
      excludeSemantics: true,
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(DigiMamaRadii.bentoCard),
        clipBehavior: Clip.antiAlias,
        elevation: 0,
        child: InkWell(
          onTap: onTap,
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(DigiMamaRadii.bentoCard),
              boxShadow: DigiMamaShadows.softCard,
            ),
            clipBehavior: Clip.antiAlias,
            child: Stack(
              fit: StackFit.expand,
              children: [
                // Full-bleed background photo visible across the entire card
                Image.asset(article.imageAsset, fit: BoxFit.cover),

                // Soft transparent-to-dark bottom scrim so text stays crisp over the image
                const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Color(0x00000000),
                        Color(0x26000000),
                        Color(0xB3000000),
                      ],
                      stops: [0.0, 0.45, 1.0],
                    ),
                  ),
                ),

                // Transparent bottom text overlay floating directly over the image
                Positioned(
                  left: 12,
                  right: 12,
                  bottom: 12,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        article.title,
                        style: DigiMamaTypography.bentoTitle(
                          color: Colors.white,
                        ).copyWith(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          height: 1.18,
                          shadows: const [
                            Shadow(
                              color: Color(0x66000000),
                              blurRadius: 8,
                              offset: Offset(0, 1),
                            ),
                          ],
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 3),
                      Text(
                        article.summary,
                        style: DigiMamaTypography.caption(
                          color: Colors.white.withValues(alpha: 0.92),
                        ).copyWith(fontSize: 11.5, height: 1.25),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Quick links for mothers who chose "health info" (no tracking).
class _HealthShortcut extends StatelessWidget {
  const _HealthShortcut({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Semantics(
        button: true,
        label: label,
        excludeSemantics: true,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(DigiMamaRadii.bentoCard),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.22),
              borderRadius: BorderRadius.circular(DigiMamaRadii.bentoCard),
              border: Border.all(color: Colors.white.withValues(alpha: 0.4)),
            ),
            child: Column(
              children: [
                Icon(icon, color: Colors.white, size: 24),
                const SizedBox(height: 6),
                Text(
                  label,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: DigiMamaTypography.caption(
                    color: Colors.white,
                  ).copyWith(fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
