import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/design_system/digimama_widgets.dart';
import '../../core/theme/digimama_colors.dart';
import '../../core/theme/digimama_theme.dart';
import '../../core/theme/digimama_typography.dart';
import '../../shared/data/digimama_content.dart';
import '../../shared/providers/app_providers.dart';
import '../asha/asha_controller.dart';
import '../asha/asha_mascot.dart';
import '../../core/localization/tr.dart';

/// Duolingo-inspired maternal learning map & interactive offline lesson player.
/// Positive reinforcement only — zero guilt or streak-loss penalties.
class LearningScreen extends ConsumerWidget {
  const LearningScreen({
    super.key,
    this.onBack,
    this.onSelectTab,
  });

  final VoidCallback? onBack;
  final ValueChanged<DigiMamaNavTab>? onSelectTab;

  void _openLesson(BuildContext context, WidgetRef ref, LearningLesson lesson) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => _LessonPlayerScreen(lesson: lesson),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final completed = ref.watch(learningProgressProvider);
    final strings = ref.watch(appStringsProvider);
    final lessons = MaternalCurriculum.lessons;
    final progress = lessons.isEmpty ? 0.0 : completed.length / lessons.length;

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
        bottom: onSelectTab == null,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  if (onBack != null)
                    DigiMamaCircleIconButton(
                      icon: const Icon(Icons.chevron_left_rounded, size: 22),
                      onTap: onBack!,
                      semanticLabel: tr('Back'),
                      size: 48,
                    )
                  else
                    const SizedBox(width: 48),
                  Text(strings.navLearn, style: DigiMamaTypography.subtitle()),
                  const SizedBox(width: 48),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                children: [
                  // Positive progress header card
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      gradient: DigiMamaColors.mintPanelGradient,
                      borderRadius:
                          BorderRadius.circular(DigiMamaRadii.bentoCard),
                    ),
                    child: Row(
                      children: [
                        Image.asset(
                          completed.length == lessons.length
                              ? AshaMood.milestoneCelebration.assetPath
                              : AshaMood.pointToProgress.assetPath,
                          width: 66,
                          height: 66,
                          fit: BoxFit.contain,
                          semanticLabel: tr('Asha learning guide'),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                tr('Learn at your own pace'),
                                style: DigiMamaTypography.cardTitle(
                                  color: Colors.white,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                tr('{completedLength} of {lessonsLength} offline sessions completed', {'completedLength': completed.length, 'lessonsLength': lessons.length}),
                                style: DigiMamaTypography.caption(
                                  color: Colors.white.withValues(alpha: 0.92),
                                ),
                              ),
                              const SizedBox(height: 8),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(99),
                                child: LinearProgressIndicator(
                                  value: progress,
                                  minHeight: 7,
                                  backgroundColor:
                                      Colors.white.withValues(alpha: 0.3),
                                  valueColor:
                                      const AlwaysStoppedAnimation<Color>(
                                    DigiMamaColors.butterCard,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 18),

                  // Learning Journey Nodes
                  ...lessons.asMap().entries.map((entry) {
                    final index = entry.key;
                    final lesson = entry.value;
                    final isDone = completed.contains(lesson.id);
                    final isRecommended = !isDone &&
                        lessons
                            .take(index)
                            .every((prev) => completed.contains(prev.id));

                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Semantics(
                        button: true,
                        label: '${lesson.title}, ${lesson.durationLabel}',
                        child: InkWell(
                          onTap: () => _openLesson(context, ref, lesson),
                          borderRadius: BorderRadius.circular(
                            DigiMamaRadii.milestoneCard,
                          ),
                          child: Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(
                                DigiMamaRadii.milestoneCard,
                              ),
                              border: isRecommended
                                  ? Border.all(
                                      color: DigiMamaColors.primaryTeal,
                                      width: 1.8,
                                    )
                                  : null,
                              boxShadow: DigiMamaShadows.softCard,
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 48,
                                  height: 48,
                                  decoration: BoxDecoration(
                                    color: isDone
                                        ? DigiMamaColors.mintTop
                                        : Color(lesson.accentHex),
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(
                                    isDone
                                        ? Icons.check_rounded
                                        : lesson.isSafetyCritical
                                            ? Icons.health_and_safety_outlined
                                            : Icons.play_arrow_rounded,
                                    color: isDone
                                        ? Colors.white
                                        : DigiMamaColors.charcoal,
                                  ),
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Wrap(
                                        spacing: 8,
                                        runSpacing: 4,
                                        crossAxisAlignment:
                                            WrapCrossAlignment.center,
                                        children: [
                                          Text(
                                            lesson.category.toUpperCase(),
                                            style: DigiMamaTypography.overline()
                                                .copyWith(fontSize: 10.5),
                                          ),
                                          if (isRecommended)
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                horizontal: 8,
                                                vertical: 2,
                                              ),
                                              decoration: BoxDecoration(
                                                color: DigiMamaColors.lightMint,
                                                borderRadius:
                                                    BorderRadius.circular(99),
                                              ),
                                              child: Text(
                                                tr('NEXT'),
                                                style:
                                                    DigiMamaTypography.overline()
                                                        .copyWith(fontSize: 9.5),
                                              ),
                                            ),
                                        ],
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        lesson.title,
                                        style: DigiMamaTypography.bodyMedium()
                                            .copyWith(
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        tr('{durationLabel} · Offline audio & quiz', {'durationLabel': lesson.durationLabel}),
                                        style: DigiMamaTypography.caption(),
                                      ),
                                    ],
                                  ),
                                ),
                                const Icon(
                                  Icons.chevron_right_rounded,
                                  color: DigiMamaColors.textSubtle,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    );
                  }),
                ],
              ),
            ),
            if (onSelectTab != null)
              DigiMamaFloatingBottomNav(
                activeTab: DigiMamaNavTab.learn,
                onSelect: onSelectTab!,
                labels: navLabels,
              ),
          ],
        ),
      ),
    );
  }
}

class _LessonPlayerScreen extends ConsumerStatefulWidget {
  const _LessonPlayerScreen({required this.lesson});
  final LearningLesson lesson;

  @override
  ConsumerState<_LessonPlayerScreen> createState() =>
      _LessonPlayerScreenState();
}

class _LessonPlayerScreenState extends ConsumerState<_LessonPlayerScreen> {
  // 0..cards.length-1 = cards, cards.length = quiz, cards.length+1 = summary
  int _stage = 0;
  int? _selectedOption;
  late final AshaController _celebrateController;

  @override
  void initState() {
    super.initState();
    _celebrateController = AshaController();
  }

  @override
  void dispose() {
    _celebrateController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final lesson = widget.lesson;
    final totalStages = lesson.cards.length + 2;
    final isQuiz = _stage == lesson.cards.length;
    final isSummary = _stage == lesson.cards.length + 1;

    return Scaffold(
      backgroundColor: DigiMamaColors.canvas,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 10),
              child: Row(
                children: [
                  DigiMamaCircleIconButton(
                    icon: const Icon(Icons.close_rounded, size: 20),
                    onTap: () => Navigator.of(context).pop(),
                    semanticLabel: tr('Close lesson'),
                    size: 46,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(99),
                      child: LinearProgressIndicator(
                        value: (_stage + 1) / totalStages,
                        minHeight: 8,
                        backgroundColor: DigiMamaColors.divider,
                        valueColor: const AlwaysStoppedAnimation<Color>(
                          DigiMamaColors.mintTop,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (!isQuiz && !isSummary) ...[
                      Row(
                        children: [
                          ClipOval(
                            child: Image.asset(
                              'assets/images/mimi.png',
                              width: 54,
                              height: 54,
                              fit: BoxFit.cover,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              _stage == 0 ? lesson.ashaIntro : lesson.title,
                              style: DigiMamaTypography.bodyMedium(),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 18),
                      Container(
                        padding: const EdgeInsets.all(22),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius:
                              BorderRadius.circular(DigiMamaRadii.insightCard),
                          boxShadow: DigiMamaShadows.softCard,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'CARD ${_stage + 1} OF ${lesson.cards.length}',
                              style: DigiMamaTypography.overline(),
                            ),
                            const SizedBox(height: 10),
                            Text(
                              lesson.cards[_stage],
                              style: DigiMamaTypography.cardTitle().copyWith(
                                fontSize: 19,
                                height: 1.45,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            const SizedBox(height: 14),
                            OutlinedButton.icon(
                              onPressed: () {
                                ref.read(voiceEngineProvider).speak(
                                      lesson.cards[_stage],
                                      ref.read(appLanguageProvider),
                                    );
                              },
                              icon: const Icon(Icons.volume_up_outlined, size: 18),
                              label: Text(tr('Listen aloud')),
                              style: OutlinedButton.styleFrom(
                                shape: const StadiumBorder(),
                                foregroundColor: DigiMamaColors.primaryTeal,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ] else if (isQuiz) ...[
                      Text(tr('QUICK CHECK-IN'), style: DigiMamaTypography.overline()),
                      const SizedBox(height: 6),
                      Text(
                        lesson.activity.question,
                        style: DigiMamaTypography.sectionTitle(),
                      ),
                      const SizedBox(height: 16),
                      ...lesson.activity.options.asMap().entries.map((opt) {
                        final idx = opt.key;
                        final selected = _selectedOption == idx;
                        final isCorrect = idx == lesson.activity.correctIndex;
                        Color bg = Colors.white;
                        if (_selectedOption != null && selected) {
                          bg = isCorrect
                              ? DigiMamaColors.lightMint
                              : DigiMamaColors.coralCard;
                        }
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: InkWell(
                            onTap: () => setState(() => _selectedOption = idx),
                            borderRadius: BorderRadius.circular(
                              DigiMamaRadii.milestoneCard,
                            ),
                            child: Container(
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: bg,
                                borderRadius: BorderRadius.circular(
                                  DigiMamaRadii.milestoneCard,
                                ),
                                border: Border.all(
                                  color: selected
                                      ? DigiMamaColors.charcoal
                                      : DigiMamaColors.borderSubtle,
                                  width: selected ? 1.8 : 1,
                                ),
                              ),
                              child: Text(
                                opt.value,
                                style: DigiMamaTypography.bodyMedium(),
                              ),
                            ),
                          ),
                        );
                      }),
                      if (_selectedOption != null) ...[
                        const SizedBox(height: 10),
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: DigiMamaColors.butterTint,
                            borderRadius:
                                BorderRadius.circular(DigiMamaRadii.innerCard),
                          ),
                          child: Text(
                            lesson.activity.explanation,
                            style: DigiMamaTypography.body(
                              color: DigiMamaColors.textPrimary,
                            ),
                          ),
                        ),
                      ],
                    ] else ...[
                      const SizedBox(height: 12),
                      Center(
                        child: AshaMascot(
                          controller: _celebrateController,
                          size: 174,
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.all(22),
                        decoration: BoxDecoration(
                          color: DigiMamaColors.butterPrompt,
                          borderRadius:
                              BorderRadius.circular(DigiMamaRadii.bentoCard),
                        ),
                        child: Column(
                          children: [
                            Text(
                              tr('Well done, Mama!'),
                              style: DigiMamaTypography.sectionTitle(),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              lesson.summary,
                              textAlign: TextAlign.center,
                              style: DigiMamaTypography.body(),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
              child: SizedBox(
                width: double.infinity,
                height: 54,
                child: ElevatedButton(
                  onPressed: isQuiz && _selectedOption == null
                      ? null
                      : () async {
                          if (!isSummary) {
                            setState(() => _stage++);
                            if (_stage == lesson.cards.length + 1) {
                              _celebrateController.celebrate();
                            }
                          } else {
                            await ref
                                .read(learningProgressProvider.notifier)
                                .markCompleted(lesson.id);
                            if (context.mounted) Navigator.of(context).pop();
                          }
                        },
                  child: Text(
                    isSummary
                        ? tr('Complete Session')
                        : isQuiz
                            ? tr('See Summary')
                            : tr('Next'),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
