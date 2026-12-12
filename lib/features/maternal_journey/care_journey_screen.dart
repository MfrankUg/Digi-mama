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
                    Text(item.title, style: DigiMamaTypography.cardTitle()),
                    const SizedBox(height: 2),
                    Text(
                      '${item.timingLabel} · ${item.facility}',
                      style: DigiMamaTypography.caption(),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (item.questions.isNotEmpty) ...[
            const SizedBox(height: 14),
            ...item.questions.take(2).map(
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
                          child: Text(q, style: DigiMamaTypography.caption()),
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
                  child: const Text('Transport'),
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
                  child: Text(isDone ? 'Done' : 'Complete +50 pts'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _openAddAppointmentSheet() {
    final titleCtrl = TextEditingController(text: 'Antenatal Visit');
    final facilityCtrl = TextEditingController(text: 'Kampala Women\'s');
    DateTime pickedDate = DateTime.now().add(const Duration(days: 5));

    showDigiMamaSheet(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Add Visit', style: DigiMamaTypography.cardTitle()),
            const SizedBox(height: 12),
            TextField(
              controller: titleCtrl,
              decoration: const InputDecoration(hintText: 'Visit name'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: facilityCtrl,
              decoration: const InputDecoration(hintText: 'Clinic / Hospital'),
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
                await ref.read(appointmentsProvider.notifier).addAppointment(
                      title: titleCtrl.text.trim(),
                      facility: facilityCtrl.text.trim().isEmpty
                          ? 'Clinic'
                          : facilityCtrl.text.trim(),
                      timingLabel: DateFormat('EEE, d MMM').format(pickedDate),
                      scheduledAt: pickedDate,
                    );
                _ashaController.happyJump();
                if (ctx.mounted) Navigator.of(ctx).pop();
              },
              child: const Text('Save Visit'),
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
    final milestones = ref.watch(appointmentsProvider);
    final completedCount =
        milestones.where((m) => m.status == AppointmentStatus.completed).length;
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
                      Text('CARELOOP', style: DigiMamaTypography.overline()),
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 7,
                            ),
                            decoration: BoxDecoration(
                              color: DigiMamaColors.butterCard,
                              borderRadius:
                                  BorderRadius.circular(DigiMamaRadii.pill),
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
                            semanticLabel: 'Add visit',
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
                      borderRadius:
                          BorderRadius.circular(DigiMamaRadii.insightCard),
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
                                  backgroundColor:
                                      Colors.white.withValues(alpha: 0.28),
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
                                    label: '$completedCount/${milestones.length}',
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
                                label: item.title,
                                child: InkWell(
                                  onTap: () => _openMilestoneSheet(item),
                                  borderRadius: BorderRadius.circular(
                                    DigiMamaRadii.bentoCard,
                                  ),
                                  child: Container(
                                    constraints:
                                        const BoxConstraints(maxWidth: 256),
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
                                                item.title,
                                                style: DigiMamaTypography
                                                    .bodyMedium()
                                                    .copyWith(
                                                  fontWeight: FontWeight.w600,
                                                ),
                                                maxLines: 2,
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                              const SizedBox(height: 2),
                                              Text(
                                                item.timingLabel,
                                                style: DigiMamaTypography
                                                    .caption(),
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
                          icon: const Icon(Icons.directions_car_outlined, size: 18),
                          label: Text(strings.transportSupportBtn),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: widget.onOpenAsha,
                          icon: const Icon(Icons.chat_bubble_outline_rounded, size: 18),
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
            style: DigiMamaTypography.caption(color: Colors.white)
                .copyWith(fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}
