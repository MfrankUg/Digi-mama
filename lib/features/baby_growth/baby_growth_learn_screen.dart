import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/digimama_colors.dart';
import '../../core/theme/digimama_theme.dart';
import '../../core/theme/digimama_typography.dart';
import '../../shared/data/pregnancy_week_guide.dart';
import '../../shared/providers/app_providers.dart';

class _FetalBiometrics {
  const _FetalBiometrics({
    required this.lengthCm,
    required this.weightLabel,
    required this.heartBpm,
    required this.brainNote,
    required this.heartNote,
    required this.bonesNote,
    required this.lungsNote,
    required this.quizQuestion,
    required this.quizOptions,
    required this.correctIndex,
    required this.quizExplanation,
  });

  final String lengthCm;
  final String weightLabel;
  final int heartBpm;
  final String brainNote;
  final String heartNote;
  final String bonesNote;
  final String lungsNote;
  final String quizQuestion;
  final List<String> quizOptions;
  final int correctIndex;
  final String quizExplanation;

  static _FetalBiometrics forWeek(int week) {
    final w = week.clamp(4, 42);
    // Clinically realistic fetal crown-rump / crown-heel length & weight curve.
    final double cm;
    final int grams;
    if (w <= 12) {
      cm = 0.4 + (w - 4) * 0.65;
      grams = math.max(1, ((w - 4) * (w - 4) * 0.25).round());
    } else if (w <= 20) {
      cm = 5.6 + (w - 12) * 1.45;
      grams = (14 + math.pow(w - 11, 2.2) * 3.1).round();
    } else if (w <= 28) {
      cm = 17.2 + (w - 20) * 2.5;
      grams = (300 + (w - 20) * 90).round();
    } else if (w <= 36) {
      cm = 37.2 + (w - 28) * 1.25;
      grams = (1020 + (w - 28) * 205).round();
    } else {
      cm = 47.2 + (w - 36) * 0.7;
      grams = (2660 + (w - 36) * 165).round();
    }

    final weightStr = grams >= 1000
        ? '${(grams / 1000).toStringAsFixed(2)} kg'
        : '$grams g';
    final bpm = w < 12
        ? 162
        : w < 24
        ? 150
        : 142;

    if (w <= 13) {
      return _FetalBiometrics(
        lengthCm: '${cm.toStringAsFixed(1)} cm',
        weightLabel: weightStr,
        heartBpm: bpm,
        brainNote:
            'Neural tube closes and early brain hemispheres form rapidly. Daily folic acid protects brain and spinal cord development.',
        heartNote:
            'Tiny heart beats steadily around $bpm BPM, pumping blood through developing vessels and the early placenta.',
        bonesNote:
            'Soft cartilage templates for arms, legs, fingers, and ribs are forming; subtle reflexive movements begin.',
        lungsNote:
            'Early airway buds branch out inside the chest while oxygen is supplied smoothly via the placenta.',
        quizQuestion:
            'Which nutrient is most critical in the first trimester to protect your baby\'s developing brain and spine?',
        quizOptions: const [
          'Folic acid (folate)',
          'Extra table salt',
          'Strong black tea',
        ],
        correctIndex: 0,
        quizExplanation:
            'Folic acid supports healthy closure of the neural tube (brain and spinal cord) during the first 12 weeks.',
      );
    }
    if (w <= 27) {
      return _FetalBiometrics(
        lengthCm: '${cm.toStringAsFixed(1)} cm',
        weightLabel: weightStr,
        heartBpm: bpm,
        brainNote:
            'Auditory pathways mature — your baby begins hearing your heartbeat and voice. Sleep-wake cycles become distinct.',
        heartNote:
            'All four heart chambers pump strongly at ~$bpm BPM, audible on a clinic Doppler during antenatal visits.',
        bonesNote:
            'Calcium hardens growing bones (ossification). Baby stretches, rolls, and kicks you can begin to feel.',
        lungsNote:
            'Bronchioles and tiny air sacs develop while baby practices gentle rhythmic chest-wall breathing movements.',
        quizQuestion:
            'Around weeks 18–22, what key antenatal check helps assess your baby\'s anatomy and placenta?',
        quizOptions: const [
          'Mid-pregnancy anomaly ultrasound scan',
          'Skipping antenatal visits until labor',
          'Stopping iron-folate tablets',
        ],
        correctIndex: 0,
        quizExplanation:
            'A mid-pregnancy scan checks fetal anatomy, growth, amniotic fluid, and placenta position.',
      );
    }
    return _FetalBiometrics(
      lengthCm: '${cm.toStringAsFixed(1)} cm',
      weightLabel: weightStr,
      heartBpm: bpm,
      brainNote:
          'Rapid third-trimester brain folding and nerve myelination. Baby recognizes familiar voices and light.',
      heartNote:
          'Strong, steady ~$bpm BPM circulation prepares baby for the transition to breathing air at birth.',
      bonesNote:
          'Bones are firm (except flexible skull plates for delivery) and baby gains healthy insulating fat weekly.',
      lungsNote:
          'Surfactant coats the tiny lung air sacs so baby\'s lungs can inflate smoothly with the very first cry.',
      quizQuestion:
          'In the third trimester, what should you do if you notice your baby moving noticeably less than usual?',
      quizOptions: const [
        'Visit your midwife or clinic right away',
        'Wait 3–4 days to see if it changes',
        'Drink strong coffee and ignore it',
      ],
      correctIndex: 0,
      quizExplanation:
          'A drop in your baby\'s usual movement pattern should always be checked promptly by a clinician.',
    );
  }
}

/// Interactive 2.5D gamified clinical studio for Baby Growth.
/// Follows real-time gestational age & remaining weeks from [pregnancyMetricsProvider].
class BabyGrowthLearnScreen extends ConsumerStatefulWidget {
  const BabyGrowthLearnScreen({super.key, required this.onOpenAsha});

  final VoidCallback onOpenAsha;

  @override
  ConsumerState<BabyGrowthLearnScreen> createState() =>
      _BabyGrowthLearnScreenState();
}

class _BabyGrowthLearnScreenState extends ConsumerState<BabyGrowthLearnScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulseCtrl;

  // Interactive 2.5D parallax tilt offset (-1..1)
  Offset _tilt = Offset.zero;
  int? _previewWeek;
  String _activeHotspot = 'brain';
  final Set<String> _exploredHotspots = {'brain'};
  int _sessionKicks = 0;
  int? _selectedQuizOption;
  bool _heartbeatPlaying = false;
  Timer? _heartbeatTimer;

  int get _xp =>
      _exploredHotspots.length * 25 +
      math.min(_sessionKicks, 10) * 5 +
      (_selectedQuizOption != null ? 40 : 0);

  @override
  void initState() {
    super.initState();
    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    )..repeat();
  }

  @override
  void dispose() {
    _heartbeatTimer?.cancel();
    _pulseCtrl.dispose();
    super.dispose();
  }

  void _toggleHeartbeat(int bpm) {
    if (_heartbeatPlaying) {
      _heartbeatTimer?.cancel();
      setState(() => _heartbeatPlaying = false);
      return;
    }
    setState(() => _heartbeatPlaying = true);
    final intervalMs = (60000 / bpm).round().clamp(360, 520);
    void beat() {
      if (!mounted || !_heartbeatPlaying) return;
      HapticFeedback.mediumImpact();
      Future.delayed(const Duration(milliseconds: 110), () {
        if (mounted && _heartbeatPlaying) HapticFeedback.lightImpact();
      });
    }

    beat();
    _heartbeatTimer = Timer.periodic(
      Duration(milliseconds: intervalMs),
      (_) => beat(),
    );
  }

  void _selectHotspot(String id) {
    HapticFeedback.selectionClick();
    setState(() {
      _activeHotspot = id;
      _exploredHotspots.add(id);
    });
  }

  void _logKick() {
    HapticFeedback.mediumImpact();
    setState(() => _sessionKicks = (_sessionKicks + 1).clamp(0, 20));
  }

  @override
  Widget build(BuildContext context) {
    final metrics = ref.watch(pregnancyMetricsProvider);
    final currentWeek = metrics.completedWeeks.clamp(4, 42);
    final week = _previewWeek ?? currentWeek;
    final remainingWeeks = (40 - week).clamp(0, 40);
    final remainingDays = week == currentWeek
        ? metrics.remainingDays
        : remainingWeeks * 7;
    final bio = _FetalBiometrics.forWeek(week);
    final guide = PregnancyWeekGuides.forWeek(week);
    final progress = (week / 40.0).clamp(0.0, 1.0);
    final level = 1 + (_xp ~/ 60);

    final hotspotData = <String, ({String title, IconData icon, String body})>{
      'brain': (
        title: 'Brain & Senses',
        icon: Icons.psychology_outlined,
        body: bio.brainNote,
      ),
      'heart': (
        title: 'Heart · ${bio.heartBpm} BPM',
        icon: Icons.favorite_outline_rounded,
        body: bio.heartNote,
      ),
      'bones': (
        title: 'Bones & Movement',
        icon: Icons.accessibility_new_rounded,
        body: bio.bonesNote,
      ),
      'lungs': (
        title: 'Lungs & Growth',
        icon: Icons.air_rounded,
        body: bio.lungsNote,
      ),
    };
    final activeInfo = hotspotData[_activeHotspot]!;

    return Scaffold(
      backgroundColor: DigiMamaColors.canvas,
      body: SafeArea(
        child: Column(
          children: [
            // Top Clinical Studio Header with Level & XP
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
                          'Baby Growth Studio',
                          style: DigiMamaTypography.cardTitle(
                            color: DigiMamaColors.textHeading,
                          ).copyWith(fontSize: 17, fontWeight: FontWeight.w800),
                        ),
                        Text(
                          'Week $week of 40 · $remainingWeeks wks left',
                          style: DigiMamaTypography.caption(
                            color: DigiMamaColors.primaryTeal,
                          ).copyWith(fontWeight: FontWeight.w700),
                        ),
                      ],
                    ),
                  ),
                  // Gamified XP & Level Pill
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
                          Icons.workspace_premium_rounded,
                          size: 15,
                          color: DigiMamaColors.mintTop,
                        ),
                        const SizedBox(width: 5),
                        Text(
                          'Lv $level · $_xp XP',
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
                  // 1. 2.5D Interactive Parallax Fetal Stage
                  GestureDetector(
                    onPanUpdate: (d) {
                      setState(() {
                        _tilt = Offset(
                          (_tilt.dx + d.delta.dx * 0.008).clamp(-1.0, 1.0),
                          (_tilt.dy + d.delta.dy * 0.008).clamp(-1.0, 1.0),
                        );
                      });
                    },
                    onPanEnd: (_) => setState(() => _tilt = Offset.zero),
                    child: AnimatedBuilder(
                      animation: _pulseCtrl,
                      builder: (context, _) {
                        final wave = math.sin(_pulseCtrl.value * 2 * math.pi);
                        final beatScale = _heartbeatPlaying
                            ? 1.0 + 0.045 * math.sin(_pulseCtrl.value * 6 * math.pi).abs()
                            : 1.0 + 0.018 * wave;
                        return Transform(
                          alignment: Alignment.center,
                          transform: Matrix4.identity()
                            ..setEntry(3, 2, 0.0012)
                            ..rotateY(_tilt.dx * 0.14)
                            ..rotateX(-_tilt.dy * 0.10),
                          child: Container(
                            height: 280,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(28),
                              gradient: const LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [
                                  Color(0xFF0E3B43),
                                  Color(0xFF0B5A66),
                                  Color(0xFF123047),
                                ],
                              ),
                              boxShadow: DigiMamaShadows.softCard,
                            ),
                            clipBehavior: Clip.antiAlias,
                            child: Stack(
                              fit: StackFit.expand,
                              children: [
                                // Real-life ambient layer (back parallax plane)
                                Transform.translate(
                                  offset: Offset(-_tilt.dx * 10, -_tilt.dy * 8),
                                  child: Opacity(
                                    opacity: 0.28,
                                    child: Image.asset(
                                      'assets/images/insight-growth.png',
                                      fit: BoxFit.cover,
                                    ),
                                  ),
                                ),

                                // Soft radial bioluminescent womb glow
                                DecoratedBox(
                                  decoration: BoxDecoration(
                                    gradient: RadialGradient(
                                      colors: [
                                        DigiMamaColors.mintTop.withValues(
                                          alpha: 0.34,
                                        ),
                                        Colors.transparent,
                                      ],
                                      radius: 0.72,
                                    ),
                                  ),
                                ),

                                // 2.5D Hero Fetus Foreground Layer
                                Center(
                                  child: Transform.translate(
                                    offset: Offset(
                                      _tilt.dx * 14,
                                      _tilt.dy * 10 - wave * 4,
                                    ),
                                    child: Transform.scale(
                                      scale: beatScale,
                                      child: Image.asset(
                                        'assets/images/fetus-womb.png',
                                        width: 196,
                                        height: 196,
                                        fit: BoxFit.contain,
                                      ),
                                    ),
                                  ),
                                ),

                                // 4 Interactive Clinical Hotspots on 2.5D Stage
                                _HotspotPin(
                                  left: 22,
                                  top: 26,
                                  label: 'Brain',
                                  active: _activeHotspot == 'brain',
                                  explored: _exploredHotspots.contains('brain'),
                                  onTap: () => _selectHotspot('brain'),
                                ),
                                _HotspotPin(
                                  right: 22,
                                  top: 26,
                                  label: '${bio.heartBpm} BPM',
                                  active: _activeHotspot == 'heart',
                                  explored: _exploredHotspots.contains('heart'),
                                  onTap: () => _selectHotspot('heart'),
                                ),
                                _HotspotPin(
                                  left: 22,
                                  bottom: 64,
                                  label: 'Bones',
                                  active: _activeHotspot == 'bones',
                                  explored: _exploredHotspots.contains('bones'),
                                  onTap: () => _selectHotspot('bones'),
                                ),
                                _HotspotPin(
                                  right: 22,
                                  bottom: 64,
                                  label: 'Lungs',
                                  active: _activeHotspot == 'lungs',
                                  explored: _exploredHotspots.contains('lungs'),
                                  onTap: () => _selectHotspot('lungs'),
                                ),

                                // Bottom Stage Bar: Real-time Biometrics + Heartbeat Feel
                                Positioned(
                                  left: 14,
                                  right: 14,
                                  bottom: 12,
                                  child: Row(
                                    children: [
                                      _StageMetricPill(
                                        label: 'Length',
                                        value: bio.lengthCm,
                                      ),
                                      const SizedBox(width: 8),
                                      _StageMetricPill(
                                        label: 'Weight',
                                        value: bio.weightLabel,
                                      ),
                                      const Spacer(),
                                      InkWell(
                                        onTap: () =>
                                            _toggleHeartbeat(bio.heartBpm),
                                        borderRadius: BorderRadius.circular(99),
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 12,
                                            vertical: 7,
                                          ),
                                          decoration: BoxDecoration(
                                            color: _heartbeatPlaying
                                                ? const Color(0xFFFF5249)
                                                : Colors.white.withValues(
                                                    alpha: 0.18,
                                                  ),
                                            borderRadius: BorderRadius.circular(
                                              99,
                                            ),
                                            border: Border.all(
                                              color: Colors.white.withValues(
                                                alpha: 0.4,
                                              ),
                                            ),
                                          ),
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Icon(
                                                _heartbeatPlaying
                                                    ? Icons.favorite_rounded
                                                    : Icons.monitor_heart_outlined,
                                                color: Colors.white,
                                                size: 15,
                                              ),
                                              const SizedBox(width: 5),
                                              Text(
                                                _heartbeatPlaying
                                                    ? 'Feeling pulse'
                                                    : 'Feel pulse',
                                                style:
                                                    DigiMamaTypography.caption(
                                                      color: Colors.white,
                                                    ).copyWith(
                                                      fontSize: 11,
                                                      fontWeight:
                                                          FontWeight.w700,
                                                    ),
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
                      },
                    ),
                  ),

                  const SizedBox(height: 14),

                  // 2. Active Hotspot Clinical Insight Card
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
                        Row(
                          children: [
                            Container(
                              width: 36,
                              height: 36,
                              decoration: const BoxDecoration(
                                color: DigiMamaColors.lightMint,
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                activeInfo.icon,
                                color: DigiMamaColors.primaryTeal,
                                size: 20,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    activeInfo.title,
                                    style: DigiMamaTypography.bodyMedium(
                                      color: DigiMamaColors.textHeading,
                                    ).copyWith(fontWeight: FontWeight.w700),
                                  ),
                                  Text(
                                    '${_exploredHotspots.length}/4 systems explored (+25 XP each)',
                                    style: DigiMamaTypography.caption(
                                      color: DigiMamaColors.primaryTeal,
                                    ).copyWith(fontSize: 11),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Text(
                          activeInfo.body,
                          style: DigiMamaTypography.body(
                            color: DigiMamaColors.textBody,
                          ).copyWith(height: 1.45),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 14),

                  // 3. Real-Time Remaining Weeks Timeline & Interactive Week Scrubber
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
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'REAL-TIME PREGNANCY TIMELINE',
                              style: DigiMamaTypography.overline(),
                            ),
                            if (_previewWeek != null &&
                                _previewWeek != currentWeek)
                              InkWell(
                                onTap: () =>
                                    setState(() => _previewWeek = null),
                                child: Text(
                                  'Back to Week $currentWeek',
                                  style: DigiMamaTypography.caption(
                                    color: DigiMamaColors.primaryTeal,
                                  ).copyWith(fontWeight: FontWeight.w700),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Week $week',
                              style: DigiMamaTypography.cardTitle(
                                color: DigiMamaColors.textHeading,
                              ),
                            ),
                            Text(
                              '$remainingWeeks wks ($remainingDays days) to birth',
                              style: DigiMamaTypography.caption(
                                color: DigiMamaColors.deepTeal,
                              ).copyWith(fontWeight: FontWeight.w700),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(99),
                          child: LinearProgressIndicator(
                            value: progress,
                            minHeight: 8,
                            backgroundColor: DigiMamaColors.lightMint,
                            valueColor: const AlwaysStoppedAnimation<Color>(
                              DigiMamaColors.primaryTeal,
                            ),
                          ),
                        ),
                        Slider(
                          value: week.toDouble(),
                          min: 4,
                          max: 40,
                          divisions: 36,
                          activeColor: DigiMamaColors.primaryTeal,
                          inactiveColor: DigiMamaColors.borderSubtle,
                          onChanged: (v) {
                            HapticFeedback.selectionClick();
                            setState(() {
                              _previewWeek = v.round();
                              _selectedQuizOption = null;
                            });
                          },
                        ),
                        Text(
                          guide.headline,
                          style: DigiMamaTypography.caption(
                            color: DigiMamaColors.textBody,
                          ).copyWith(fontWeight: FontWeight.w600),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 14),

                  // 4. Gamified Daily Movement Check-In
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(22),
                      boxShadow: DigiMamaShadows.softCard,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'DAILY MOVEMENT QUEST',
                                style: DigiMamaTypography.overline(),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '$_sessionKicks / 10 kicks logged',
                                style: DigiMamaTypography.bodyMedium(
                                  color: DigiMamaColors.textHeading,
                                ).copyWith(fontWeight: FontWeight.w700),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Tap whenever you feel a gentle kick, flutter, or roll.',
                                style: DigiMamaTypography.caption(
                                  color: DigiMamaColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        ElevatedButton.icon(
                          onPressed: _logKick,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: DigiMamaColors.primaryTeal,
                            foregroundColor: Colors.white,
                            shape: const StadiumBorder(),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 12,
                            ),
                          ),
                          icon: const Icon(Icons.touch_app_rounded, size: 18),
                          label: const Text('+1 Kick'),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 14),

                  // 5. Clinician Micro-Quiz Quest (+40 XP)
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
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'CLINICIAN CHECK-IN QUEST',
                              style: DigiMamaTypography.overline(),
                            ),
                            Text(
                              '+40 XP',
                              style: DigiMamaTypography.caption(
                                color: DigiMamaColors.primaryTeal,
                              ).copyWith(fontWeight: FontWeight.w800),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          bio.quizQuestion,
                          style: DigiMamaTypography.bodyMedium(
                            color: DigiMamaColors.textHeading,
                          ).copyWith(fontWeight: FontWeight.w700, height: 1.35),
                        ),
                        const SizedBox(height: 10),
                        for (var i = 0; i < bio.quizOptions.length; i++)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: InkWell(
                              onTap: () {
                                HapticFeedback.lightImpact();
                                setState(() => _selectedQuizOption = i);
                              },
                              borderRadius: BorderRadius.circular(14),
                              child: Container(
                                width: double.infinity,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 12,
                                ),
                                decoration: BoxDecoration(
                                  color: _selectedQuizOption == null
                                      ? DigiMamaColors.canvas
                                      : i == bio.correctIndex
                                      ? DigiMamaColors.lightMint
                                      : _selectedQuizOption == i
                                      ? const Color(0xFFFFF1F0)
                                      : DigiMamaColors.canvas,
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                    color: _selectedQuizOption == null
                                        ? Colors.transparent
                                        : i == bio.correctIndex
                                        ? DigiMamaColors.primaryTeal
                                        : _selectedQuizOption == i
                                        ? const Color(0xFFD92D20)
                                        : Colors.transparent,
                                  ),
                                ),
                                child: Text(
                                  bio.quizOptions[i],
                                  style: DigiMamaTypography.body(
                                    color: DigiMamaColors.textHeading,
                                  ).copyWith(fontWeight: FontWeight.w600),
                                ),
                              ),
                            ),
                          ),
                        if (_selectedQuizOption != null) ...[
                          const SizedBox(height: 4),
                          Text(
                            bio.quizExplanation,
                            style: DigiMamaTypography.caption(
                              color: DigiMamaColors.deepTeal,
                            ).copyWith(height: 1.4, fontWeight: FontWeight.w600),
                          ),
                        ],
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
                      label: const Text('Ask Asha about this week'),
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

class _HotspotPin extends StatelessWidget {
  const _HotspotPin({
    this.left,
    this.right,
    this.top,
    this.bottom,
    required this.label,
    required this.active,
    required this.explored,
    required this.onTap,
  });

  final double? left;
  final double? right;
  final double? top;
  final double? bottom;
  final String label;
  final bool active;
  final bool explored;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Positioned(
      left: left,
      right: right,
      top: top,
      bottom: bottom,
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
          decoration: BoxDecoration(
            color: active
                ? DigiMamaColors.mintTop
                : Colors.black.withValues(alpha: 0.45),
            borderRadius: BorderRadius.circular(99),
            border: Border.all(
              color: active
                  ? Colors.white
                  : Colors.white.withValues(alpha: 0.45),
              width: active ? 1.6 : 1,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                explored
                    ? Icons.check_circle_rounded
                    : Icons.radio_button_checked_rounded,
                size: 13,
                color: active ? DigiMamaColors.charcoal : DigiMamaColors.mintTop,
              ),
              const SizedBox(width: 5),
              Text(
                label,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: active ? DigiMamaColors.charcoal : Colors.white,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StageMetricPill extends StatelessWidget {
  const _StageMetricPill({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.36),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withValues(alpha: 0.22)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label.toUpperCase(),
            style: TextStyle(
              fontSize: 9,
              fontWeight: FontWeight.w700,
              color: Colors.white.withValues(alpha: 0.72),
              letterSpacing: 0.5,
            ),
          ),
          Text(
            value,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w800,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }
}
