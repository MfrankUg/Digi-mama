import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/digimama_colors.dart';
import '../../core/theme/digimama_theme.dart';
import '../../core/theme/digimama_typography.dart';
import '../../shared/data/pregnancy_week_guide.dart';
import '../../shared/providers/app_providers.dart';

class _PlateFoodItem {
  const _PlateFoodItem({
    required this.id,
    required this.name,
    required this.nutrientTag,
    required this.icon,
    required this.ironScore,
    required this.calciumScore,
    required this.proteinScore,
    required this.clinicalNote,
  });

  final String id;
  final String name;
  final String nutrientTag;
  final IconData icon;
  final double ironScore;
  final double calciumScore;
  final double proteinScore;
  final String clinicalNote;
}

class _SafetyQuestItem {
  const _SafetyQuestItem({
    required this.statement,
    required this.isSafe,
    required this.explanation,
  });

  final String statement;
  final bool isSafe;
  final String explanation;
}

/// Interactive 2.5D gamified clinical studio for Maternal Nutrition & Body Care.
/// Syncs with real-time remaining pregnancy weeks and local [hydrationCupsProvider].
class NutritionLearnScreen extends ConsumerStatefulWidget {
  const NutritionLearnScreen({super.key, required this.onOpenAsha});

  final VoidCallback onOpenAsha;

  @override
  ConsumerState<NutritionLearnScreen> createState() =>
      _NutritionLearnScreenState();
}

class _NutritionLearnScreenState extends ConsumerState<NutritionLearnScreen> {
  static const _foods = <_PlateFoodItem>[
    _PlateFoodItem(
      id: 'greens',
      name: 'Dodo & Nakati',
      nutrientTag: 'Iron · Folate',
      icon: Icons.eco_outlined,
      ironScore: 0.45,
      calciumScore: 0.25,
      proteinScore: 0.15,
      clinicalNote:
          'Dark leafy greens boost red blood cells and supply folate for brain & spine growth.',
    ),
    _PlateFoodItem(
      id: 'mukene',
      name: 'Mukene / Fish',
      nutrientTag: 'Calcium · Omega-3',
      icon: Icons.set_meal_outlined,
      ironScore: 0.25,
      calciumScore: 0.55,
      proteinScore: 0.45,
      clinicalNote:
          'Whole small fish deliver bioavailable calcium for fetal bones and DHA for brain development.',
    ),
    _PlateFoodItem(
      id: 'gnut',
      name: 'Groundnut Sauce',
      nutrientTag: 'Protein · Healthy Fat',
      icon: Icons.soup_kitchen_outlined,
      ironScore: 0.20,
      calciumScore: 0.10,
      proteinScore: 0.45,
      clinicalNote:
          'Rich plant protein and healthy fats provide steady maternal energy and healthy baby weight gain.',
    ),
    _PlateFoodItem(
      id: 'beans',
      name: 'Beans & Peas',
      nutrientTag: 'Iron · Fiber',
      icon: Icons.grain_rounded,
      ironScore: 0.40,
      calciumScore: 0.15,
      proteinScore: 0.40,
      clinicalNote:
          'Helps prevent pregnancy anemia and eases constipation with gentle natural fiber.',
    ),
    _PlateFoodItem(
      id: 'citrus',
      name: 'Oranges & Mango',
      nutrientTag: 'Vitamin C Booster',
      icon: Icons.wb_sunny_outlined,
      ironScore: 0.35,
      calciumScore: 0.10,
      proteinScore: 0.05,
      clinicalNote:
          'Vitamin C doubles iron absorption when eaten alongside greens, beans, or your iron tablet.',
    ),
    _PlateFoodItem(
      id: 'milk',
      name: 'Boiled Milk / Yoghurt',
      nutrientTag: 'Calcium · Protein',
      icon: Icons.local_drink_outlined,
      ironScore: 0.05,
      calciumScore: 0.55,
      proteinScore: 0.35,
      clinicalNote:
          'Protects your own bone density while strengthening your baby\'s growing skeleton.',
    ),
  ];

  static const _safetyQuests = <_SafetyQuestItem>[
    _SafetyQuestItem(
      statement:
          'Take your daily iron-folate tablet with orange juice or clean water instead of black tea.',
      isSafe: true,
      explanation:
          'Correct — tea contains tannins that block iron absorption, while Vitamin C boosts it.',
    ),
    _SafetyQuestItem(
      statement:
          'Drink raw, unboiled milk straight from the farm during pregnancy.',
      isSafe: false,
      explanation:
          'Avoid unpasteurized/unboiled milk — always boil or pasteurize milk to prevent harmful infections.',
    ),
    _SafetyQuestItem(
      statement:
          'Cook meat, poultry, and eggs thoroughly until piping hot with no pink centers.',
      isSafe: true,
      explanation:
          'Well-cooked proteins protect both you and your baby from foodborne bacteria and parasites.',
    ),
  ];

  final Set<String> _selectedFoodIds = {'greens', 'citrus'};
  final Map<int, bool> _answeredQuests = {};
  String _lastNote =
      'Tap foods below to build today\'s balanced maternal plate and watch your clinical nutrient meters fill.';

  double get _ironProgress => _foods
      .where((f) => _selectedFoodIds.contains(f.id))
      .fold(0.0, (s, f) => s + f.ironScore)
      .clamp(0.0, 1.0);

  double get _calciumProgress => _foods
      .where((f) => _selectedFoodIds.contains(f.id))
      .fold(0.0, (s, f) => s + f.calciumScore)
      .clamp(0.0, 1.0);

  double get _proteinProgress => _foods
      .where((f) => _selectedFoodIds.contains(f.id))
      .fold(0.0, (s, f) => s + f.proteinScore)
      .clamp(0.0, 1.0);

  int _totalXp(int cups) {
    final plateXp = _selectedFoodIds.length * 15;
    final waterXp = (cups.clamp(0, 8)) * 5;
    final questXp = _answeredQuests.length * 35;
    return plateXp + waterXp + questXp;
  }

  void _toggleFood(_PlateFoodItem food) {
    HapticFeedback.lightImpact();
    setState(() {
      if (_selectedFoodIds.contains(food.id)) {
        _selectedFoodIds.remove(food.id);
      } else {
        _selectedFoodIds.add(food.id);
        _lastNote = '${food.name}: ${food.clinicalNote}';
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final metrics = ref.watch(pregnancyMetricsProvider);
    final cups = ref.watch(hydrationCupsProvider);
    final week = metrics.completedWeeks.clamp(4, 42);
    final remainingWeeks = metrics.remainingWeeks;
    final guide = PregnancyWeekGuides.forWeek(week);

    final hydrationProgress = (cups / 8.0).clamp(0.0, 1.0);
    final plateScore =
        ((_ironProgress +
                    _calciumProgress +
                    _proteinProgress +
                    hydrationProgress) /
                4.0 *
                100)
            .round();
    final xp = _totalXp(cups);

    final trimesterFocus = week <= 13
        ? '1st Trimester Focus · Folate & Gentle Hydration'
        : week <= 27
        ? '2nd Trimester Focus · Iron & Calcium for Growing Bones'
        : '3rd Trimester Focus · Protein & Omega-3 for Brain & Weight';

    return Scaffold(
      backgroundColor: DigiMamaColors.canvas,
      body: SafeArea(
        child: Column(
          children: [
            // Top Bar with XP Badge
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 16, 8),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    style: IconButton.styleFrom(
                      backgroundColor: Colors.white,
                      side: const BorderSide(
                        color: DigiMamaColors.borderSubtle,
                      ),
                    ),
                    icon: const Icon(
                      Icons.arrow_back_ios_new_rounded,
                      size: 18,
                      color: DigiMamaColors.textHeading,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Nutrition & Body Studio',
                          style: DigiMamaTypography.cardTitle(
                            color: DigiMamaColors.textHeading,
                          ).copyWith(fontSize: 17, fontWeight: FontWeight.w800),
                        ),
                        Text(
                          'Week $week · $remainingWeeks wks remaining',
                          style: DigiMamaTypography.caption(
                            color: DigiMamaColors.primaryTeal,
                          ).copyWith(fontWeight: FontWeight.w700),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: DigiMamaColors.charcoal,
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.bolt_rounded,
                          size: 15,
                          color: DigiMamaColors.mintTop,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '$xp XP',
                          style: DigiMamaTypography.caption(
                            color: Colors.white,
                          ).copyWith(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
                children: [
                  // 1. 2.5D Real-Life Hero Banner with Live Plate Score Ring
                  Container(
                    height: 178,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(26),
                      boxShadow: DigiMamaShadows.softCard,
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        Image.asset(
                          'assets/images/insight-nutrition.png',
                          fit: BoxFit.cover,
                        ),
                        const DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [
                                Color(0xCC0E3B43),
                                Color(0x99123047),
                                Color(0xCC087E8B),
                              ],
                            ),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.all(18),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 4,
                                      ),
                                      decoration: BoxDecoration(
                                        color: Colors.white.withValues(
                                          alpha: 0.2,
                                        ),
                                        borderRadius: BorderRadius.circular(99),
                                      ),
                                      child: Text(
                                        guide.foodsSummary.toUpperCase(),
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 10,
                                          fontWeight: FontWeight.w800,
                                          letterSpacing: 0.6,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      'Build Today\'s\nMaternal Plate',
                                      style: DigiMamaTypography.pageTitle(
                                        color: Colors.white,
                                      ).copyWith(
                                        fontSize: 20,
                                        fontWeight: FontWeight.w800,
                                        height: 1.15,
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      trimesterFocus,
                                      style: DigiMamaTypography.caption(
                                        color: Colors.white.withValues(
                                          alpha: 0.9,
                                        ),
                                      ).copyWith(fontSize: 11.5),
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 14),
                              // Live Daily Plate Score Ring
                              SizedBox(
                                width: 88,
                                height: 88,
                                child: Stack(
                                  alignment: Alignment.center,
                                  children: [
                                    SizedBox(
                                      width: 84,
                                      height: 84,
                                      child: CircularProgressIndicator(
                                        value: plateScore / 100.0,
                                        strokeWidth: 7,
                                        backgroundColor: Colors.white
                                            .withValues(alpha: 0.2),
                                        valueColor:
                                            const AlwaysStoppedAnimation<Color>(
                                              DigiMamaColors.mintTop,
                                            ),
                                      ),
                                    ),
                                    Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(
                                          '$plateScore%',
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 19,
                                            fontWeight: FontWeight.w900,
                                          ),
                                        ),
                                        Text(
                                          'Balance',
                                          style: TextStyle(
                                            color: Colors.white.withValues(
                                              alpha: 0.85,
                                            ),
                                            fontSize: 10,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 14),

                  // 2. Interactive 2.5D Plate Builder Grid
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(22),
                      boxShadow: DigiMamaShadows.softCard,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'TAP FOODS TO ADD TO TODAY\'S PLATE (+15 XP)',
                          style: DigiMamaTypography.overline(),
                        ),
                        const SizedBox(height: 12),
                        for (var r = 0; r < 3; r++) ...[
                          if (r > 0) const SizedBox(height: 10),
                          Row(
                            children: [
                              for (var c = 0; c < 2; c++) ...[
                                if (c > 0) const SizedBox(width: 10),
                                Expanded(
                                  child: _buildFoodTile(_foods[r * 2 + c]),
                                ),
                              ],
                            ],
                          ),
                        ],
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: DigiMamaColors.lightMint,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Text(
                            _lastNote,
                            style: DigiMamaTypography.caption(
                              color: DigiMamaColors.deepTeal,
                            ).copyWith(fontWeight: FontWeight.w600, height: 1.35),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 14),

                  // 3. Live Clinical Nutrient Meters + Hydration Tracker
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(22),
                      boxShadow: DigiMamaShadows.softCard,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'CLINICAL NUTRIENT METERS',
                          style: DigiMamaTypography.overline(),
                        ),
                        const SizedBox(height: 12),
                        _NutrientMeterRow(
                          label: 'Iron & Folate (Blood & Brain)',
                          value: _ironProgress,
                          color: DigiMamaColors.primaryTeal,
                        ),
                        const SizedBox(height: 10),
                        _NutrientMeterRow(
                          label: 'Calcium (Fetal Bones)',
                          value: _calciumProgress,
                          color: const Color(0xFF0EA5E9),
                        ),
                        const SizedBox(height: 10),
                        _NutrientMeterRow(
                          label: 'Protein (Healthy Birth Weight)',
                          value: _proteinProgress,
                          color: const Color(0xFF10B981),
                        ),
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Clean Water · $cups / 8 cups',
                                    style: DigiMamaTypography.bodyMedium(
                                      color: DigiMamaColors.textHeading,
                                    ).copyWith(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  Text(
                                    'Supports amniotic fluid & blood volume',
                                    style: DigiMamaTypography.caption(
                                      color: DigiMamaColors.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            IconButton.outlined(
                              onPressed: () => ref
                                  .read(hydrationCupsProvider.notifier)
                                  .removeCup(),
                              icon: const Icon(Icons.remove_rounded, size: 18),
                            ),
                            const SizedBox(width: 6),
                            IconButton.filled(
                              onPressed: () {
                                HapticFeedback.lightImpact();
                                ref
                                    .read(hydrationCupsProvider.notifier)
                                    .addCup();
                              },
                              style: IconButton.styleFrom(
                                backgroundColor: DigiMamaColors.primaryTeal,
                                foregroundColor: Colors.white,
                              ),
                              icon: const Icon(Icons.add_rounded, size: 18),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 14),

                  // 4. Interactive Doctor's Food Safety Challenge (+35 XP each)
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(22),
                      boxShadow: DigiMamaShadows.softCard,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'CLINICAL FOOD SAFETY QUEST (+35 XP)',
                          style: DigiMamaTypography.overline(),
                        ),
                        const SizedBox(height: 10),
                        for (var i = 0; i < _safetyQuests.length; i++) ...[
                          if (i > 0) const SizedBox(height: 12),
                          _buildSafetyCard(i, _safetyQuests[i]),
                        ],
                      ],
                    ),
                  ),

                  const SizedBox(height: 14),

                  // 5. Integrated "How You May Feel" & Danger Signs
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(22),
                      boxShadow: DigiMamaShadows.softCard,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'HOW YOU MAY FEEL · WEEK $week',
                          style: DigiMamaTypography.overline(),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          guide.bodyNote,
                          style: DigiMamaTypography.body(
                            color: DigiMamaColors.textBody,
                          ).copyWith(height: 1.45),
                        ),
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFFF1F0),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: const Color(0xFFFFCCC7),
                            ),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Icon(
                                Icons.warning_amber_rounded,
                                color: Color(0xFFD92D20),
                                size: 20,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'Go to a health facility right away for heavy bleeding, severe headache, blurred vision, high fever, fits, or reduced baby movement.',
                                  style: DigiMamaTypography.caption(
                                    color: const Color(0xFF991B1B),
                                  ).copyWith(height: 1.35),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 16),

                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: () {
                        Navigator.of(context).pop();
                        widget.onOpenAsha();
                      },
                      style: ElevatedButton.styleFrom(
                        minimumSize: const Size(0, 52),
                        backgroundColor: DigiMamaColors.charcoal,
                        foregroundColor: Colors.white,
                        shape: const StadiumBorder(),
                      ),
                      icon: const Icon(Icons.auto_awesome_rounded, size: 18),
                      label: const Text('Ask Asha for a meal plan'),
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

  Widget _buildFoodTile(_PlateFoodItem food) {
    final selected = _selectedFoodIds.contains(food.id);
    return InkWell(
      onTap: () => _toggleFood(food),
      borderRadius: BorderRadius.circular(16),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 170),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: selected ? DigiMamaColors.lightMint : DigiMamaColors.canvas,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selected
                ? DigiMamaColors.primaryTeal
                : DigiMamaColors.borderSubtle,
            width: selected ? 1.6 : 1,
          ),
        ),
        child: Row(
          children: [
            Icon(
              selected ? Icons.check_circle_rounded : food.icon,
              size: 22,
              color: selected
                  ? DigiMamaColors.primaryTeal
                  : DigiMamaColors.textSecondary,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    food.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: DigiMamaTypography.caption(
                      color: DigiMamaColors.textHeading,
                    ).copyWith(fontWeight: FontWeight.w700, fontSize: 12.5),
                  ),
                  Text(
                    food.nutrientTag,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: DigiMamaTypography.caption(
                      color: DigiMamaColors.textSecondary,
                    ).copyWith(fontSize: 10.5),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSafetyCard(int index, _SafetyQuestItem item) {
    final chosen = _answeredQuests[index];
    final answered = chosen != null;
    final correct = answered && chosen == item.isSafe;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: DigiMamaColors.canvas,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            item.statement,
            style: DigiMamaTypography.body(
              color: DigiMamaColors.textHeading,
            ).copyWith(fontWeight: FontWeight.w600, fontSize: 13.5),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () {
                    HapticFeedback.selectionClick();
                    setState(() => _answeredQuests[index] = true);
                  },
                  style: OutlinedButton.styleFrom(
                    backgroundColor: answered && chosen == true
                        ? (item.isSafe
                              ? DigiMamaColors.lightMint
                              : const Color(0xFFFFF1F0))
                        : Colors.white,
                    foregroundColor: DigiMamaColors.textHeading,
                    shape: const StadiumBorder(),
                  ),
                  child: const Text('Safe'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton(
                  onPressed: () {
                    HapticFeedback.selectionClick();
                    setState(() => _answeredQuests[index] = false);
                  },
                  style: OutlinedButton.styleFrom(
                    backgroundColor: answered && chosen == false
                        ? (!item.isSafe
                              ? DigiMamaColors.lightMint
                              : const Color(0xFFFFF1F0))
                        : Colors.white,
                    foregroundColor: DigiMamaColors.textHeading,
                    shape: const StadiumBorder(),
                  ),
                  child: const Text('Avoid'),
                ),
              ),
            ],
          ),
          if (answered) ...[
            const SizedBox(height: 8),
            Text(
              '${correct ? 'Spot on: ' : 'Clinical note: '}${item.explanation}',
              style: DigiMamaTypography.caption(
                color: correct
                    ? DigiMamaColors.deepTeal
                    : const Color(0xFFB91C1C),
              ).copyWith(fontWeight: FontWeight.w600, height: 1.35),
            ),
          ],
        ],
      ),
    );
  }
}

class _NutrientMeterRow extends StatelessWidget {
  const _NutrientMeterRow({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final double value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final pct = (value * 100).round();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              label,
              style: DigiMamaTypography.caption(
                color: DigiMamaColors.textHeading,
              ).copyWith(fontWeight: FontWeight.w600),
            ),
            Text(
              '$pct%',
              style: DigiMamaTypography.caption(
                color: color,
              ).copyWith(fontWeight: FontWeight.w800),
            ),
          ],
        ),
        const SizedBox(height: 5),
        ClipRRect(
          borderRadius: BorderRadius.circular(99),
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: value),
            duration: const Duration(milliseconds: 300),
            builder: (context, v, _) => LinearProgressIndicator(
              value: v,
              minHeight: 7,
              backgroundColor: DigiMamaColors.canvas,
              valueColor: AlwaysStoppedAnimation<Color>(color),
            ),
          ),
        ),
      ],
    );
  }
}
