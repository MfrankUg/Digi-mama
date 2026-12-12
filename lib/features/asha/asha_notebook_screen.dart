import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/design_system/digimama_widgets.dart';
import '../../core/theme/digimama_colors.dart';
import '../../core/theme/digimama_theme.dart';
import '../../core/theme/digimama_typography.dart';
import '../../shared/models/maternal_models.dart';
import '../../shared/providers/app_providers.dart';
import 'asha_controller.dart';
import 'asha_mascot.dart';
import '../../core/localization/tr.dart';

/// Tolan-rebuilt "Asha's Notebook" — What Asha remembers about the mother.
/// Fully transparent, offline-persisted, and editable so Asha never feels forgetful.
class AshaNotebookScreen extends ConsumerStatefulWidget {
  const AshaNotebookScreen({
    super.key,
    required this.onBack,
  });

  final VoidCallback onBack;

  @override
  ConsumerState<AshaNotebookScreen> createState() => _AshaNotebookScreenState();
}

class _AshaNotebookScreenState extends ConsumerState<AshaNotebookScreen> {
  late final AshaController _ashaController;

  static List<(String, String, Color, IconData)> get _categories =>
      <(String, String, Color, IconData)>[
    ('stage', tr('Stage'), DigiMamaColors.mintPill, Icons.pregnant_woman_rounded),
    ('visit', tr('Visit'), DigiMamaColors.skyCard, Icons.event_note_rounded),
    ('preference', tr('Preference'), DigiMamaColors.butterCard, Icons.favorite_outline_rounded),
    ('care', tr('Care'), DigiMamaColors.coralCard, Icons.spa_outlined),
    ('note', tr('Note'), DigiMamaColors.lightMint, Icons.sticky_note_2_outlined),
  ];

  @override
  void initState() {
    super.initState();
    _ashaController = AshaController(defaultMood: AshaMood.welcome)..waveHello();
  }

  @override
  void dispose() {
    _ashaController.dispose();
    super.dispose();
  }

  (String, Color, IconData) _metaForCategory(String category) {
    final match = _categories.where((c) => c.$1 == category).firstOrNull;
    if (match != null) return (match.$2, match.$3, match.$4);
    return (tr('Note'), DigiMamaColors.lightMint, Icons.sticky_note_2_outlined);
  }

  void _openEditorSheet({AshaMemoryItem? existing}) {
    final controller = TextEditingController(text: existing?.content ?? '');
    String selectedCategory = existing?.category ?? 'note';

    showDigiMamaSheet(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  existing == null ? tr('Add to Asha\'s Notebook') : tr('Edit memory'),
                  style: DigiMamaTypography.cardTitle(),
                ),
                TextButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  child: Text(tr('Close')),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _categories.map((cat) {
                final isSelected = selectedCategory == cat.$1;
                return ChoiceChip(
                  label: Text(cat.$2),
                  selected: isSelected,
                  onSelected: (_) => setSheetState(() => selectedCategory = cat.$1),
                  selectedColor: DigiMamaColors.charcoal,
                  backgroundColor: DigiMamaColors.canvas,
                  labelStyle: DigiMamaTypography.caption(
                    color: isSelected ? Colors.white : DigiMamaColors.textPrimary,
                  ).copyWith(fontWeight: FontWeight.w600),
                  shape: const StadiumBorder(),
                  side: BorderSide.none,
                  showCheckmark: false,
                );
              }).toList(),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: controller,
              maxLines: 3,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                hintText: tr('e.g. Prefers resting on left side after lunch'),
              ),
            ),
            const SizedBox(height: 14),
            ElevatedButton(
              onPressed: () async {
                final text = controller.text.trim();
                if (text.isEmpty) return;
                final notifier = ref.read(ashaMemoriesProvider.notifier);
                if (existing == null) {
                  await notifier.addMemory(
                    category: selectedCategory,
                    content: text,
                  );
                } else {
                  await notifier.updateMemory(
                    existing,
                    category: selectedCategory,
                    content: text,
                  );
                }
                _ashaController.happyJump();
                if (ctx.mounted) Navigator.of(ctx).pop();
              },
              child: Text(existing == null ? tr('Save to Notebook') : tr('Save changes')),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final memories = ref.watch(ashaMemoriesProvider);
    final profile = ref.watch(userProfileProvider);

    return Scaffold(
      backgroundColor: DigiMamaColors.canvas,
      body: SafeArea(
        child: Column(
          children: [
            // Header bar
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
              child: Row(
                children: [
                  DigiMamaCircleIconButton(
                    icon: const Icon(Icons.chevron_left_rounded, size: 22),
                    onTap: widget.onBack,
                    semanticLabel: tr('Back'),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          tr('Asha\'s Notebook'),
                          style: DigiMamaTypography.cardTitle(),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        Text(
                          tr('What I remember about {preferredName}', {'preferredName': profile.preferredName}),
                          style: DigiMamaTypography.caption(
                            color: DigiMamaColors.primaryTeal,
                          ).copyWith(fontWeight: FontWeight.w600),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  DigiMamaCircleIconButton(
                    icon: const Icon(Icons.add_rounded, size: 22),
                    onTap: () => _openEditorSheet(),
                    semanticLabel: tr('Add memory'),
                  ),
                ],
              ),
            ),

            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                children: [
                  // Asha warm transparency header card
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [Color(0xFFE4F7F0), Color(0xFFFFFFFF)],
                      ),
                      borderRadius: BorderRadius.circular(DigiMamaRadii.bentoCard),
                      boxShadow: DigiMamaShadows.softCard,
                    ),
                    child: Row(
                      children: [
                        AshaMascot(controller: _ashaController, size: 88),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                tr('Saved privately on your phone'),
                                style: DigiMamaTypography.bodyMedium()
                                    .copyWith(fontWeight: FontWeight.w600),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                tr('Tap any note to edit or remove it anytime.'),
                                style: DigiMamaTypography.caption(
                                  color: DigiMamaColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 16),

                  if (memories.isEmpty)
                    Container(
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(DigiMamaRadii.bentoCard),
                        boxShadow: DigiMamaShadows.softCard,
                      ),
                      child: Column(
                        children: [
                          const Icon(
                            Icons.book_outlined,
                            size: 36,
                            color: DigiMamaColors.primaryTeal,
                          ),
                          const SizedBox(height: 10),
                          Text(
                            tr('Your notebook is empty'),
                            style: DigiMamaTypography.bodyMedium()
                                .copyWith(fontWeight: FontWeight.w600),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            tr('Add anything you want Asha to remember for your visits and check-ins.'),
                            textAlign: TextAlign.center,
                            style: DigiMamaTypography.caption(),
                          ),
                        ],
                      ),
                    )
                  else
                    ...memories.map((item) {
                      final meta = _metaForCategory(item.category);
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: InkWell(
                          onTap: () => _openEditorSheet(existing: item),
                          borderRadius:
                              BorderRadius.circular(DigiMamaRadii.milestoneCard),
                          child: Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(
                                DigiMamaRadii.milestoneCard,
                              ),
                              boxShadow: DigiMamaShadows.softCard,
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  width: 38,
                                  height: 38,
                                  decoration: BoxDecoration(
                                    color: meta.$2,
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(
                                    meta.$3,
                                    size: 18,
                                    color: DigiMamaColors.charcoal,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 10,
                                          vertical: 3,
                                        ),
                                        decoration: BoxDecoration(
                                          color: meta.$2.withValues(alpha: 0.55),
                                          borderRadius: BorderRadius.circular(
                                            DigiMamaRadii.pill,
                                          ),
                                        ),
                                        child: Text(
                                          meta.$1.toUpperCase(),
                                          style: DigiMamaTypography.overline(
                                            color: DigiMamaColors.charcoal,
                                          ).copyWith(fontSize: 10),
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      Text(
                                        item.content,
                                        style: DigiMamaTypography.body(),
                                      ),
                                    ],
                                  ),
                                ),
                                IconButton(
                                  onPressed: () {
                                    ref
                                        .read(ashaMemoriesProvider.notifier)
                                        .deleteMemory(item.id);
                                  },
                                  icon: const Icon(
                                    Icons.delete_outline_rounded,
                                    size: 20,
                                    color: DigiMamaColors.textSecondary,
                                  ),
                                  tooltip: tr('Remove memory'),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    }),

                  const SizedBox(height: 8),
                  ElevatedButton.icon(
                    onPressed: () => _openEditorSheet(),
                    icon: const Icon(Icons.add_rounded, size: 18),
                    label: Text(tr('Add something for Asha to remember')),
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
