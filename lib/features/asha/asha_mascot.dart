import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/theme/digimama_colors.dart';
import 'asha_controller.dart';

/// Expressive animated Asha mascot driven by [AshaController].
///
/// Brings Asha to life with:
/// - 17 transparent 3D poses with natural breathing, sway, and squash-stretch
/// - Real-time mouth movement & hand gesture cycling while speaking
/// - Full 5-frame 3D jump-and-spin sequence with parabolic arc & ground shadow
/// - Interactive tap & double-tap reactions (jump spin, wave, kiss, wink, hug,
///   surprise) with floating sparkle/heart bursts and haptic feedback
class AshaMascot extends StatefulWidget {
  const AshaMascot({
    super.key,
    required this.controller,
    this.size = 190,
    this.interactive = true,
    this.onTap,
  });

  final AshaController controller;
  final double size;
  final bool interactive;
  final VoidCallback? onTap;

  @override
  State<AshaMascot> createState() => _AshaMascotState();
}

class _AshaMascotState extends State<AshaMascot> with TickerProviderStateMixin {
  /// 5-frame jump-and-spin sequence sliced from the jump sprite sheet.
  static const List<String> _jumpFrames = [
    'assets/asha_poses/asha_jump_0.png', // crouch anticipation
    'assets/asha_poses/asha_jump_1.png', // push-off twist
    'assets/asha_poses/asha_jump_2.png', // mid-air turn
    'assets/asha_poses/asha_jump_3.png', // high jump spin
    'assets/asha_poses/asha_jump_4.png', // peak celebratory jump
  ];

  /// Natural mouth-shape & hand-gesture cadence cycled while speaking.
  static const List<String> _speakingFrames = [
    'assets/asha_poses/asha_welcome.png', // open happy mouth
    'assets/asha_poses/asha_showing_reminder.png', // small "o" mouth + point
    'assets/asha_poses/asha_anim_wink_point.png', // winking & pointing with sparkles
    'assets/asha_poses/asha_asking_question.png', // mid-open mouth + open palms
    'assets/asha_poses/asha_anim_giggle.png', // cheerful laugh
    'assets/asha_poses/asha_point_progress.png', // wide smile + gesture
    'assets/asha_poses/asha_anim_curious.png', // warm head tilt
    'assets/asha_poses/asha_reassuring.png', // gentle open mouth + calm palm
  ];

  /// Playful living idle animation sequence so Asha moves naturally on Ask Asha.
  static const List<String> _idleFrames = [
    'assets/asha_poses/asha_anim_skip.png',
    'assets/asha_poses/asha_anim_giggle.png',
    'assets/asha_poses/asha_anim_dance.png',
    'assets/asha_poses/asha_anim_teddy.png',
    'assets/asha_poses/asha_anim_wink_point.png',
    'assets/asha_poses/asha_anim_hearts_jump.png',
    'assets/asha_poses/asha_anim_sweet.png',
    'assets/asha_poses/asha_anim_curious.png',
    'assets/asha_poses/asha_welcome.png',
  ];

  /// Attentive listening micro-variations.
  static const List<String> _listeningFrames = [
    'assets/asha_poses/asha_listening.png',
    'assets/asha_poses/asha_anim_curious.png',
    'assets/asha_poses/asha_anim_sweet.png',
    'assets/asha_poses/asha_idle.png',
  ];

  /// Thoughtful wondering loop while Asha prepares a reply.
  static const List<String> _thinkingFrames = [
    'assets/asha_poses/asha_thinking.png',
    'assets/asha_poses/asha_anim_wonder.png',
  ];

  /// Extra full-body poses from the new animated character sheet.
  static const List<String> _extraAnimAssets = [
    'assets/asha_poses/asha_anim_skip.png',
    'assets/asha_poses/asha_anim_giggle.png',
    'assets/asha_poses/asha_anim_curious.png',
    'assets/asha_poses/asha_anim_hearts_jump.png',
    'assets/asha_poses/asha_anim_sweet.png',
    'assets/asha_poses/asha_anim_wonder.png',
    'assets/asha_poses/asha_anim_cry.png',
    'assets/asha_poses/asha_anim_teddy.png',
    'assets/asha_poses/asha_anim_wink_point.png',
    'assets/asha_poses/asha_anim_dance.png',
  ];

  /// Short override pose triggered by interactive taps (e.g. teddy cuddle, dance).
  String? _tapOverrideAsset;
  Timer? _tapOverrideTimer;

  late final AnimationController _motionCtrl;
  late final AnimationController _jumpCtrl;
  late final AnimationController _burstCtrl;

  Timer? _speechTimer;
  int _speechFrameIndex = 0;
  int _tapCycle = 0;
  bool _precached = false;
  bool _isHeartBurst = false;
  AshaMood? _lastMood;

  @override
  void initState() {
    super.initState();
    _motionCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    )..repeat();

    _jumpCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 920),
    );

    _burstCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 850),
    );

    _lastMood = widget.controller.currentMood;
    _syncTimersWithMood(_lastMood!);
    widget.controller.addListener(_onChanged);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_precached) {
      _precached = true;
      for (final path in {
        ..._jumpFrames,
        ..._speakingFrames,
        ..._idleFrames,
        ..._listeningFrames,
        ..._thinkingFrames,
        ..._extraAnimAssets,
        for (final m in AshaMood.values) m.assetPath,
      }) {
        precacheImage(AssetImage(path), context);
      }
    }
  }

  @override
  void didUpdateWidget(covariant AshaMascot oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_onChanged);
      widget.controller.addListener(_onChanged);
      _onChanged();
    }
  }

  void _onChanged() {
    if (!mounted) return;
    final mood = widget.controller.currentMood;
    if (mood != _lastMood) {
      _lastMood = mood;
      _syncTimersWithMood(mood);
      if (mood == AshaMood.happyJump ||
          mood == AshaMood.celebrating ||
          mood == AshaMood.milestoneCelebration) {
        _triggerJumpSpin(hearts: mood == AshaMood.celebrating);
      } else if (mood == AshaMood.blowingKiss) {
        _triggerBurst(hearts: true);
      }
    }
    setState(() {});
  }

  void _syncTimersWithMood(AshaMood mood) {
    _speechTimer?.cancel();
    _speechTimer = null;

    if (mood == AshaMood.speaking) {
      // Natural syllable-rate mouth & gesture movement (~170ms per frame)
      _speechTimer = Timer.periodic(const Duration(milliseconds: 170), (_) {
        if (!mounted) return;
        setState(() {
          _speechFrameIndex = (_speechFrameIndex + 1) % _speakingFrames.length;
        });
      });
    } else if (mood == AshaMood.listening) {
      // Gentle attentive head/hand shift every 1.4s while listening
      _speechTimer = Timer.periodic(const Duration(milliseconds: 1400), (_) {
        if (!mounted) return;
        setState(() {
          _speechFrameIndex = (_speechFrameIndex + 1) % _listeningFrames.length;
        });
      });
    } else if (mood == AshaMood.thinking || mood == AshaMood.askingQuestion) {
      _speechTimer = Timer.periodic(const Duration(milliseconds: 1100), (_) {
        if (!mounted) return;
        setState(() {
          _speechFrameIndex = (_speechFrameIndex + 1) % _thinkingFrames.length;
        });
      });
    } else if (mood == AshaMood.idle || mood == AshaMood.welcome) {
      // Lively idle animations (skipping, giggling, dancing, teddy hug, hearts jump)
      _speechTimer = Timer.periodic(const Duration(milliseconds: 1900), (_) {
        if (!mounted) return;
        setState(() {
          _speechFrameIndex = (_speechFrameIndex + 1) % _idleFrames.length;
        });
      });
    } else {
      _speechFrameIndex = 0;
    }
  }

  void _triggerJumpSpin({bool hearts = false}) {
    _jumpCtrl.forward(from: 0.0);
    _triggerBurst(hearts: hearts);
  }

  void _triggerBurst({bool hearts = false}) {
    _isHeartBurst = hearts;
    _burstCtrl.forward(from: 0.0);
  }

  void _showTapPose(String assetPath, {bool hearts = false}) {
    _tapOverrideTimer?.cancel();
    setState(() => _tapOverrideAsset = assetPath);
    _triggerBurst(hearts: hearts);
    _tapOverrideTimer = Timer(const Duration(milliseconds: 2200), () {
      if (mounted) setState(() => _tapOverrideAsset = null);
    });
  }

  @override
  void dispose() {
    _speechTimer?.cancel();
    _tapOverrideTimer?.cancel();
    widget.controller.removeListener(_onChanged);
    _motionCtrl.dispose();
    _jumpCtrl.dispose();
    _burstCtrl.dispose();
    super.dispose();
  }

  void _handleTap() {
    if (!widget.interactive) return;
    HapticFeedback.lightImpact();
    _tapCycle = (_tapCycle + 1) % 9;
    switch (_tapCycle) {
      case 0:
        widget.controller.happyJump();
        _triggerJumpSpin();
      case 1:
        _showTapPose('assets/asha_poses/asha_anim_hearts_jump.png', hearts: true);
      case 2:
        _showTapPose('assets/asha_poses/asha_anim_teddy.png', hearts: true);
      case 3:
        _showTapPose('assets/asha_poses/asha_anim_dance.png');
      case 4:
        _showTapPose('assets/asha_poses/asha_anim_wink_point.png');
      case 5:
        _showTapPose('assets/asha_poses/asha_anim_giggle.png');
      case 6:
        widget.controller.blowKiss();
        _triggerBurst(hearts: true);
      case 7:
        _showTapPose('assets/asha_poses/asha_anim_skip.png');
      default:
        widget.controller.celebrate();
        _triggerJumpSpin(hearts: true);
    }
    widget.onTap?.call();
  }

  void _handleDoubleTap() {
    if (!widget.interactive) return;
    HapticFeedback.mediumImpact();
    widget.controller.celebrateMilestone();
    _triggerJumpSpin(hearts: true);
    widget.onTap?.call();
  }

  String _activeAssetPath(AshaMood mood, bool reduceMotion) {
    // Play the 5-frame jump-and-spin sequence while the jump animation is active.
    if (!reduceMotion && _jumpCtrl.isAnimating) {
      final p = _jumpCtrl.value;
      final idx = switch (p) {
        < 0.14 => 0, // crouch anticipation
        < 0.30 => 1, // push-off twist
        < 0.48 => 2, // mid-air turn
        < 0.68 => 3, // high jump spin
        < 0.86 => 4, // peak jump
        _ => 1, // landing twist
      };
      return _jumpFrames[idx];
    }

    if (_tapOverrideAsset != null) {
      return _tapOverrideAsset!;
    }

    if (!reduceMotion && mood == AshaMood.speaking) {
      return _speakingFrames[_speechFrameIndex % _speakingFrames.length];
    }

    if (!reduceMotion && mood == AshaMood.listening) {
      return _listeningFrames[_speechFrameIndex % _listeningFrames.length];
    }

    if (!reduceMotion &&
        (mood == AshaMood.thinking || mood == AshaMood.askingQuestion)) {
      return _thinkingFrames[_speechFrameIndex % _thinkingFrames.length];
    }

    if (!reduceMotion && (mood == AshaMood.idle || mood == AshaMood.welcome)) {
      return _idleFrames[_speechFrameIndex % _idleFrames.length];
    }

    if (mood == AshaMood.celebrating || mood == AshaMood.milestoneCelebration) {
      return 'assets/asha_poses/asha_anim_hearts_jump.png';
    }
    if (mood == AshaMood.reassuring) {
      return 'assets/asha_poses/asha_anim_teddy.png';
    }
    if (mood == AshaMood.sadConcerned) {
      return 'assets/asha_poses/asha_anim_cry.png';
    }
    if (mood == AshaMood.encouraging) {
      return 'assets/asha_poses/asha_anim_wink_point.png';
    }

    return mood.assetPath;
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.of(context).disableAnimations;
    final mood = widget.controller.currentMood;
    final size = widget.size;

    return Semantics(
      label: 'Asha companion, ${mood.name}',
      button: widget.interactive,
      child: GestureDetector(
        onTap: _handleTap,
        onDoubleTap: _handleDoubleTap,
        behavior: HitTestBehavior.translucent,
        child: SizedBox(
          width: size,
          height: size,
          child: AnimatedBuilder(
            animation: Listenable.merge([_motionCtrl, _jumpCtrl, _burstCtrl]),
            builder: (context, _) {
              final t = reduceMotion ? 0.0 : _motionCtrl.value;
              final twoPi = math.pi * 2;
              final wave = math.sin(t * twoPi);

              double dy = -4.2 * wave;
              double angle = 0.035 * wave;
              double scaleX = 1.0 - 0.02 * wave;
              double scaleY = 1.0 + 0.032 * wave;
              double shadowScale = 1.0 - 0.06 * wave.abs();

              if (!reduceMotion && _jumpCtrl.isAnimating) {
                // Realistic crouch -> high parabolic arc -> cushioned landing
                final p = _jumpCtrl.value;
                if (p < 0.14) {
                  // Crouch anticipation
                  final c = p / 0.14;
                  dy = 6.0 * c;
                  scaleY = 1.0 - 0.10 * c;
                  scaleX = 1.0 + 0.08 * c;
                  shadowScale = 1.0 + 0.12 * c;
                } else if (p < 0.88) {
                  // Airborne parabolic jump arc
                  final air = (p - 0.14) / 0.74;
                  final arc = math.sin(air * math.pi);
                  dy = -size * 0.22 * arc;
                  scaleY = 1.0 + 0.06 * arc;
                  scaleX = 1.0 - 0.04 * arc;
                  angle = 0.06 * math.sin(air * twoPi);
                  shadowScale = (1.0 - 0.42 * arc).clamp(0.45, 1.0);
                } else {
                  // Cushioned landing squash & rebound
                  final land = (p - 0.88) / 0.12;
                  final squash = math.sin(land * math.pi);
                  dy = 4.0 * squash;
                  scaleY = 1.0 - 0.08 * squash;
                  scaleX = 1.0 + 0.07 * squash;
                  shadowScale = 1.0 + 0.10 * squash;
                }
              } else {
                switch (mood) {
                  case AshaMood.idle:
                    break;
                  case AshaMood.waveHello:
                  case AshaMood.goodbye:
                    angle = 0.065 * math.sin(t * twoPi * 2);
                    dy = -4.2 * math.sin(t * twoPi * 2).abs();
                    break;
                  case AshaMood.happyJump:
                    dy = -11.0 * math.sin(t * twoPi * 2).abs();
                    scaleY = 1.0 + 0.05 * math.sin(t * twoPi * 2);
                    scaleX = 1.0 - 0.03 * math.sin(t * twoPi * 2);
                    shadowScale = 1.0 - 0.18 * math.sin(t * twoPi * 2).abs();
                    break;
                  case AshaMood.celebrating:
                  case AshaMood.milestoneCelebration:
                    dy = -9.5 * math.sin(t * twoPi * 3).abs();
                    angle = 0.055 * math.sin(t * twoPi * 3);
                    scaleY = 1.0 + 0.045 * math.sin(t * twoPi * 3);
                    shadowScale = 1.0 - 0.16 * math.sin(t * twoPi * 3).abs();
                    break;
                  case AshaMood.listening:
                    angle = 0.045 * math.sin(t * twoPi * 2);
                    dy = -2.8 * math.sin(t * twoPi * 2).abs();
                    break;
                  case AshaMood.thinking:
                  case AshaMood.askingQuestion:
                    dy = -4.0 * wave;
                    angle = 0.038 * math.sin(t * twoPi);
                    break;
                  case AshaMood.speaking:
                  case AshaMood.welcome:
                    // Energetic conversational head nod & syllable bounce
                    dy = -3.8 * math.sin(t * twoPi * 4).abs();
                    angle = 0.04 * math.sin(t * twoPi * 3);
                    scaleY = 1.0 + 0.035 * math.sin(t * twoPi * 4);
                    scaleX = 1.0 - 0.018 * math.sin(t * twoPi * 4);
                    break;
                  case AshaMood.encouraging:
                  case AshaMood.pointToProgress:
                  case AshaMood.showingReminder:
                    dy = -4.5 * math.sin(t * twoPi * 2).abs();
                    angle = 0.035 * math.sin(t * twoPi * 2);
                    break;
                  case AshaMood.blowingKiss:
                    dy = -3.5 * math.sin(t * twoPi * 2).abs();
                    angle = 0.05 * math.sin(t * twoPi);
                    scaleY = 1.0 + 0.03 * math.sin(t * twoPi * 2);
                    break;
                  case AshaMood.surprised:
                    dy = -6.0 * math.sin(t * twoPi * 3).abs();
                    scaleY = 1.0 + 0.045 * math.sin(t * twoPi * 3).abs();
                    scaleX = 1.0 - 0.02 * math.sin(t * twoPi * 3).abs();
                    break;
                  case AshaMood.reassuring:
                  case AshaMood.sadConcerned:
                    dy = -1.6 * wave;
                    angle = 0.025 * wave;
                    scaleY = 1.0 + 0.015 * wave;
                    break;
                }
              }

              final assetPath = _activeAssetPath(mood, reduceMotion);
              final isFastSequence =
                  !reduceMotion &&
                  (_jumpCtrl.isAnimating || mood == AshaMood.speaking);

              return Stack(
                alignment: Alignment.center,
                clipBehavior: Clip.none,
                children: [
                  if (mood == AshaMood.listening && !reduceMotion)
                    _ListeningRing(progress: t, size: size * 0.92),

                  // Soft dynamic ground shadow that shrinks as Asha jumps
                  Positioned(
                    bottom: size * 0.02,
                    child: Transform.scale(
                      scale: shadowScale,
                      child: Container(
                        width: size * 0.44,
                        height: size * 0.075,
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(99),
                        ),
                      ),
                    ),
                  ),

                  Transform.translate(
                    offset: Offset(0, dy),
                    child: Transform.rotate(
                      angle: angle,
                      alignment: Alignment.bottomCenter,
                      child: Transform(
                        alignment: Alignment.bottomCenter,
                        transform: Matrix4.diagonal3Values(scaleX, scaleY, 1.0),
                        child: isFastSequence
                            ? Image.asset(
                                assetPath,
                                width: size,
                                height: size,
                                fit: BoxFit.contain,
                                gaplessPlayback: true,
                              )
                            : AnimatedSwitcher(
                                duration: reduceMotion
                                    ? Duration.zero
                                    : const Duration(milliseconds: 200),
                                switchInCurve: Curves.easeOutBack,
                                switchOutCurve: Curves.easeIn,
                                transitionBuilder: (child, anim) =>
                                    FadeTransition(
                                      opacity: anim,
                                      child: ScaleTransition(
                                        scale: Tween<double>(
                                          begin: 0.94,
                                          end: 1.0,
                                        ).animate(anim),
                                        child: child,
                                      ),
                                    ),
                                child: Image.asset(
                                  assetPath,
                                  key: ValueKey(assetPath),
                                  width: size,
                                  height: size,
                                  fit: BoxFit.contain,
                                  gaplessPlayback: true,
                                ),
                              ),
                      ),
                    ),
                  ),

                  // Playful sparkle / heart burst on tap & celebration
                  if (!reduceMotion && _burstCtrl.isAnimating)
                    _ReactionBurst(
                      progress: _burstCtrl.value,
                      size: size,
                      hearts: _isHeartBurst,
                    ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _ListeningRing extends StatelessWidget {
  const _ListeningRing({required this.progress, required this.size});
  final double progress;
  final double size;

  @override
  Widget build(BuildContext context) {
    final scale = 0.84 + 0.24 * progress;
    final opacity = (1.0 - progress).clamp(0.0, 0.4);
    return Transform.scale(
      scale: scale,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(
            color: DigiMamaColors.mintTop.withValues(alpha: opacity),
            width: 3,
          ),
          color: DigiMamaColors.mintTop.withValues(alpha: opacity * 0.16),
        ),
      ),
    );
  }
}

/// Floating sparkles or hearts that radiate outward when Asha is tapped.
class _ReactionBurst extends StatelessWidget {
  const _ReactionBurst({
    required this.progress,
    required this.size,
    required this.hearts,
  });

  final double progress;
  final double size;
  final bool hearts;

  @override
  Widget build(BuildContext context) {
    final opacity = (1.0 - progress).clamp(0.0, 1.0);
    final radius = size * (0.28 + 0.34 * Curves.easeOut.transform(progress));
    const angles = [-2.4, -1.8, -1.3, -0.7, -0.2];

    return IgnorePointer(
      child: SizedBox(
        width: size,
        height: size,
        child: Stack(
          alignment: Alignment.center,
          clipBehavior: Clip.none,
          children: [
            for (var i = 0; i < angles.length; i++)
              Transform.translate(
                offset: Offset(
                  math.cos(angles[i]) * radius,
                  math.sin(angles[i]) * radius - progress * 16,
                ),
                child: Opacity(
                  opacity: opacity,
                  child: Icon(
                    hearts ? Icons.favorite_rounded : Icons.auto_awesome,
                    size: (size * 0.095).clamp(12.0, 22.0) * (1 - progress * 0.3),
                    color: hearts
                        ? const Color(0xFFFF4D8D)
                        : (i.isEven
                              ? const Color(0xFFFFD166)
                              : DigiMamaColors.mintTop),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
