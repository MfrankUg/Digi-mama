import 'package:flutter/material.dart';
import '../../core/design_system/digimama_widgets.dart';
import '../../core/theme/digimama_colors.dart';
import '../../core/theme/digimama_theme.dart';
import '../../core/theme/digimama_typography.dart';
import '../asha/asha_controller.dart';
import '../asha/asha_mascot.dart';
import '../../core/localization/tr.dart';

class _SavingsEntry {
  const _SavingsEntry({
    required this.label,
    required this.amountUgx,
    required this.isSaving,
  });
  final String label;
  final int amountUgx;
  final bool isSaving;
}

/// Women's Empowerment & Practical Support (MamaGrow) — offline-first household
/// delivery savings tracker, financial literacy tips, and partner programme boundary.
class EmpowermentScreen extends StatefulWidget {
  const EmpowermentScreen({
    super.key,
    required this.onBack,
  });

  final VoidCallback onBack;

  @override
  State<EmpowermentScreen> createState() => _EmpowermentScreenState();
}

class _EmpowermentScreenState extends State<EmpowermentScreen> {
  late final AshaController _ashaController;
  final int _goalUgx = 250000;
  final List<_SavingsEntry> _entries = [
    _SavingsEntry(label: tr('Delivery transport fund'), amountUgx: 85000, isSaving: true),
    _SavingsEntry(label: tr('Baby clothes & wrap'), amountUgx: 40000, isSaving: true),
  ];

  @override
  void initState() {
    super.initState();
    _ashaController = AshaController(defaultMood: AshaMood.encouraging);
  }

  @override
  void dispose() {
    _ashaController.dispose();
    super.dispose();
  }

  int get _savedTotal => _entries.fold<int>(
        0,
        (sum, e) => sum + (e.isSaving ? e.amountUgx : -e.amountUgx),
      );

  void _openAddEntrySheet() {
    final labelCtrl = TextEditingController();
    final amountCtrl = TextEditingController();
    var isSaving = true;

    showDigiMamaSheet(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(tr('MamaGrow Log'), style: DigiMamaTypography.cardTitle()),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: ChoiceChip(
                    label: Text(tr('Savings')),
                    selected: isSaving,
                    onSelected: (_) => setModalState(() => isSaving = true),
                    selectedColor: DigiMamaColors.lightMint,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ChoiceChip(
                    label: Text(tr('Expense')),
                    selected: !isSaving,
                    onSelected: (_) => setModalState(() => isSaving = false),
                    selectedColor: DigiMamaColors.coralCard,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              controller: labelCtrl,
              decoration: InputDecoration(hintText: tr('Note (e.g. Clinic boda)')),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: amountCtrl,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(hintText: tr('Amount (UGX)')),
            ),
            const SizedBox(height: 14),
            ElevatedButton(
              onPressed: () {
                final amt = int.tryParse(amountCtrl.text.trim());
                if (amt == null || amt <= 0) return;
                setState(() {
                  _entries.insert(
                    0,
                    _SavingsEntry(
                      label: labelCtrl.text.trim().isEmpty
                          ? (isSaving ? tr('Baby savings') : tr('Household expense'))
                          : labelCtrl.text.trim(),
                      amountUgx: amt,
                      isSaving: isSaving,
                    ),
                  );
                });
                if (isSaving) _ashaController.celebrate();
                Navigator.of(ctx).pop();
              },
              child: Text(tr('Save Offline')),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final progress = (_savedTotal / _goalUgx).clamp(0.0, 1.0);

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
                    onTap: widget.onBack,
                    semanticLabel: tr('Back'),
                    size: 48,
                  ),
                  Text(tr('MamaGrow'), style: DigiMamaTypography.subtitle()),
                  DigiMamaCircleIconButton(
                    icon: const Icon(Icons.add_rounded, size: 22),
                    backgroundColor: DigiMamaColors.charcoal,
                    foregroundColor: Colors.white,
                    onTap: _openAddEntrySheet,
                    semanticLabel: tr('Add savings or expense'),
                    size: 48,
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 6, 20, 24),
                children: [
                  // Baby & Delivery Fund Progress Card with Asha
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: DigiMamaColors.butterCard,
                      borderRadius:
                          BorderRadius.circular(DigiMamaRadii.insightCard),
                      boxShadow: DigiMamaShadows.butterCard,
                    ),
                    child: Row(
                      children: [
                        AshaMascot(
                          controller: _ashaController,
                          size: 120,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                tr('BIRTH FUND'),
                                style: DigiMamaTypography.overline(
                                  color: DigiMamaColors.butterHeadingAccent,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'UGX $_savedTotal',
                                style: DigiMamaTypography.cardTitle()
                                    .copyWith(fontSize: 20),
                              ),
                              const SizedBox(height: 8),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(99),
                                child: LinearProgressIndicator(
                                  value: progress,
                                  minHeight: 10,
                                  backgroundColor:
                                      Colors.white.withValues(alpha: 0.65),
                                  valueColor:
                                      const AlwaysStoppedAnimation<Color>(
                                    DigiMamaColors.primaryTeal,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                tr('{progressRound}% of UGX {goalUgx} goal', {'progressRound': (progress * 100).round(), 'goalUgx': _goalUgx}),
                                style: DigiMamaTypography.caption(
                                  color: DigiMamaColors.butterSubtext,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 16),

                  // Quick Livelihood & Literacy Cards
                  Row(
                    children: [
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: DigiMamaColors.lightMint,
                            borderRadius: BorderRadius.circular(
                              DigiMamaRadii.milestoneCard,
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Icon(
                                Icons.groups_rounded,
                                color: DigiMamaColors.primaryTeal,
                              ),
                              const SizedBox(height: 8),
                              Text(
                                tr('Savings Groups'),
                                style: DigiMamaTypography.bodyMedium()
                                    .copyWith(fontWeight: FontWeight.w600),
                              ),
                              Text(
                                tr('Local SACCO & VSLA guide'),
                                style: DigiMamaTypography.caption(),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: DigiMamaColors.coralCard,
                            borderRadius: BorderRadius.circular(
                              DigiMamaRadii.milestoneCard,
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Icon(
                                Icons.storefront_rounded,
                                color: DigiMamaColors.charcoal,
                              ),
                              const SizedBox(height: 8),
                              Text(
                                tr('MamaGrow Market'),
                                style: DigiMamaTypography.bodyMedium()
                                    .copyWith(fontWeight: FontWeight.w600),
                              ),
                              Text(
                                tr('Partner programmes'),
                                style: DigiMamaTypography.caption(
                                  color: DigiMamaColors.charcoal,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 16),
                  Text(tr('Recent Entries'), style: DigiMamaTypography.cardTitle()),
                  const SizedBox(height: 10),
                  ..._entries.map(
                    (e) => Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius:
                            BorderRadius.circular(DigiMamaRadii.pill),
                        boxShadow: DigiMamaShadows.softCard,
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              e.label,
                              style: DigiMamaTypography.bodyMedium(),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          Text(
                            '${e.isSaving ? '+' : '-'}UGX ${e.amountUgx}',
                            style: DigiMamaTypography.bodyMedium(
                              color: e.isSaving
                                  ? DigiMamaColors.primaryTeal
                                  : DigiMamaColors.urgentTitle,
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
