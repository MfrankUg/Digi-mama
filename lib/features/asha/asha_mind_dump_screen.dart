import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/design_system/digimama_widgets.dart';
import '../../core/theme/digimama_colors.dart';
import '../../core/theme/digimama_theme.dart';
import '../../core/theme/digimama_typography.dart';
import '../../shared/providers/app_providers.dart';
import 'asha_controller.dart';
import 'asha_engine.dart';
import 'asha_mascot.dart';
import '../../core/localization/tr.dart';

enum _MindDumpPhase { input, nextStep, doingNow, celebrated }

/// Tolan-rebuilt "Tell Asha Everything" -> "One Gentle Next Step" -> "Doing Now"
/// companion flow. Works 100% offline with safety-first urgent care routing.
class AshaMindDumpScreen extends ConsumerStatefulWidget {
  const AshaMindDumpScreen({
    super.key,
    required this.onBack,
    required this.onOpenCare,
  });

  final VoidCallback onBack;
  final VoidCallback onOpenCare;

  @override
  ConsumerState<AshaMindDumpScreen> createState() => _AshaMindDumpScreenState();
}

class _AshaMindDumpScreenState extends ConsumerState<AshaMindDumpScreen> {
  late final AshaController _ashaController;
  final TextEditingController _inputController = TextEditingController();

  _MindDumpPhase _phase = _MindDumpPhase.input;
  MindDumpResult? _result;
  bool _savedToNotebook = false;

  // Sitting-with-you Focus timer state
  Timer? _timer;
  int _totalSeconds = 180;
  int _remainingSeconds = 180;
  bool _halfwayCheckedIn = false;

  static List<(String, IconData)> get _starters => <(String, IconData)>[
    (tr('Feeling tired today'), Icons.bedtime_outlined),
    (tr('Clinic visit prep'), Icons.event_note_rounded),
    (tr('What to eat today'), Icons.restaurant_outlined),
    (tr('A lot on my mind'), Icons.spa_outlined),
  ];

  @override
  void initState() {
    super.initState();
    _ashaController = AshaController(defaultMood: AshaMood.listening)
      ..isListening = true;
  }

  @override
  void dispose() {
    _timer?.cancel();
    _inputController.dispose();
    _ashaController.dispose();
    super.dispose();
  }

  void _handToAsha([String? overrideText]) {
    final text = (overrideText ?? _inputController.text).trim();
    if (text.isEmpty) return;

    final profile = ref.read(userProfileProvider);
    final language = ref.read(appLanguageProvider);
    final metrics = ref.read(pregnancyMetricsProvider);

    final result = AshaCompanionEngine.triageMindDump(
      input: text,
      profile: profile,
      language: language,
      pregnancyWeek: metrics.completedWeeks,
    );

    setState(() {
      _result = result;
      _savedToNotebook = false;
      _phase = _MindDumpPhase.nextStep;
    });

    _ashaController.isListening = false;
    if (result.isUrgent) {
      _ashaController.showConcern();
    } else {
      _ashaController.reassure();
    }
  }

  void _startSittingWithAsha() {
    final minutes = _result?.suggestedMinutes ?? 3;
    _timer?.cancel();
    setState(() {
      _totalSeconds = minutes * 60;
      _remainingSeconds = _totalSeconds;
      _halfwayCheckedIn = false;
      _phase = _MindDumpPhase.doingNow;
    });
    _ashaController.encourage();

    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_remainingSeconds <= 1) {
        timer.cancel();
        _completeFocusSession();
      } else {
        setState(() {
          _remainingSeconds--;
          if (!_halfwayCheckedIn && _remainingSeconds <= _totalSeconds ~/ 2) {
            _halfwayCheckedIn = true;
            _ashaController.happyJump();
          }
        });
      }
    });
  }

  void _completeFocusSession() {
    _timer?.cancel();
    setState(() => _phase = _MindDumpPhase.celebrated);
    _ashaController.celebrateMilestone();
  }

  Future<void> _saveNoteToNotebook() async {
    final raw = _inputController.text.trim();
    if (raw.isEmpty || _savedToNotebook) return;
    await ref.read(ashaMemoriesProvider.notifier).addMemory(
          category: 'note',
          content: raw.length > 110 ? '${raw.substring(0, 107)}...' : raw,
        );
    if (mounted) {
      setState(() => _savedToNotebook = true);
      _ashaController.happyJump();
    }
  }

  String _formatClock(int seconds) {
    final mins = (seconds ~/ 60).toString().padLeft(2, '0');
    final secs = (seconds % 60).toString().padLeft(2, '0');
    return '$mins:$secs';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: DigiMamaColors.canvas,
      body: SafeArea(
        child: Column(
          children: [
            // Clean minimal header
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
              child: Row(
                children: [
                  DigiMamaCircleIconButton(
                    icon: const Icon(Icons.chevron_left_rounded, size: 22),
                    onTap: () {
                      if (_phase == _MindDumpPhase.nextStep) {
                        setState(() => _phase = _MindDumpPhase.input);
                        _ashaController.isListening = true;
                      } else if (_phase == _MindDumpPhase.doingNow) {
                        _timer?.cancel();
                        setState(() => _phase = _MindDumpPhase.nextStep);
                      } else {
                        widget.onBack();
                      }
                    },
                    semanticLabel: tr('Back'),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      switch (_phase) {
                        _MindDumpPhase.input => tr('Tell Asha Everything'),
                        _MindDumpPhase.nextStep => tr('One Gentle Next Step'),
                        _MindDumpPhase.doingNow => tr('Sitting With Asha'),
                        _MindDumpPhase.celebrated => tr('Well Done, Mama'),
                      },
                      style: DigiMamaTypography.cardTitle(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),

            Expanded(
              child: AnimatedSwitcher(
                duration: MediaQuery.of(context).disableAnimations
                    ? Duration.zero
                    : const Duration(milliseconds: 220),
                child: switch (_phase) {
                  _MindDumpPhase.input => _buildInputPhase(),
                  _MindDumpPhase.nextStep => _buildNextStepPhase(),
                  _MindDumpPhase.doingNow => _buildDoingNowPhase(),
                  _MindDumpPhase.celebrated => _buildCelebratedPhase(),
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInputPhase() {
    return ListView(
      key: const ValueKey('input'),
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
      children: [
        Center(
          child: Container(
            width: 176,
            height: 176,
            decoration: BoxDecoration(
              color: DigiMamaColors.lightMint,
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: AshaMascot(controller: _ashaController, size: 164),
          ),
        ),
        const SizedBox(height: 14),
        Text(
          tr('Messy is fine. Unload what is on your mind.'),
          textAlign: TextAlign.center,
          style: DigiMamaTypography.cardTitle().copyWith(fontSize: 19),
        ),
        const SizedBox(height: 6),
        Text(
          tr('Asha will hand back just one calm next step.'),
          textAlign: TextAlign.center,
          style: DigiMamaTypography.caption(color: DigiMamaColors.textSecondary),
        ),
        const SizedBox(height: 16),

        // Quick starters
        Wrap(
          spacing: 8,
          runSpacing: 8,
          alignment: WrapAlignment.center,
          children: _starters.map((item) {
            return InkWell(
              onTap: () {
                _inputController.text = item.$1;
                _handToAsha(item.$1);
              },
              borderRadius: BorderRadius.circular(DigiMamaRadii.pill),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(DigiMamaRadii.pill),
                  boxShadow: DigiMamaShadows.softCard,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(item.$2, size: 16, color: DigiMamaColors.primaryTeal),
                    const SizedBox(width: 6),
                    Text(
                      item.$1,
                      style: DigiMamaTypography.caption(
                        color: DigiMamaColors.charcoal,
                      ).copyWith(fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              ),
            );
          }).toList(),
        ),

        const SizedBox(height: 16),

        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(DigiMamaRadii.bentoCard),
            boxShadow: DigiMamaShadows.softCard,
          ),
          child: TextField(
            controller: _inputController,
            maxLines: 4,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(
              hintText:
                  tr('e.g. My back feels tired, I still need to prepare for my clinic visit, and I forgot to drink water...'),
              border: InputBorder.none,
              filled: false,
            ),
          ),
        ),

        const SizedBox(height: 16),
        SizedBox(
          height: 54,
          child: ElevatedButton.icon(
            onPressed: _handToAsha,
            icon: const Icon(Icons.auto_awesome_rounded, size: 18),
            label: Text(tr('Hand it to Asha')),
          ),
        ),
      ],
    );
  }

  Widget _buildNextStepPhase() {
    final res = _result!;
    return ListView(
      key: const ValueKey('next'),
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
      children: [
        Row(
          children: [
            AshaMascot(controller: _ashaController, size: 108),
            const SizedBox(width: 12),
            Expanded(
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: DigiMamaColors.butterPrompt,
                  borderRadius: BorderRadius.circular(DigiMamaRadii.milestoneCard),
                ),
                child: Text(
                  res.ashaEncouragement,
                  style: DigiMamaTypography.body(color: DigiMamaColors.charcoal),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),

        // DO NOW Hero Card
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: res.isUrgent
                ? DigiMamaColors.urgentBg
                : DigiMamaColors.lightMint,
            borderRadius: BorderRadius.circular(DigiMamaRadii.bentoCard),
            border: Border.all(
              color: res.isUrgent
                  ? DigiMamaColors.urgentBorder
                  : DigiMamaColors.primaryTeal.withValues(alpha: 0.35),
              width: 1.5,
            ),
            boxShadow: DigiMamaShadows.softCard,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: res.isUrgent
                      ? DigiMamaColors.urgentTitle
                      : DigiMamaColors.primaryTeal,
                  borderRadius: BorderRadius.circular(DigiMamaRadii.pill),
                ),
                child: Text(
                  res.isUrgent ? tr('URGENT CARE STEP') : 'DO NOW · ${res.suggestedMinutes} MIN',
                  style: DigiMamaTypography.overline(color: Colors.white)
                      .copyWith(fontSize: 10.5),
                ),
              ),
              const SizedBox(height: 10),
              Text(
                res.doNowTitle,
                style: DigiMamaTypography.cardTitle().copyWith(fontSize: 19),
              ),
              const SizedBox(height: 6),
              Text(
                res.doNowDetail,
                style: DigiMamaTypography.body(color: DigiMamaColors.textSecondary),
              ),
            ],
          ),
        ),

        const SizedBox(height: 14),

        // WHAT CAN WAIT Card
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(DigiMamaRadii.bentoCard),
            boxShadow: DigiMamaShadows.softCard,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                tr('WHAT CAN WAIT'),
                style: DigiMamaTypography.overline(),
              ),
              const SizedBox(height: 8),
              ...res.canWaitItems.map(
                (item) => Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.schedule_rounded,
                        size: 16,
                        color: DigiMamaColors.textSecondary,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          item,
                          style: DigiMamaTypography.body(
                            color: DigiMamaColors.textSecondary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 18),

        if (res.isUrgent)
          SizedBox(
            height: 54,
            child: ElevatedButton.icon(
              onPressed: widget.onOpenCare,
              style: ElevatedButton.styleFrom(
                backgroundColor: DigiMamaColors.urgentTitle,
              ),
              icon: const Icon(Icons.local_hospital_rounded, size: 18),
              label: Text(tr('Open Verified Care Now')),
            ),
          )
        else
          SizedBox(
            height: 54,
            child: ElevatedButton.icon(
              onPressed: _startSittingWithAsha,
              icon: const Icon(Icons.play_arrow_rounded, size: 22),
              label: Text(tr('Do this with Asha')),
            ),
          ),

        const SizedBox(height: 10),
        OutlinedButton.icon(
          onPressed: _savedToNotebook ? null : _saveNoteToNotebook,
          icon: Icon(
            _savedToNotebook ? Icons.check_circle_rounded : Icons.book_outlined,
            size: 18,
          ),
          label: Text(
            _savedToNotebook
                ? tr('Saved to Asha\'s Notebook')
                : tr('Save note to Asha\'s Notebook'),
          ),
          style: OutlinedButton.styleFrom(
            minimumSize: const Size(double.infinity, 48),
            shape: const StadiumBorder(),
            foregroundColor: DigiMamaColors.primaryTeal,
            side: const BorderSide(color: DigiMamaColors.primaryTeal),
          ),
        ),
      ],
    );
  }

  Widget _buildDoingNowPhase() {
    final progress = _totalSeconds == 0
        ? 1.0
        : ((_totalSeconds - _remainingSeconds) / _totalSeconds).clamp(0.0, 1.0);
    final res = _result!;

    return Center(
      key: const ValueKey('doing'),
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Stack(
              alignment: Alignment.center,
              children: [
                SizedBox(
                  width: 236,
                  height: 236,
                  child: CircularProgressIndicator(
                    value: progress.clamp(0.04, 1.0),
                    strokeWidth: 8,
                    backgroundColor: DigiMamaColors.lightMint,
                    valueColor: const AlwaysStoppedAnimation<Color>(
                      DigiMamaColors.primaryTeal,
                    ),
                  ),
                ),
                AshaMascot(controller: _ashaController, size: 196),
              ],
            ),
            const SizedBox(height: 18),
            Text(
              _formatClock(_remainingSeconds),
              style: DigiMamaTypography.heroTitle().copyWith(fontSize: 34),
            ),
            const SizedBox(height: 8),
            Text(
              res.doNowTitle,
              textAlign: TextAlign.center,
              style: DigiMamaTypography.cardTitle().copyWith(fontSize: 18),
            ),
            const SizedBox(height: 8),
            Text(
              _halfwayCheckedIn
                  ? tr('You are halfway there, Mama. Slow, steady breaths.')
                  : tr('I am sitting right here with you. No rush at all.'),
              textAlign: TextAlign.center,
              style: DigiMamaTypography.body(color: DigiMamaColors.textSecondary),
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              height: 54,
              child: ElevatedButton.icon(
                onPressed: _completeFocusSession,
                icon: const Icon(Icons.check_rounded, size: 20),
                label: Text(tr('I did it')),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCelebratedPhase() {
    final profile = ref.watch(userProfileProvider);
    return Center(
      key: const ValueKey('done'),
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AshaMascot(controller: _ashaController, size: 224),
            const SizedBox(height: 16),
            Text(
              tr('Proud of you, {preferredName}!', {'preferredName': profile.preferredName}),
              textAlign: TextAlign.center,
              style: DigiMamaTypography.heroTitle(),
            ),
            const SizedBox(height: 8),
            Text(
              tr('Small, calm moments of care add up every day for you and your baby.'),
              textAlign: TextAlign.center,
              style: DigiMamaTypography.body(color: DigiMamaColors.textSecondary),
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              height: 54,
              child: ElevatedButton(
                onPressed: widget.onBack,
                child: Text(tr('Back to Home')),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
