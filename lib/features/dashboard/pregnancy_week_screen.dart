import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/design_system/digimama_widgets.dart';
import '../../core/theme/digimama_colors.dart';
import '../../core/theme/digimama_theme.dart';
import '../../core/theme/digimama_typography.dart';
import '../../shared/data/pregnancy_week_guide.dart';
import '../../shared/models/maternal_models.dart';
import '../../shared/providers/app_providers.dart';
import '../asha/asha_controller.dart';
import '../../core/localization/tr.dart';

/// Opens the "How far along are you?" page.
///
/// [onOpenJourney] is called after saving, when the mother taps
/// "See what to do & eat this week".
Future<void> openPregnancyWeekScreen(
  BuildContext context, {
  required VoidCallback onOpenJourney,
}) {
  return Navigator.of(context).push(
    MaterialPageRoute<void>(
      settings: const RouteSettings(name: '/pregnancy-week'),
      builder: (_) => PregnancyWeekScreen(onOpenJourney: onOpenJourney),
    ),
  );
}

/// One simple question: how far along (weeks or months pregnant), or, once
/// the baby is born, how old the baby is (up to 1 year). Asha turns the
/// answer into a due date or birthday that then moves forward on its own.
class PregnancyWeekScreen extends ConsumerStatefulWidget {
  const PregnancyWeekScreen({super.key, required this.onOpenJourney});

  final VoidCallback onOpenJourney;

  @override
  ConsumerState<PregnancyWeekScreen> createState() =>
      _PregnancyWeekScreenState();
}

class _PregnancyWeekScreenState extends ConsumerState<PregnancyWeekScreen> {
  bool _babyBorn = false;
  bool _useMonths = false;
  // Pregnancy: weeks 1-42 / months 1-9. Baby's age: weeks 0-52 / months 0-12.
  int _weeks = 12;
  int _months = 3;
  int _babyWeeks = 6;
  int _babyMonths = 2;
  bool _saved = false;

  @override
  void initState() {
    super.initState();
    final journey = ref.read(journeyStatusProvider);
    if (journey.isPregnant) {
      _weeks = journey.week;
      _months = ((_weeks - 2) / 4.345).round().clamp(0, 8) + 1;
    } else if (journey.isPostpartum) {
      _babyBorn = true;
      _babyWeeks = journey.week;
      _babyMonths = (_babyWeeks / 4.345).round().clamp(0, 12);
    } else if (const [
      MaternalStage.postpartum,
      MaternalStage.caringForBaby,
    ].contains(ref.read(userProfileProvider).stage)) {
      _babyBorn = true;
    }
  }

  int get _value => _babyBorn
      ? (_useMonths ? _babyMonths : _babyWeeks)
      : (_useMonths ? _months : _weeks);
  int get _min => _babyBorn ? 0 : 1;
  int get _max => _babyBorn ? (_useMonths ? 12 : 52) : (_useMonths ? 9 : 42);

  void _setValue(int v) {
    final value = v.clamp(_min, _max);
    setState(() {
      if (_babyBorn) {
        _useMonths ? _babyMonths = value : _babyWeeks = value;
      } else {
        _useMonths ? _months = value : _weeks = value;
      }
    });
  }

  /// Due date (pregnant) or the baby's approximate birthday (born).
  DateTime get _resultDate {
    if (_babyBorn) {
      return _useMonths
          ? BabyAge.birthDateForMonths(_babyMonths)
          : BabyAge.birthDateForWeeks(_babyWeeks);
    }
    return _useMonths
        ? DueDateEstimator.fromMonthsPregnant(_months)
        : DueDateEstimator.fromWeeksPregnant(_weeks);
  }

  Future<void> _save() async {
    final date = _resultDate;
    final profile = ref.read(userProfileProvider);
    // Choosing the week turns on Asha's week-by-week reminders.
    final updated = _babyBorn
        ? profile.copyWith(
            // Keep "caring for baby" if she chose it; otherwise postpartum.
            stage: profile.stage == MaternalStage.caringForBaby
                ? MaternalStage.caringForBaby
                : MaternalStage.postpartum,
            babyBirthDate: date,
            clearDueDate: true,
            voiceRemindersEnabled: true,
          )
        : profile.copyWith(
            stage: MaternalStage.pregnant,
            estimatedDueDate: date,
            voiceRemindersEnabled: true,
          );
    await ref.read(userProfileProvider.notifier).updateProfile(updated);
    await ref.read(reminderServiceProvider).requestPermission();
    final fmt = DateFormat('d MMM yyyy').format(date);
    await ref
        .read(ashaMemoriesProvider.notifier)
        .addMemory(
          category: 'stage',
          content: _babyBorn
              ? tr('Baby born around {fmt}', {'fmt': fmt})
              : tr('{dateWeeks} weeks pregnant, due around {fmt}', {'dateWeeks': DueDateEstimator.weeksPregnant(date).weeks, 'fmt': fmt}),
        );
    if (mounted) setState(() => _saved = true);
  }

  @override
  Widget build(BuildContext context) {
    final strings = ref.watch(appStringsProvider);
    final valueLabel = _useMonths
        ? strings.monthsCount(_value)
        : strings.weeksCount(_value);

    return Scaffold(
      backgroundColor: DigiMamaColors.canvas,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
              child: Row(
                children: [
                  DigiMamaCircleIconButton(
                    icon: const Icon(Icons.chevron_left_rounded, size: 22),
                    onTap: () => Navigator.of(context).maybePop(),
                    semanticLabel: tr('Back'),
                    size: 48,
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
                children: [
                  Center(
                    child: Image.asset(
                      _saved
                          ? AshaMood.celebrating.assetPath
                          : AshaMood.askingQuestion.assetPath,
                      width: 120,
                      height: 120,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _saved
                        ? (_babyBorn
                              ? strings.savedBabyTitle
                              : strings.savedWeekTitle)
                        : (_babyBorn
                              ? strings.howOldIsBaby
                              : strings.howFarAlongTitle),
                    textAlign: TextAlign.center,
                    style: DigiMamaTypography.heroTitle().copyWith(
                      fontSize: _saved ? 20 : 26,
                    ),
                  ),
                  const SizedBox(height: 20),

                  if (!_saved) ...[
                    // Pregnant | Baby is born
                    _Segmented(
                      options: [strings.imPregnant, strings.babyIsBorn],
                      selected: _babyBorn ? 1 : 0,
                      onSelect: (i) => setState(() => _babyBorn = i == 1),
                    ),
                    const SizedBox(height: 10),
                    // Weeks | Months
                    _Segmented(
                      options: [
                        strings.optionWeeksPregnant,
                        strings.optionMonthsPregnant,
                      ],
                      selected: _useMonths ? 1 : 0,
                      onSelect: (i) => setState(() => _useMonths = i == 1),
                      compact: true,
                    ),
                    const SizedBox(height: 24),

                    // Big number with - / +
                    Row(
                      children: [
                        _RoundButton(
                          icon: Icons.remove_rounded,
                          label: tr('Less'),
                          onTap: _value > _min
                              ? () => _setValue(_value - 1)
                              : null,
                        ),
                        Expanded(
                          child: Column(
                            children: [
                              Text(
                                valueLabel,
                                textAlign: TextAlign.center,
                                style: DigiMamaTypography.heroTitle(
                                  color: DigiMamaColors.deepTeal,
                                ).copyWith(fontSize: 34),
                              ),
                              Text(
                                _babyBorn
                                    ? strings.oldLabel
                                    : strings.pregnantLabel,
                                style: DigiMamaTypography.caption(),
                              ),
                            ],
                          ),
                        ),
                        _RoundButton(
                          icon: Icons.add_rounded,
                          label: tr('More'),
                          onTap: _value < _max
                              ? () => _setValue(_value + 1)
                              : null,
                        ),
                      ],
                    ),
                    Slider(
                      value: _value.toDouble(),
                      min: _min.toDouble(),
                      max: _max.toDouble(),
                      divisions: _max - _min,
                      activeColor: DigiMamaColors.primaryTeal,
                      inactiveColor: DigiMamaColors.lightMint,
                      onChanged: (v) => _setValue(v.round()),
                    ),
                    const SizedBox(height: 12),
                  ],

                  // Estimated due date, or baby's birthday
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 16,
                    ),
                    decoration: BoxDecoration(
                      color: DigiMamaColors.lightMint,
                      borderRadius: BorderRadius.circular(
                        DigiMamaRadii.milestoneCard,
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          _babyBorn ? Icons.cake_rounded : Icons.event_rounded,
                          color: DigiMamaColors.primaryTeal,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _babyBorn
                                    ? strings.babyBirthdayLabel
                                    : strings.dueDateLabel,
                                style: DigiMamaTypography.caption(
                                  color: DigiMamaColors.deepTeal,
                                ),
                              ),
                              Text(
                                DateFormat('d MMMM yyyy').format(_resultDate),
                                style: DigiMamaTypography.cardTitle(
                                  color: DigiMamaColors.deepTeal,
                                ).copyWith(fontSize: 20),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _babyBorn ? strings.firstYearNote : strings.estimateNote,
                    textAlign: TextAlign.center,
                    style: DigiMamaTypography.caption(),
                  ),
                ],
              ),
            ),

            // Bottom actions
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 4, 24, 20),
              child: _saved
                  ? Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        SizedBox(
                          width: double.infinity,
                          height: 56,
                          child: ElevatedButton.icon(
                            onPressed: () {
                              Navigator.of(context).pop();
                              widget.onOpenJourney();
                            },
                            icon: const Icon(Icons.map_rounded, size: 20),
                            label: Text(strings.seeWhatToDo),
                          ),
                        ),
                        TextButton(
                          onPressed: () => Navigator.of(context).pop(),
                          child: Text(strings.backToHome),
                        ),
                      ],
                    )
                  : SizedBox(
                      width: double.infinity,
                      height: 56,
                      child: ElevatedButton(
                        onPressed: _save,
                        child: Text(strings.saveLabel),
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Two-option pill switch.
class _Segmented extends StatelessWidget {
  const _Segmented({
    required this.options,
    required this.selected,
    required this.onSelect,
    this.compact = false,
  });

  final List<String> options;
  final int selected;
  final ValueChanged<int> onSelect;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      margin: EdgeInsets.symmetric(horizontal: compact ? 48 : 0),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(DigiMamaRadii.pill),
      ),
      child: Row(
        children: [
          for (var i = 0; i < options.length; i++)
            Expanded(
              child: _UnitPill(
                label: options[i],
                selected: selected == i,
                onTap: () => onSelect(i),
                height: compact ? 38 : 46,
              ),
            ),
        ],
      ),
    );
  }
}

class _UnitPill extends StatelessWidget {
  const _UnitPill({
    required this.label,
    required this.selected,
    required this.onTap,
    this.height = 46,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final double height;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(DigiMamaRadii.pill),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          height: height,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected ? DigiMamaColors.primaryTeal : Colors.transparent,
            borderRadius: BorderRadius.circular(DigiMamaRadii.pill),
          ),
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: DigiMamaTypography.bodyMedium(
              color: selected ? Colors.white : DigiMamaColors.textHeading,
            ).copyWith(fontWeight: FontWeight.w600),
          ),
        ),
      ),
    );
  }
}

class _RoundButton extends StatelessWidget {
  const _RoundButton({required this.icon, required this.label, this.onTap});

  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: InkResponse(
        onTap: onTap,
        radius: 30,
        child: Container(
          width: 56,
          height: 56,
          decoration: BoxDecoration(
            color: enabled ? Colors.white : DigiMamaColors.canvas,
            shape: BoxShape.circle,
            boxShadow: enabled ? DigiMamaShadows.softCard : null,
          ),
          child: Icon(
            icon,
            color: enabled
                ? DigiMamaColors.primaryTeal
                : DigiMamaColors.textPlaceholder,
          ),
        ),
      ),
    );
  }
}
