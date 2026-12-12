import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../core/design_system/digimama_widgets.dart';
import '../../core/theme/digimama_colors.dart';
import '../../core/theme/digimama_theme.dart';
import '../../core/theme/digimama_typography.dart';
import '../../shared/data/digimama_content.dart';
import '../../shared/providers/app_providers.dart';
import '../asha/asha_context_banner.dart';
import '../../core/localization/tr.dart';

class NutritionScreen extends ConsumerWidget {
  const NutritionScreen({
    super.key,
    required this.onBack,
    required this.onOpenAsha,
  });

  final VoidCallback onBack;
  final VoidCallback onOpenAsha;

  void _openLogMealSheet(BuildContext context, WidgetRef ref) {
    var mealType = tr('Lunch');
    final foodCtrl = TextEditingController();
    var ironTaken = true;

    showDigiMamaSheet(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(tr('LOG MEAL'), style: DigiMamaTypography.overline()),
            const SizedBox(height: 4),
            Text(tr('What nourished you today?'), style: DigiMamaTypography.cardTitle()),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              children: [tr('Breakfast'), tr('Lunch'), tr('Dinner'), tr('Snack')].map((m) {
                final active = mealType == m;
                return ChoiceChip(
                  label: Text(m),
                  selected: active,
                  onSelected: (_) => setModalState(() => mealType = m),
                  selectedColor: DigiMamaColors.charcoal,
                  backgroundColor: DigiMamaColors.canvas,
                  labelStyle: DigiMamaTypography.caption(
                    color: active ? Colors.white : DigiMamaColors.textPrimary,
                  ),
                  showCheckmark: false,
                );
              }).toList(),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: foodCtrl,
              decoration: InputDecoration(
                labelText: tr('Foods eaten (e.g., Dodo, beans, matooke & orange)'),
              ),
            ),
            const SizedBox(height: 8),
            CheckboxListTile(
              value: ironTaken,
              onChanged: (v) => setModalState(() => ironTaken = v ?? false),
              contentPadding: EdgeInsets.zero,
              activeColor: DigiMamaColors.primaryTeal,
              title: Text(
                tr('Took prenatal iron-folate tablet'),
                style: DigiMamaTypography.body(),
              ),
            ),
            const SizedBox(height: 12),
            ElevatedButton(
              onPressed: () async {
                if (foodCtrl.text.trim().isEmpty) return;
                await ref.read(nutritionLogsProvider.notifier).addMeal(
                      mealType: mealType,
                      foodSummary: foodCtrl.text.trim(),
                      ironFolateTaken: ironTaken,
                    );
                if (ctx.mounted) Navigator.of(ctx).pop();
              },
              child: Text(tr('Save Meal Offline')),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cups = ref.watch(hydrationCupsProvider);
    final meals = ref.watch(nutritionLogsProvider);

    return Scaffold(
      backgroundColor: DigiMamaColors.canvas,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  DigiMamaCircleIconButton(
                    icon: const Icon(Icons.chevron_left_rounded, size: 22),
                    onTap: onBack,
                    semanticLabel: tr('Back'),
                    size: 48,
                  ),
                  Text(tr('Nutrition & Hydration'), style: DigiMamaTypography.subtitle()),
                  DigiMamaCircleIconButton(
                    icon: const Icon(Icons.add_rounded, size: 22),
                    backgroundColor: DigiMamaColors.charcoal,
                    foregroundColor: Colors.white,
                    onTap: () => _openLogMealSheet(context, ref),
                    semanticLabel: tr('Log meal'),
                    size: 48,
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 6, 20, 24),
                children: [
                  // Hydration Tracker Card
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: DigiMamaColors.skyCard,
                      borderRadius:
                          BorderRadius.circular(DigiMamaRadii.bentoCard),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                tr('CLEAN WATER TODAY'),
                                style: DigiMamaTypography.overline(
                                  color: DigiMamaColors.deepTeal,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '$cups / 8 cups',
                                style: DigiMamaTypography.statNumber(),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                tr('Drink boiled or treated water regularly.'),
                                style: DigiMamaTypography.caption(
                                  color: DigiMamaColors.deepTeal,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Row(
                          children: [
                            DigiMamaCircleIconButton(
                              icon: const Icon(Icons.remove_rounded, size: 20),
                              onTap: () => ref
                                  .read(hydrationCupsProvider.notifier)
                                  .removeCup(),
                              semanticLabel: tr('Decrease water cups'),
                              size: 46,
                            ),
                            const SizedBox(width: 8),
                            DigiMamaCircleIconButton(
                              icon: const Icon(Icons.add_rounded, size: 20),
                              backgroundColor: DigiMamaColors.charcoal,
                              foregroundColor: Colors.white,
                              onTap: () => ref
                                  .read(hydrationCupsProvider.notifier)
                                  .addCup(),
                              semanticLabel: tr('Add water cup'),
                              size: 46,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 14),
                  AshaContextBanner(
                    screenContext: 'nutrition',
                    onOpenAsha: onOpenAsha,
                  ),
                  const SizedBox(height: 16),

                  Text(
                    tr('Local Ugandan Nourishing Ideas'),
                    style: DigiMamaTypography.cardTitle(),
                  ),
                  const SizedBox(height: 10),
                  ...DigiMamaContent.localNutritionIdeas.map(
                    (idea) => Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius:
                            BorderRadius.circular(DigiMamaRadii.milestoneCard),
                        boxShadow: DigiMamaShadows.softCard,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            idea['title']!,
                            style: DigiMamaTypography.bodyMedium()
                                .copyWith(fontWeight: FontWeight.w600),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            idea['benefit']!,
                            style: DigiMamaTypography.caption(
                              color: DigiMamaColors.primaryTeal,
                            ).copyWith(fontWeight: FontWeight.w600),
                          ),
                          const SizedBox(height: 4),
                          Text(idea['tip']!, style: DigiMamaTypography.caption()),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 14),
                  Text(tr('Your Logged Meals'), style: DigiMamaTypography.cardTitle()),
                  const SizedBox(height: 10),
                  if (meals.isEmpty)
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius:
                            BorderRadius.circular(DigiMamaRadii.milestoneCard),
                      ),
                      child: Text(
                        tr('No meals logged yet today. Tap + above to record a meal.'),
                        style: DigiMamaTypography.caption(),
                      ),
                    )
                  else
                    ...meals.map(
                      (m) => Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius:
                              BorderRadius.circular(DigiMamaRadii.milestoneCard),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '${m.mealType} · ${DateFormat('HH:mm').format(m.loggedAt)}',
                                    style: DigiMamaTypography.overline(),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    m.foodSummary,
                                    style: DigiMamaTypography.bodyMedium(),
                                  ),
                                ],
                              ),
                            ),
                            if (m.ironFolateTaken)
                              Chip(
                                label: Text(tr('Iron+Folate')),
                                backgroundColor: DigiMamaColors.lightMint,
                                side: BorderSide.none,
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
