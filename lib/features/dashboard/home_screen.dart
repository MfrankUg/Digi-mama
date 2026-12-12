import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/design_system/digimama_icons.dart';
import '../../core/design_system/digimama_widgets.dart';
import '../../core/theme/digimama_colors.dart';
import '../../core/theme/digimama_theme.dart';
import '../../core/theme/digimama_typography.dart';
import '../../shared/models/maternal_models.dart';
import '../../shared/providers/app_providers.dart';
import '../asha/asha_controller.dart';

/// Iconic DigiMama Home Dashboard:
/// - Top brand bar (HomeScreen only) with DigiMama logo, name & notification bell
/// - Greeting row with profile avatar & "Hello, `<name>`"
/// - "Baby growth Overview" + Month/Week/Trimester selector
/// - Translucent 3D baby-in-womb centerpiece + two tilted frosted-glass stat cards
/// - Mint-green rounded bottom panel with "AI Smart Pregnancy Insights" bar
/// - Coral "Mind Dump" card + "Baby Growth Tracker" card with pregnant woman background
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

    final navLabels = {
      DigiMamaNavTab.home: strings.navHome,
      DigiMamaNavTab.learn: strings.navLearn,
      DigiMamaNavTab.care: strings.navCare,
      DigiMamaNavTab.journey: strings.navJourney,
      DigiMamaNavTab.profile: strings.navProfile,
    };

    final timeframeLabel = switch (timeframe) {
      TimeframeOption.month => strings.timeframeMonth,
      TimeframeOption.week => strings.timeframeWeek,
      TimeframeOption.trimester => strings.timeframeTrimester,
    };

    final completedVal = switch (timeframe) {
      TimeframeOption.month => '${metrics.completedWeeks}',
      TimeframeOption.week => '${metrics.completedDays}',
      TimeframeOption.trimester => metrics.trimesterLabel,
    };
    final completedUnit = switch (timeframe) {
      TimeframeOption.month => strings.weeks,
      TimeframeOption.week => strings.days,
      TimeframeOption.trimester => strings.timeframeTrimester,
    };

    final remainingVal = switch (timeframe) {
      TimeframeOption.month => '${metrics.remainingWeeks}',
      TimeframeOption.week => '${metrics.remainingDays}',
      TimeframeOption.trimester => '${metrics.progressPercent}%',
    };
    final remainingUnit = switch (timeframe) {
      TimeframeOption.month => strings.weeks,
      TimeframeOption.week => strings.days,
      TimeframeOption.trimester => strings.completed,
    };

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
                                      'Open profile for ${profile.preferredName}',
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
                                semanticLabel: 'Notifications',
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
                                  strings.babyGrowthOverview,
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
                              const SizedBox(width: 10),
                              Semantics(
                                button: true,
                                label: 'Select timeframe: $timeframeLabel',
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
                                                color:
                                                    DigiMamaColors.textHeading,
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
                                  child: GestureDetector(
                                    onTap: widget.onOpenBabyGrowth,
                                    child: RadialFadeMask(
                                      child: Image.asset(
                                        'assets/images/fetus-womb.png',
                                        width: 224,
                                        height: 224,
                                        fit: BoxFit.contain,
                                      ),
                                    ),
                                  ),
                                ),
                                // Top-right tilted frosted card: 16 Completed Weeks
                                Positioned(
                                  top: 0,
                                  right: 0,
                                  child: DigiMamaFrostedStatCard(
                                    value: completedVal,
                                    labelLine1: strings.completed,
                                    labelLine2: completedUnit,
                                    badgeColor: DigiMamaColors.coralCircle,
                                    badgeIcon: const Icon(
                                      Icons.check_rounded,
                                      size: 18,
                                      color: DigiMamaColors.textHeading,
                                    ),
                                    angleRadians: -6 * math.pi / 180,
                                    onTap: widget.onOpenBabyGrowth,
                                    semanticLabel:
                                        '$completedVal ${strings.completed} $completedUnit',
                                  ),
                                ),
                                // Bottom-left tilted frosted card: 24 Remaining Weeks
                                Positioned(
                                  bottom: 24,
                                  left: 0,
                                  child: DigiMamaFrostedStatCard(
                                    value: remainingVal,
                                    labelLine1: strings.remaining,
                                    labelLine2: remainingUnit,
                                    badgeColor: DigiMamaColors.skyCircle,
                                    badgeIcon: const FetusOutlineIcon(
                                      size: 18,
                                      color: DigiMamaColors.textHeading,
                                    ),
                                    angleRadians: 6 * math.pi / 180,
                                    onTap: widget.onOpenBabyGrowth,
                                    semanticLabel:
                                        '$remainingVal ${strings.remaining} $remainingUnit',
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
                                // AI Smart Pregnancy Insights Bar
                                Semantics(
                                  button: true,
                                  label: strings.aiSmartInsights.replaceAll(
                                    '\n',
                                    ' ',
                                  ),
                                  child: InkWell(
                                    onTap: widget.onOpenInsights,
                                    borderRadius: BorderRadius.circular(24),
                                    child: Row(
                                      children: [
                                        Container(
                                          width: 50,
                                          height: 50,
                                          decoration: BoxDecoration(
                                            color: Colors.white.withValues(
                                              alpha: 0.16,
                                            ),
                                            shape: BoxShape.circle,
                                            border: Border.all(
                                              color: Colors.white.withValues(
                                                alpha: 0.55,
                                              ),
                                              width: 1.2,
                                            ),
                                          ),
                                          alignment: Alignment.center,
                                          child: const MedicalAsteriskIcon(
                                            size: 22,
                                            color: Colors.white,
                                          ),
                                        ),
                                        const SizedBox(width: 14),
                                        Expanded(
                                          child: Text(
                                            strings.aiSmartInsights,
                                            style:
                                                DigiMamaTypography.subtitle(
                                                  color: Colors.white,
                                                ).copyWith(
                                                  fontSize: 16.5,
                                                  height: 1.25,
                                                  fontWeight: FontWeight.w500,
                                                ),
                                          ),
                                        ),
                                        const SizedBox(width: 10),
                                        Container(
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
                                ),

                                const SizedBox(height: 18),

                                // Two Signature Pastel Bento Cards:
                                // Left: Coral "Mind Dump" | Right: "Baby Growth Tracker" with Pregnant Woman Background
                                Row(
                                  children: [
                                    // Coral Mind Dump Card with serene coral wellness background image
                                    Expanded(
                                      child: Semantics(
                                        button: true,
                                        label: strings.mindDumpLabel,
                                        child: InkWell(
                                          onTap: widget.onOpenMindDump,
                                          borderRadius: BorderRadius.circular(
                                            26,
                                          ),
                                          child: ClipRRect(
                                            borderRadius: BorderRadius.circular(
                                              26,
                                            ),
                                            child: Container(
                                              constraints: const BoxConstraints(
                                                minHeight: 156,
                                              ),
                                              decoration: const BoxDecoration(
                                                color: DigiMamaColors.coralCard,
                                              ),
                                              child: Stack(
                                                children: [
                                                  Positioned.fill(
                                                    child: Image.asset(
                                                      'assets/images/mind_dump_bg.jpg',
                                                      fit: BoxFit.cover,
                                                      alignment:
                                                          Alignment.centerRight,
                                                    ),
                                                  ),
                                                  Positioned.fill(
                                                    child: DecoratedBox(
                                                      decoration: BoxDecoration(
                                                        gradient:
                                                            LinearGradient(
                                                              begin: Alignment
                                                                  .topLeft,
                                                              end: Alignment
                                                                  .bottomRight,
                                                              colors: [
                                                                DigiMamaColors
                                                                    .coralCard
                                                                    .withValues(
                                                                      alpha:
                                                                          0.72,
                                                                    ),
                                                                DigiMamaColors
                                                                    .coralCard
                                                                    .withValues(
                                                                      alpha:
                                                                          0.34,
                                                                    ),
                                                                DigiMamaColors
                                                                    .coralCard
                                                                    .withValues(
                                                                      alpha:
                                                                          0.76,
                                                                    ),
                                                              ],
                                                            ),
                                                      ),
                                                    ),
                                                  ),
                                                  Padding(
                                                    padding:
                                                        const EdgeInsets.all(
                                                          16,
                                                        ),
                                                    child: Column(
                                                      crossAxisAlignment:
                                                          CrossAxisAlignment
                                                              .start,
                                                      mainAxisAlignment:
                                                          MainAxisAlignment
                                                              .spaceBetween,
                                                      children: [
                                                        Container(
                                                          width: 44,
                                                          height: 44,
                                                          decoration:
                                                              const BoxDecoration(
                                                                color: DigiMamaColors
                                                                    .coralBadge,
                                                                shape: BoxShape
                                                                    .circle,
                                                              ),
                                                          alignment:
                                                              Alignment.center,
                                                          child: const Icon(
                                                            Icons.spa_outlined,
                                                            color: Colors.white,
                                                            size: 22,
                                                          ),
                                                        ),
                                                        const SizedBox(
                                                          height: 28,
                                                        ),
                                                        Text(
                                                          strings.mindDumpLabel,
                                                          style:
                                                              DigiMamaTypography.bentoTitle(
                                                                color: DigiMamaColors
                                                                    .textHeading,
                                                              ).copyWith(
                                                                fontSize: 16,
                                                                height: 1.25,
                                                                fontWeight:
                                                                    FontWeight
                                                                        .w600,
                                                              ),
                                                          maxLines: 2,
                                                          overflow: TextOverflow
                                                              .ellipsis,
                                                        ),
                                                      ],
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 14),
                                    // Baby Growth Tracker Card with Pregnant Woman Background
                                    Expanded(
                                      child: Semantics(
                                        button: true,
                                        label: strings.babyGrowthTracker
                                            .replaceAll('\n', ' '),
                                        child: InkWell(
                                          onTap: widget.onOpenBabyGrowth,
                                          borderRadius: BorderRadius.circular(
                                            26,
                                          ),
                                          child: ClipRRect(
                                            borderRadius: BorderRadius.circular(
                                              26,
                                            ),
                                            child: Container(
                                              constraints: const BoxConstraints(
                                                minHeight: 156,
                                              ),
                                              decoration: const BoxDecoration(
                                                color:
                                                    DigiMamaColors.butterCard,
                                              ),
                                              child: Stack(
                                                children: [
                                                  Positioned.fill(
                                                    child: Image.asset(
                                                      'assets/images/crushing_it_belly.jpg',
                                                      fit: BoxFit.cover,
                                                      alignment:
                                                          Alignment.centerRight,
                                                    ),
                                                  ),
                                                  // Warm golden translucent gradient scrim so image shines while text stays crisp
                                                  Positioned.fill(
                                                    child: DecoratedBox(
                                                      decoration: BoxDecoration(
                                                        gradient:
                                                            LinearGradient(
                                                              begin: Alignment
                                                                  .topLeft,
                                                              end: Alignment
                                                                  .bottomRight,
                                                              colors: [
                                                                DigiMamaColors
                                                                    .butterCard
                                                                    .withValues(
                                                                      alpha:
                                                                          0.76,
                                                                    ),
                                                                DigiMamaColors
                                                                    .butterCard
                                                                    .withValues(
                                                                      alpha:
                                                                          0.42,
                                                                    ),
                                                                DigiMamaColors
                                                                    .butterCard
                                                                    .withValues(
                                                                      alpha:
                                                                          0.84,
                                                                    ),
                                                              ],
                                                            ),
                                                      ),
                                                    ),
                                                  ),
                                                  Padding(
                                                    padding:
                                                        const EdgeInsets.all(
                                                          16,
                                                        ),
                                                    child: Column(
                                                      crossAxisAlignment:
                                                          CrossAxisAlignment
                                                              .start,
                                                      mainAxisAlignment:
                                                          MainAxisAlignment
                                                              .spaceBetween,
                                                      children: [
                                                        Container(
                                                          width: 44,
                                                          height: 44,
                                                          decoration:
                                                              const BoxDecoration(
                                                                color: Color(
                                                                  0xFFB9A671,
                                                                ),
                                                                shape: BoxShape
                                                                    .circle,
                                                              ),
                                                          alignment:
                                                              Alignment.center,
                                                          child:
                                                              const BabySmileIcon(
                                                                size: 22,
                                                                color: Colors
                                                                    .white,
                                                              ),
                                                        ),
                                                        const SizedBox(
                                                          height: 28,
                                                        ),
                                                        Text(
                                                          strings
                                                              .babyGrowthTracker,
                                                          style:
                                                              DigiMamaTypography.bentoTitle(
                                                                color: DigiMamaColors
                                                                    .textHeading,
                                                              ).copyWith(
                                                                fontSize: 16,
                                                                height: 1.25,
                                                                fontWeight:
                                                                    FontWeight
                                                                        .w600,
                                                              ),
                                                          maxLines: 2,
                                                          overflow: TextOverflow
                                                              .ellipsis,
                                                        ),
                                                      ],
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),

                          const SizedBox(height: 8),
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
