import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../core/design_system/digimama_widgets.dart';
import '../../core/theme/digimama_colors.dart';
import '../../core/theme/digimama_theme.dart';
import '../../core/theme/digimama_typography.dart';
import '../../shared/models/maternal_models.dart';
import '../../shared/providers/app_providers.dart';
import '../asha/asha_controller.dart';
import '../asha/asha_mascot.dart';
import '../../core/localization/app_localizations.dart';
import '../../shared/data/pregnancy_week_guide.dart';
import '../dashboard/pregnancy_week_screen.dart';
import '../../core/localization/tr.dart';

/// Gamified Duolingo-style Care Journey with a large interactive Asha guide,
/// circular progress stats, XP stars, and a winding visual milestone path.
class CareJourneyScreen extends ConsumerStatefulWidget {
  const CareJourneyScreen({
    super.key,
    required this.onSelectTab,
    required this.onOpenAsha,
  });

  final ValueChanged<DigiMamaNavTab> onSelectTab;
  final VoidCallback onOpenAsha;

  @override
  ConsumerState<CareJourneyScreen> createState() => _CareJourneyScreenState();
}

class _CareJourneyScreenState extends ConsumerState<CareJourneyScreen> {
  late final AshaController _ashaController;

  @override
  void initState() {
    super.initState();
    _ashaController = AshaController(defaultMood: AshaMood.showingReminder);
  }

  @override
  void dispose() {
    _ashaController.dispose();
    super.dispose();
  }

  void _openMilestoneSheet(AppointmentRecord item) {
    final isDone = item.status == AppointmentStatus.completed;
    showDigiMamaSheet(
      context: context,
      builder: (ctx) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Image.asset(
                isDone
                    ? AshaMood.milestoneCelebration.assetPath
                    : AshaMood.showingReminder.assetPath,
                width: 68,
                height: 68,
                fit: BoxFit.contain,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(tr(item.title), style: DigiMamaTypography.cardTitle()),
                    const SizedBox(height: 2),
                    Text(
                      '${tr(item.timingLabel)} · ${item.facility}',
                      style: DigiMamaTypography.caption(),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (item.questions.isNotEmpty) ...[
            const SizedBox(height: 14),
            ...item.questions
                .take(2)
                .map(
                  (q) => Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.check_circle_outline,
                          size: 16,
                          color: DigiMamaColors.primaryTeal,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(tr(q), style: DigiMamaTypography.caption()),
                        ),
                      ],
                    ),
                  ),
                ),
          ],
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.of(ctx).pop();
                    widget.onSelectTab(DigiMamaNavTab.profile);
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: DigiMamaColors.butterCard,
                    foregroundColor: DigiMamaColors.charcoal,
                  ),
                  child: Text(tr('Transport')),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ElevatedButton(
                  onPressed: () async {
                    if (!isDone) {
                      await ref
                          .read(appointmentsProvider.notifier)
                          .markCompleted(item);
                      _ashaController.celebrateMilestone();
                    }
                    if (ctx.mounted) Navigator.of(ctx).pop();
                  },
                  child: Text(isDone ? tr('Done') : tr('Complete +50 pts')),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _openAddAppointmentSheet() {
    final titleCtrl = TextEditingController(text: tr('Antenatal Visit'));
    final facilityCtrl = TextEditingController(text: tr('Kampala Women\'s'));
    DateTime pickedDate = DateTime.now().add(const Duration(days: 5));

    showDigiMamaSheet(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(tr('Add Visit'), style: DigiMamaTypography.cardTitle()),
            const SizedBox(height: 12),
            TextField(
              controller: titleCtrl,
              decoration: InputDecoration(hintText: tr('Visit name')),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: facilityCtrl,
              decoration: InputDecoration(hintText: tr('Clinic / Hospital')),
            ),
            const SizedBox(height: 10),
            InkWell(
              onTap: () async {
                final d = await showDatePicker(
                  context: ctx,
                  initialDate: pickedDate,
                  firstDate: DateTime.now(),
                  lastDate: DateTime.now().add(const Duration(days: 365)),
                );
                if (d != null) setModalState(() => pickedDate = d);
              },
              borderRadius: BorderRadius.circular(DigiMamaRadii.input),
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: DigiMamaColors.lightMint,
                  borderRadius: BorderRadius.circular(DigiMamaRadii.input),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.calendar_today_rounded,
                      size: 18,
                      color: DigiMamaColors.primaryTeal,
                    ),
                    const SizedBox(width: 10),
                    Text(
                      DateFormat('EEE, d MMM').format(pickedDate),
                      style: DigiMamaTypography.bodyMedium(),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
            ElevatedButton(
              onPressed: () async {
                if (titleCtrl.text.trim().isEmpty) return;
                await ref
                    .read(appointmentsProvider.notifier)
                    .addAppointment(
                      title: titleCtrl.text.trim(),
                      facility: facilityCtrl.text.trim().isEmpty
                          ? tr('Clinic')
                          : facilityCtrl.text.trim(),
                      timingLabel: DateFormat('EEE, d MMM').format(pickedDate),
                      scheduledAt: pickedDate,
                    );
                _ashaController.happyJump();
                if (ctx.mounted) Navigator.of(ctx).pop();
              },
              child: Text(tr('Save Visit')),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final strings = ref.watch(appStringsProvider);
    final metrics = ref.watch(pregnancyMetricsProvider);
    final journey = ref.watch(journeyStatusProvider);
    final showWeekCard =
        ref.watch(userProfileProvider).stage != MaternalStage.information ||
        journey.phase != JourneyPhase.notSet;
    final milestones = ref.watch(appointmentsProvider);
    final completedCount = milestones
        .where((m) => m.status == AppointmentStatus.completed)
        .length;
    final xpStars = completedCount * 50 + 50;

    final navLabels = {
      DigiMamaNavTab.home: strings.navHome,
      DigiMamaNavTab.learn: strings.navLearn,
      DigiMamaNavTab.care: strings.navCare,
      DigiMamaNavTab.journey: strings.navJourney,
      DigiMamaNavTab.profile: strings.navProfile,
    };

    return Scaffold(
      backgroundColor: DigiMamaColors.canvas,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                children: [
                  // Top Bar: CARELOOP + Stars XP + Add
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(tr('CARELOOP'), style: DigiMamaTypography.overline()),
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 7,
                            ),
                            decoration: BoxDecoration(
                              color: DigiMamaColors.butterCard,
                              borderRadius: BorderRadius.circular(
                                DigiMamaRadii.pill,
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.star_rounded,
                                  size: 16,
                                  color: DigiMamaColors.butterHeadingAccent,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  '$xpStars',
                                  style: DigiMamaTypography.caption(
                                    color: DigiMamaColors.charcoal,
                                  ).copyWith(fontWeight: FontWeight.w700),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          DigiMamaCircleIconButton(
                            icon: const Icon(Icons.add_rounded, size: 22),
                            backgroundColor: DigiMamaColors.charcoal,
                            foregroundColor: Colors.white,
                            size: 46,
                            onTap: _openAddAppointmentSheet,
                            semanticLabel: tr('Add visit'),
                          ),
                        ],
                      ),
                    ],
                  ),

                  const SizedBox(height: 12),

                  // Gamified Asha Stage Card (Large interactive Asha + Progress Ring)
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      gradient: DigiMamaColors.mintPanelGradient,
                      borderRadius: BorderRadius.circular(
                        DigiMamaRadii.insightCard,
                      ),
                      boxShadow: DigiMamaShadows.softCard,
                    ),
                    child: Row(
                      children: [
                        AshaMascot(
                          controller: _ashaController,
                          size: 138,
                          onTap: () => _ashaController.happyJump(),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                strings.weekLabel(metrics.completedWeeks),
                                style: DigiMamaTypography.heroTitle(
                                  color: Colors.white,
                                ).copyWith(fontSize: 26),
                              ),
                              const SizedBox(height: 8),
                              // Progress Bar
                              ClipRRect(
                                borderRadius: BorderRadius.circular(99),
                                child: LinearProgressIndicator(
                                  value: metrics.progress.clamp(0.08, 1.0),
                                  minHeight: 10,
                                  backgroundColor: Colors.white.withValues(
                                    alpha: 0.28,
                                  ),
                                  valueColor:
                                      const AlwaysStoppedAnimation<Color>(
                                        DigiMamaColors.butterCard,
                                      ),
                                ),
                              ),
                              const SizedBox(height: 8),
                              Row(
                                children: [
                                  _MiniStatChip(
                                    label:
                                        '$completedCount/${milestones.length}',
                                    icon: Icons.check_circle_rounded,
                                  ),
                                  const SizedBox(width: 6),
                                  _MiniStatChip(
                                    label: '${metrics.progressPercent}%',
                                    icon: Icons.bolt_rounded,
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  // What to do & eat this week (tracks the pregnancy week).
                  if (showWeekCard) ...[
                    const SizedBox(height: 14),
                    _ThisWeekCard(
                      strings: strings,
                      guide: journey.guide,
                      isBaby: journey.isPostpartum,
                      prompt:
                          ref.watch(userProfileProvider).stage ==
                              MaternalStage.pregnant
                          ? strings.howFarAlongPrompt
                          : strings.howOldIsBaby,
                      onChangeWeek: () => openPregnancyWeekScreen(
                        context,
                        onOpenJourney: () {},
                      ),
                      onOpenAsha: widget.onOpenAsha,
                    ),
                  ],

                  const SizedBox(height: 20),

                  // Winding Duolingo-Style Visual Milestone Path
                  ...milestones.asMap().entries.map((entry) {
                    final idx = entry.key;
                    final item = entry.value;
                    final isDone = item.status == AppointmentStatus.completed;
                    final isNext = item.status == AppointmentStatus.nextUp;
                    final alignLeft = idx.isEven;

                    return Column(
                      children: [
                        if (idx > 0)
                          Container(
                            width: 4,
                            height: 22,
                            decoration: BoxDecoration(
                              color: isDone || isNext
                                  ? DigiMamaColors.mintTop
                                  : DigiMamaColors.divider,
                              borderRadius: BorderRadius.circular(99),
                            ),
                          ),
                        Row(
                          mainAxisAlignment: alignLeft
                              ? MainAxisAlignment.start
                              : MainAxisAlignment.end,
                          children: [
                            if (!alignLeft && isNext) ...[
                              Image.asset(
                                AshaMood.encouraging.assetPath,
                                width: 78,
                                height: 78,
                                fit: BoxFit.contain,
                              ),
                              const SizedBox(width: 8),
                            ],
                            Flexible(
                              child: Semantics(
                                button: true,
                                label: tr(item.title),
                                child: InkWell(
                                  onTap: () => _openMilestoneSheet(item),
                                  borderRadius: BorderRadius.circular(
                                    DigiMamaRadii.bentoCard,
                                  ),
                                  child: Container(
                                    constraints: const BoxConstraints(
                                      maxWidth: 256,
                                    ),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 14,
                                      vertical: 14,
                                    ),
                                    decoration: BoxDecoration(
                                      color: isNext
                                          ? DigiMamaColors.butterCard
                                          : Colors.white,
                                      borderRadius: BorderRadius.circular(
                                        DigiMamaRadii.bentoCard,
                                      ),
                                      border: isNext
                                          ? Border.all(
                                              color: DigiMamaColors.charcoal,
                                              width: 2,
                                            )
                                          : null,
                                      boxShadow: DigiMamaShadows.softCard,
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Container(
                                          width: 50,
                                          height: 50,
                                          decoration: BoxDecoration(
                                            color: isDone
                                                ? DigiMamaColors.mintTop
                                                : isNext
                                                ? DigiMamaColors.charcoal
                                                : DigiMamaColors.canvas,
                                            shape: BoxShape.circle,
                                          ),
                                          child: Icon(
                                            isDone
                                                ? Icons.check_rounded
                                                : isNext
                                                ? Icons.play_arrow_rounded
                                                : Icons.lock_clock_outlined,
                                            color: isDone || isNext
                                                ? Colors.white
                                                : DigiMamaColors.textSubtle,
                                            size: 24,
                                          ),
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                tr(item.title),
                                                style:
                                                    DigiMamaTypography.bodyMedium()
                                                        .copyWith(
                                                          fontWeight:
                                                              FontWeight.w600,
                                                        ),
                                                maxLines: 2,
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                              const SizedBox(height: 2),
                                              Text(
                                                tr(item.timingLabel),
                                                style:
                                                    DigiMamaTypography.caption(),
                                                maxLines: 1,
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
                            ),
                            if (alignLeft && isDone) ...[
                              const SizedBox(width: 8),
                              Image.asset(
                                AshaMood.celebrating.assetPath,
                                width: 72,
                                height: 72,
                                fit: BoxFit.contain,
                              ),
                            ],
                          ],
                        ),
                      ],
                    );
                  }),

                  const SizedBox(height: 20),

                  // Compact 2-Button Care Action Row
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: () =>
                              widget.onSelectTab(DigiMamaNavTab.profile),
                          icon: const Icon(
                            Icons.directions_car_outlined,
                            size: 18,
                          ),
                          label: Text(strings.transportSupportBtn),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: widget.onOpenAsha,
                          icon: const Icon(
                            Icons.chat_bubble_outline_rounded,
                            size: 18,
                          ),
                          label: Text(strings.askAsha),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: DigiMamaColors.lightMint,
                            foregroundColor: DigiMamaColors.primaryTeal,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            DigiMamaFloatingBottomNav(
              activeTab: DigiMamaNavTab.journey,
              onSelect: widget.onSelectTab,
              labels: navLabels,
            ),
          ],
        ),
      ),
    );
  }
}

class _MiniStatChip extends StatelessWidget {
  const _MiniStatChip({required this.label, required this.icon});
  final String label;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.24),
        borderRadius: BorderRadius.circular(DigiMamaRadii.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: Colors.white),
          const SizedBox(width: 4),
          Text(
            label,
            style: DigiMamaTypography.caption(
              color: Colors.white,
            ).copyWith(fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}

/// "This week": what is usually done and eaten at the mother's current
/// pregnancy week. Before she has chosen her week, asks her to.
class _ThisWeekCard extends StatelessWidget {
  const _ThisWeekCard({
    required this.strings,
    required this.guide,
    required this.isBaby,
    required this.prompt,
    required this.onChangeWeek,
    required this.onOpenAsha,
  });

  final AppStrings strings;
  final PregnancyWeekGuide? guide;
  final bool isBaby;
  final String prompt;
  final VoidCallback onChangeWeek;
  final VoidCallback onOpenAsha;

  @override
  Widget build(BuildContext context) {
    final g = guide;
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(DigiMamaRadii.insightCard),
        boxShadow: DigiMamaShadows.softCard,
      ),
      child: g == null
          ? InkWell(
              onTap: onChangeWeek,
              child: Row(
                children: [
                  Image.asset(
                    AshaMood.askingQuestion.assetPath,
                    width: 56,
                    height: 56,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(prompt, style: DigiMamaTypography.bodyMedium()),
                  ),
                  const Icon(
                    Icons.chevron_right_rounded,
                    color: DigiMamaColors.primaryTeal,
                  ),
                ],
              ),
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        isBaby
                            ? '${strings.thisWeekLabel.toUpperCase()} · '
                                  '${strings.babyAge(g.week).toUpperCase()}'
                            : '${strings.thisWeekLabel.toUpperCase()} · '
                                  '${strings.weekLabel(g.week).toUpperCase()}',
                        style: DigiMamaTypography.overline(
                          color: DigiMamaColors.primaryTeal,
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: onChangeWeek,
                      style: TextButton.styleFrom(
                        minimumSize: const Size(48, 40),
                        foregroundColor: DigiMamaColors.primaryTeal,
                      ),
                      child: Text(strings.changeLabel),
                    ),
                  ],
                ),
                Text(
                  g.headline,
                  style: DigiMamaTypography.cardTitle().copyWith(fontSize: 19),
                ),
                const SizedBox(height: 4),
                Text(
                  g.babyUpdate,
                  style: DigiMamaTypography.caption(
                    color: DigiMamaColors.textMuted,
                  ),
                ),
                const SizedBox(height: 14),
                _GuideList(
                  title: strings.whatToDo,
                  icon: Icons.check_circle_rounded,
                  color: DigiMamaColors.mintBottom,
                  items: g.todos,
                ),
                const SizedBox(height: 10),
                _GuideList(
                  title: strings.whatToEat,
                  icon: Icons.restaurant_rounded,
                  color: DigiMamaColors.butterHeadingAccent,
                  items: g.foods,
                ),
                const SizedBox(height: 4),
                Text(
                  isBaby
                      ? PostpartumWeekGuides.dangerSigns
                      : pregnancyFoodsToAvoid,
                  style: DigiMamaTypography.caption(),
                ),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton.icon(
                    onPressed: onOpenAsha,
                    icon: const Icon(
                      Icons.chat_bubble_outline_rounded,
                      size: 16,
                    ),
                    label: Text(tr('Ask Asha')),
                    style: TextButton.styleFrom(
                      foregroundColor: DigiMamaColors.primaryTeal,
                      minimumSize: const Size(48, 44),
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}

class _GuideList extends StatelessWidget {
  const _GuideList({
    required this.title,
    required this.icon,
    required this.color,
    required this.items,
  });

  final String title;
  final IconData icon;
  final Color color;
  final List<String> items;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: DigiMamaTypography.bodyMedium(
            color: DigiMamaColors.textHeading,
          ).copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 6),
        for (final item in items)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 1),
                  child: Icon(icon, size: 17, color: color),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    item,
                    style: DigiMamaTypography.body(
                      color: DigiMamaColors.textBody,
                    ).copyWith(fontSize: 13.5, height: 1.35),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
