import 'package:fl_chart/fl_chart.dart';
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
import '../../core/localization/tr.dart';

/// Gamified, visual-first Baby Growth Tracker with large interactive Asha,
/// metric tiles, progress bars, interactive daily check-in, and weight chart.
class BabyGrowthScreen extends ConsumerStatefulWidget {
  const BabyGrowthScreen({
    super.key,
    required this.onBack,
    required this.onOpenAsha,
  });

  final VoidCallback onBack;
  final VoidCallback onOpenAsha;

  @override
  ConsumerState<BabyGrowthScreen> createState() => _BabyGrowthScreenState();
}

class _BabyGrowthScreenState extends ConsumerState<BabyGrowthScreen> {
  late final AshaController _ashaController;
  int _dailyKicks = 4;

  @override
  void initState() {
    super.initState();
    _ashaController = AshaController(defaultMood: AshaMood.pointToProgress);
  }

  @override
  void dispose() {
    _ashaController.dispose();
    super.dispose();
  }

  void _logKick() {
    setState(() => _dailyKicks = (_dailyKicks + 1).clamp(0, 10));
    if (_dailyKicks >= 10) {
      _ashaController.celebrateMilestone();
    } else {
      _ashaController.happyJump();
    }
  }

  void _openAddRecordSheet() {
    final weightCtrl = TextEditingController();
    final heightCtrl = TextEditingController();

    showDigiMamaSheet(
      context: context,
      builder: (ctx) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(tr('Log Growth'), style: DigiMamaTypography.cardTitle()),
          const SizedBox(height: 14),
          TextField(
            controller: weightCtrl,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(hintText: tr('Weight (kg), e.g. 4.8')),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: heightCtrl,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(hintText: tr('Length (cm), e.g. 56.0')),
          ),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: () async {
              final w = double.tryParse(weightCtrl.text.trim());
              final h = double.tryParse(heightCtrl.text.trim());
              if (w == null || h == null || w <= 0 || h <= 0) return;
              await ref
                  .read(babyGrowthProvider.notifier)
                  .addRecord(weightKg: w, heightCm: h);
              _ashaController.celebrate();
              if (ctx.mounted) Navigator.of(ctx).pop();
            },
            child: Text(tr('Save +30 pts')),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(userProfileProvider);
    final metrics = ref.watch(pregnancyMetricsProvider);
    final records = ref.watch(babyGrowthProvider);
    final latest = records.isNotEmpty ? records.last : null;
    final babyAge = profile.babyBirthDate != null
        ? BabyAgeCalculator.calculate(birthDate: profile.babyBirthDate!)
        : null;

    return Scaffold(
      backgroundColor: DigiMamaColors.canvas,
      body: SafeArea(
        child: Column(
          children: [
            // Clean Header
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 6),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  DigiMamaCircleIconButton(
                    icon: const Icon(Icons.chevron_left_rounded, size: 22),
                    onTap: widget.onBack,
                    semanticLabel: tr('Back'),
                    size: 48,
                  ),
                  Text(tr('Baby Growth'), style: DigiMamaTypography.subtitle()),
                  DigiMamaCircleIconButton(
                    icon: const Icon(Icons.add_rounded, size: 22),
                    backgroundColor: DigiMamaColors.charcoal,
                    foregroundColor: Colors.white,
                    onTap: _openAddRecordSheet,
                    semanticLabel: tr('Log measurement'),
                    size: 48,
                  ),
                ],
              ),
            ),

            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 6, 20, 24),
                children: [
                  // Gamified Hero Stage with Large Interactive Asha
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: DigiMamaColors.butterCard,
                      borderRadius: BorderRadius.circular(
                        DigiMamaRadii.insightCard,
                      ),
                      boxShadow: DigiMamaShadows.butterCard,
                    ),
                    child: Row(
                      children: [
                        AshaMascot(
                          controller: _ashaController,
                          size: 146,
                          onTap: () => _ashaController.celebrate(),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                babyAge != null
                                    ? babyAge.displayAge
                                    : 'Week ${metrics.completedWeeks}',
                                style: DigiMamaTypography.heroTitle().copyWith(
                                  fontSize: 25,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                PregnancyCalculator.sizeComparisonForWeek(
                                  metrics.completedWeeks,
                                ).split('·').first.trim(),
                                style: DigiMamaTypography.bodyMedium(
                                  color: DigiMamaColors.butterHeadingAccent,
                                ),
                              ),
                              const SizedBox(height: 10),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(99),
                                child: LinearProgressIndicator(
                                  value: metrics.progress.clamp(0.08, 1.0),
                                  minHeight: 10,
                                  backgroundColor: Colors.white.withValues(
                                    alpha: 0.6,
                                  ),
                                  valueColor:
                                      const AlwaysStoppedAnimation<Color>(
                                        DigiMamaColors.primaryTeal,
                                      ),
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '${metrics.progressPercent}% · ${AppStrings(currentAppLanguage).trimesterFullLabel(metrics.trimester)}',
                                style: DigiMamaTypography.caption(
                                  color: DigiMamaColors.butterSubtext,
                                ).copyWith(fontWeight: FontWeight.w600),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 14),

                  // 3 Visual Metric Tiles (Weight, Height, Checks)
                  Row(
                    children: [
                      Expanded(
                        child: _MetricTile(
                          value: latest != null
                              ? '${latest.weightKg.toStringAsFixed(1)} kg'
                              : '--',
                          label: tr('Weight'),
                          color: DigiMamaColors.lightMint,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _MetricTile(
                          value: latest != null
                              ? '${latest.heightCm.toStringAsFixed(0)} cm'
                              : '--',
                          label: tr('Length'),
                          color: DigiMamaColors.skyCard,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _MetricTile(
                          value: '${records.length}',
                          label: tr('Checks'),
                          color: DigiMamaColors.coralCard,
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 14),

                  // Gamified Daily Movement / Kick Goal Bar
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(
                        DigiMamaRadii.bentoCard,
                      ),
                      boxShadow: DigiMamaShadows.softCard,
                    ),
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              tr('Daily Movement'),
                              style: DigiMamaTypography.bodyMedium().copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            Text(
                              '$_dailyKicks / 10',
                              style: DigiMamaTypography.bodyMedium(
                                color: DigiMamaColors.primaryTeal,
                              ).copyWith(fontWeight: FontWeight.w700),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(99),
                                child: LinearProgressIndicator(
                                  value: (_dailyKicks / 10).clamp(0.0, 1.0),
                                  minHeight: 12,
                                  backgroundColor: DigiMamaColors.canvas,
                                  valueColor:
                                      const AlwaysStoppedAnimation<Color>(
                                        DigiMamaColors.mintTop,
                                      ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            ElevatedButton(
                              onPressed: _logKick,
                              style: ElevatedButton.styleFrom(
                                minimumSize: const Size(64, 42),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                ),
                              ),
                              child: const Text('+1'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 14),

                  // Clean Weight Curve Chart
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(
                        DigiMamaRadii.bentoCard,
                      ),
                      boxShadow: DigiMamaShadows.softCard,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              tr('Weight Curve (kg)'),
                              style: DigiMamaTypography.bodyMedium().copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            TextButton(
                              onPressed: widget.onOpenAsha,
                              child: Text(tr('Ask Asha')),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        if (records.length < 2)
                          Text(
                            tr('Tap + to plot your curve'),
                            style: DigiMamaTypography.caption(),
                          )
                        else
                          SizedBox(
                            height: 170,
                            child: LineChart(
                              LineChartData(
                                gridData: const FlGridData(show: true),
                                borderData: FlBorderData(show: false),
                                titlesData: const FlTitlesData(
                                  topTitles: AxisTitles(
                                    sideTitles: SideTitles(showTitles: false),
                                  ),
                                  rightTitles: AxisTitles(
                                    sideTitles: SideTitles(showTitles: false),
                                  ),
                                  bottomTitles: AxisTitles(
                                    sideTitles: SideTitles(showTitles: false),
                                  ),
                                ),
                                lineBarsData: [
                                  LineChartBarData(
                                    isCurved: true,
                                    color: DigiMamaColors.primaryTeal,
                                    barWidth: 4,
                                    dotData: const FlDotData(show: true),
                                    belowBarData: BarAreaData(
                                      show: true,
                                      color: DigiMamaColors.mintTop.withValues(
                                        alpha: 0.25,
                                      ),
                                    ),
                                    spots: records
                                        .asMap()
                                        .entries
                                        .map(
                                          (e) => FlSpot(
                                            e.key.toDouble(),
                                            e.value.weightKg,
                                          ),
                                        )
                                        .toList(),
                                  ),
                                ],
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 14),

                  // Compact History Pills
                  ...records.reversed.map(
                    (rec) => Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(DigiMamaRadii.pill),
                        boxShadow: DigiMamaShadows.softCard,
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            DateFormat('d MMM').format(rec.recordedAt),
                            style: DigiMamaTypography.bodyMedium().copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Text(
                            '${rec.weightKg.toStringAsFixed(1)} kg · ${rec.heightCm.toStringAsFixed(1)} cm',
                            style: DigiMamaTypography.bodyMedium(
                              color: DigiMamaColors.primaryTeal,
                            ).copyWith(fontWeight: FontWeight.w600),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MetricTile extends StatelessWidget {
  const _MetricTile({
    required this.value,
    required this.label,
    required this.color,
  });

  final String value;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 10),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(DigiMamaRadii.milestoneCard),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: DigiMamaTypography.cardTitle().copyWith(fontSize: 18),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: DigiMamaTypography.caption(color: DigiMamaColors.charcoal),
          ),
        ],
      ),
    );
  }
}
