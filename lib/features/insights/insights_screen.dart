import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/design_system/digimama_widgets.dart';
import '../../core/theme/digimama_colors.dart';
import '../../core/theme/digimama_theme.dart';
import '../../core/theme/digimama_typography.dart';
import '../../shared/data/digimama_content.dart';
import '../../shared/data/pregnancy_week_guide.dart';
import '../../shared/models/maternal_models.dart';
import '../../shared/providers/app_providers.dart';
import '../../core/localization/tr.dart';

/// Faithfully migrated Phone 3 ("AI Pregnancy Insights") with editorial cards,
/// expandable week growth tracker pill, and quick gateways to Learning,
/// Nutrition, and Baby Growth tracking.
class InsightsScreen extends ConsumerStatefulWidget {
  const InsightsScreen({
    super.key,
    required this.onBack,
    required this.onSelectTab,
    required this.onOpenAsha,
    required this.onOpenBabyGrowth,
    required this.onOpenNutrition,
    required this.onOpenLearning,
  });

  final VoidCallback onBack;
  final ValueChanged<DigiMamaNavTab> onSelectTab;
  final VoidCallback onOpenAsha;
  final VoidCallback onOpenBabyGrowth;
  final VoidCallback onOpenNutrition;
  final VoidCallback onOpenLearning;

  @override
  ConsumerState<InsightsScreen> createState() => _InsightsScreenState();
}

class _InsightsScreenState extends ConsumerState<InsightsScreen> {
  bool _showTrackerSummary = false;

  void _openArticleSheet(InsightArticle article) {
    showInsightArticleSheet(
      context: context,
      article: article,
      onOpenAsha: widget.onOpenAsha,
    );
  }

  @override
  Widget build(BuildContext context) {
    final strings = ref.watch(appStringsProvider);
    final metrics = ref.watch(pregnancyMetricsProvider);
    final completedLessons = ref.watch(learningProgressProvider);

    final navLabels = {
      DigiMamaNavTab.home: strings.navHome,
      DigiMamaNavTab.learn: strings.navLearn,
      DigiMamaNavTab.care: strings.navCare,
      DigiMamaNavTab.journey: strings.navJourney,
      DigiMamaNavTab.profile: strings.navProfile,
    };

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: DigiMamaColors.insightsBackgroundGradient,
        ),
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              // Header matching Phone 3
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    DigiMamaCircleIconButton(
                      icon: const Icon(Icons.chevron_left_rounded, size: 22),
                      onTap: widget.onBack,
                      semanticLabel: tr('Back to Home'),
                      size: 48,
                    ),
                    Text(
                      strings.aiInsights,
                      style: DigiMamaTypography.subtitle(),
                    ),
                    const SizedBox(width: 48),
                  ],
                ),
              ),

              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 6, 20, 20),
                  children: [
                    // Hero Heading + Vertical Dark Charcoal Pill Button matching Phone 3
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            strings.aiPregnancyInsights,
                            style: DigiMamaTypography.heroTitle().copyWith(
                              fontSize: 31,
                            ),
                          ),
                        ),
                        Semantics(
                          button: true,
                          label: tr('Toggle week growth tracker summary'),
                          child: InkWell(
                            onTap: () => setState(
                              () => _showTrackerSummary = !_showTrackerSummary,
                            ),
                            borderRadius: BorderRadius.circular(
                              DigiMamaRadii.pill,
                            ),
                            child: Container(
                              width: 48,
                              height: 72,
                              decoration: BoxDecoration(
                                color: DigiMamaColors.charcoal,
                                borderRadius: BorderRadius.circular(
                                  DigiMamaRadii.pill,
                                ),
                                boxShadow: DigiMamaShadows.charcoalButton,
                              ),
                              child: AnimatedRotation(
                                turns: _showTrackerSummary ? 0.25 : 0,
                                duration: const Duration(milliseconds: 200),
                                child: const Icon(
                                  Icons.chevron_right_rounded,
                                  color: Colors.white,
                                  size: 24,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 16),

                    if (_showTrackerSummary)
                      Container(
                        margin: const EdgeInsets.only(bottom: 16),
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: DigiMamaColors.charcoal,
                          borderRadius: BorderRadius.circular(
                            DigiMamaRadii.milestoneCard,
                          ),
                          boxShadow: DigiMamaShadows.charcoalButton,
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    tr('WEEK {completedWeeks} GROWTH TRACKER', {'completedWeeks': metrics.completedWeeks}),
                                    style: DigiMamaTypography.overline(
                                      color: DigiMamaColors.mintAccent,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    PregnancyCalculator.sizeComparisonForWeek(
                                      metrics.completedWeeks,
                                    ),
                                    style: DigiMamaTypography.bodyMedium(
                                      color: Colors.white,
                                    ).copyWith(fontWeight: FontWeight.w600),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    tr('Bones hardening & tiny movements starting'),
                                    style: DigiMamaTypography.caption(
                                      color: Colors.white70,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            ElevatedButton(
                              onPressed: widget.onOpenAsha,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: DigiMamaColors.mintTop,
                                foregroundColor: DigiMamaColors.textHeading,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 10,
                                ),
                              ),
                              child: Text(tr('Ask Asha')),
                            ),
                          ],
                        ),
                      ),

                    // Quick Action Strip: Lessons, Nutrition, Growth
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          _QuickToolPill(
                            icon: Icons.school_rounded,
                            label:
                                '${strings.learningJourney} (${completedLessons.length}/${MaternalCurriculum.lessons.length})',
                            color: DigiMamaColors.butterCard,
                            onTap: widget.onOpenLearning,
                          ),
                          const SizedBox(width: 10),
                          _QuickToolPill(
                            icon: Icons.restaurant_rounded,
                            label: strings.nutritionTab,
                            color: DigiMamaColors.lightMint,
                            onTap: widget.onOpenNutrition,
                          ),
                          const SizedBox(width: 10),
                          _QuickToolPill(
                            icon: Icons.show_chart_rounded,
                            label: strings.growthTab,
                            color: DigiMamaColors.coralCard,
                            onTap: widget.onOpenBabyGrowth,
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 16),

                    // Horizontal Editorial Insight Cards matching Phone 3
                    ...(ref.watch(journeyStatusProvider).phase !=
                                JourneyPhase.notSet
                            ? insightArticlesForJourney(
                                ref.watch(journeyStatusProvider),
                              )
                            : DigiMamaContent.insightArticles)
                        .map((article) {
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 14),
                            child: Semantics(
                              button: true,
                              label: '${article.title}: ${article.summary}',
                              child: InkWell(
                                onTap: () => _openArticleSheet(article),
                                borderRadius: BorderRadius.circular(
                                  DigiMamaRadii.insightCard,
                                ),
                                child: Container(
                                  padding: const EdgeInsets.all(10),
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      colors: [
                                        Color(article.tintStartHex),
                                        Colors.white,
                                      ],
                                    ),
                                    borderRadius: BorderRadius.circular(
                                      DigiMamaRadii.insightCard,
                                    ),
                                    border: Border.all(
                                      color: Colors.white.withValues(
                                        alpha: 0.85,
                                      ),
                                    ),
                                    boxShadow: DigiMamaShadows.softCard,
                                  ),
                                  child: Row(
                                    children: [
                                      ClipRRect(
                                        borderRadius: BorderRadius.circular(22),
                                        child: Image.asset(
                                          article.imageAsset,
                                          width: 124,
                                          height: 124,
                                          fit: BoxFit.cover,
                                          semanticLabel: article.title,
                                        ),
                                      ),
                                      const SizedBox(width: 16),
                                      Expanded(
                                        child: Padding(
                                          padding: const EdgeInsets.only(
                                            right: 8,
                                          ),
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                article.title,
                                                style:
                                                    DigiMamaTypography.cardTitle()
                                                        .copyWith(fontSize: 20),
                                              ),
                                              const Padding(
                                                padding: EdgeInsets.symmetric(
                                                  vertical: 10,
                                                ),
                                                child: Divider(
                                                  height: 1,
                                                  color: DigiMamaColors.divider,
                                                ),
                                              ),
                                              Text(
                                                article.summary,
                                                style:
                                                    DigiMamaTypography.caption(
                                                      color: DigiMamaColors
                                                          .textMuted,
                                                    ).copyWith(fontSize: 13),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          );
                        }),

                    // Minimal 1-line educational note
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(
                            Icons.verified_user_outlined,
                            size: 15,
                            color: DigiMamaColors.primaryTeal,
                          ),
                          const SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              strings.ashaDisclaimer,
                              style: DigiMamaTypography.caption(),
                              textAlign: TextAlign.center,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              DigiMamaFloatingBottomNav(
                activeTab: DigiMamaNavTab.home,
                onSelect: widget.onSelectTab,
                labels: navLabels,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _QuickToolPill extends StatelessWidget {
  const _QuickToolPill({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(DigiMamaRadii.pill),
        child: Container(
          height: 44,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(DigiMamaRadii.pill),
            boxShadow: DigiMamaShadows.softCard,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 18, color: DigiMamaColors.charcoal),
              const SizedBox(width: 8),
              Text(
                label,
                style: DigiMamaTypography.caption(
                  color: DigiMamaColors.charcoal,
                ).copyWith(fontWeight: FontWeight.w600),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Opens an insight article in a bottom sheet. Shared by Home and Insights.
void showInsightArticleSheet({
  required BuildContext context,
  required InsightArticle article,
  required VoidCallback onOpenAsha,
}) {
  showDigiMamaSheet(
    context: context,
    builder: (ctx) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: Image.asset(
                article.imageAsset,
                width: 68,
                height: 68,
                fit: BoxFit.cover,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    article.category.toUpperCase(),
                    style: DigiMamaTypography.overline(),
                  ),
                  const SizedBox(height: 2),
                  Text(article.title, style: DigiMamaTypography.cardTitle()),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        Text(article.fullGuidance, style: DigiMamaTypography.body()),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: DigiMamaColors.lightMint,
            borderRadius: BorderRadius.circular(DigiMamaRadii.innerCard),
          ),
          child: Text(
            article.localTip,
            style: DigiMamaTypography.caption(color: DigiMamaColors.deepTeal),
          ),
        ),
        if (article.urgentNote != null) ...[
          const SizedBox(height: 10),
          DigiMamaUrgentBanner(
            title: tr('When to seek urgent care'),
            body: article.urgentNote!,
          ),
        ],
        const SizedBox(height: 18),
        Row(
          children: [
            Expanded(
              child: ElevatedButton(
                onPressed: () {
                  Navigator.of(ctx).pop();
                  onOpenAsha();
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: DigiMamaColors.mintTop,
                  foregroundColor: DigiMamaColors.textHeading,
                ),
                child: Text(tr('Ask Asha')),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: ElevatedButton(
                onPressed: () => Navigator.of(ctx).pop(),
                child: Text(tr('Done')),
              ),
            ),
          ],
        ),
      ],
    ),
  );
}
