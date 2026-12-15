import 'dart:async';
import 'package:flutter/foundation.dart';

/// All 15 expressive Asha poses + speaking state, mapped 1-to-1 to the
/// transparent 3D sprite pack in `assets/asha_poses/`.
enum AshaMood {
  idle('assets/asha_poses/asha_idle.png'),
  waveHello('assets/asha_poses/asha_wave_hello.png'),
  happyJump('assets/asha_poses/asha_happy_jump.png'),
  pointToProgress('assets/asha_poses/asha_point_progress.png'),
  listening('assets/asha_poses/asha_listening.png'),
  askingQuestion('assets/asha_poses/asha_asking_question.png'),
  thinking('assets/asha_poses/asha_thinking.png'),
  speaking('assets/asha_poses/asha_welcome.png'),
  celebrating('assets/asha_poses/asha_celebrating.png'),
  encouraging('assets/asha_poses/asha_encouraging.png'),
  showingReminder('assets/asha_poses/asha_showing_reminder.png'),
  milestoneCelebration('assets/asha_poses/asha_milestone_celebration.png'),
  reassuring('assets/asha_poses/asha_reassuring.png'),
  sadConcerned('assets/asha_poses/asha_sad_concerned.png'),
  welcome('assets/asha_poses/asha_welcome.png'),
  goodbye('assets/asha_poses/asha_goodbye.png'),
  surprised('assets/asha_poses/asha_surprised.png'),
  blowingKiss('assets/asha_poses/asha_blowing_kiss.png');

  const AshaMood(this.assetPath);
  final String assetPath;

  /// Backwards-compatible alias for `happyJump`.
  static const AshaMood happy = happyJump;
}

/// Interactive state machine controller (`AshaController`) supporting all 15
/// expressive Asha poses and standard Rive-compatible inputs (`isListening`,
/// `isSpeaking`, `isThinking`, `isHappy`, `celebrate()`).
class AshaController extends ChangeNotifier {
  AshaController({AshaMood defaultMood = AshaMood.idle})
      : _defaultMood = defaultMood;

  final AshaMood _defaultMood;
  bool _isListening = false;
  bool _isSpeaking = false;
  bool _isThinking = false;
  bool _isHappy = false;
  AshaMood? _transientMood;
  Timer? _transientTimer;

  bool get isListening => _isListening;
  bool get isSpeaking => _isSpeaking;
  bool get isThinking => _isThinking;
  bool get isHappy => _isHappy;

  AshaMood get currentMood {
    if (_transientMood == AshaMood.celebrating ||
        _transientMood == AshaMood.milestoneCelebration) {
      return _transientMood!;
    }
    // Preserve empathetic/urgent mood even while speaking so Asha never grins
    // during urgent or concerned guidance.
    if (_isSpeaking &&
        (_transientMood == AshaMood.reassuring ||
            _transientMood == AshaMood.sadConcerned)) {
      return _transientMood!;
    }
    if (_isSpeaking) return AshaMood.speaking;
    if (_isListening) return AshaMood.listening;
    if (_isThinking) return AshaMood.thinking;
    if (_transientMood != null) return _transientMood!;
    if (_isHappy) return AshaMood.happyJump;
    return _defaultMood;
  }

  set isListening(bool value) {
    if (_isListening == value) return;
    _isListening = value;
    if (value) {
      _isSpeaking = false;
      _isThinking = false;
    }
    notifyListeners();
  }

  set isSpeaking(bool value) {
    if (_isSpeaking == value) return;
    _isSpeaking = value;
    if (value) {
      _isListening = false;
      _isThinking = false;
    }
    notifyListeners();
  }

  set isThinking(bool value) {
    if (_isThinking == value) return;
    _isThinking = value;
    if (value) {
      _isListening = false;
      _isSpeaking = false;
    }
    notifyListeners();
  }

  set isHappy(bool value) {
    if (_isHappy == value) return;
    _isHappy = value;
    notifyListeners();
  }

  void celebrate({Duration duration = const Duration(milliseconds: 2200)}) {
    _setTransient(AshaMood.celebrating, duration);
  }

  void celebrateMilestone({
    Duration duration = const Duration(milliseconds: 2600),
  }) {
    _setTransient(AshaMood.milestoneCelebration, duration);
  }

  void waveHello({Duration duration = const Duration(milliseconds: 2200)}) {
    _setTransient(AshaMood.waveHello, duration);
  }

  void welcome({Duration duration = const Duration(milliseconds: 2200)}) {
    _setTransient(AshaMood.welcome, duration);
  }

  void happyJump({Duration duration = const Duration(milliseconds: 1800)}) {
    _setTransient(AshaMood.happyJump, duration);
  }

  void encourage({Duration duration = const Duration(milliseconds: 2200)}) {
    _setTransient(AshaMood.encouraging, duration);
  }

  void reassure({Duration duration = const Duration(milliseconds: 3000)}) {
    _setTransient(AshaMood.reassuring, duration);
  }

  void showConcern({Duration duration = const Duration(milliseconds: 2800)}) {
    _setTransient(AshaMood.sadConcerned, duration);
  }

  void askQuestion({Duration duration = const Duration(milliseconds: 2600)}) {
    _setTransient(AshaMood.askingQuestion, duration);
  }

  void showReminder({Duration duration = const Duration(milliseconds: 2600)}) {
    _setTransient(AshaMood.showingReminder, duration);
  }

  void pointToProgress({
    Duration duration = const Duration(milliseconds: 2600),
  }) {
    _setTransient(AshaMood.pointToProgress, duration);
  }

  void sayGoodbye({Duration duration = const Duration(milliseconds: 2000)}) {
    _setTransient(AshaMood.goodbye, duration);
  }

  void blowKiss({Duration duration = const Duration(milliseconds: 2200)}) {
    _setTransient(AshaMood.blowingKiss, duration);
  }

  void showSurprise({Duration duration = const Duration(milliseconds: 1800)}) {
    _setTransient(AshaMood.surprised, duration);
  }

  /// Applies a semantic mood returned by the AI companion service.
  void applyAiMood(AshaMood? mood) {
    if (mood == null) {
      welcome();
      return;
    }
    switch (mood) {
      case AshaMood.reassuring:
        reassure();
      case AshaMood.sadConcerned:
        showConcern();
      case AshaMood.encouraging:
        encourage();
      case AshaMood.celebrating:
        celebrate();
      case AshaMood.milestoneCelebration:
        celebrateMilestone();
      case AshaMood.happyJump:
        happyJump();
      case AshaMood.pointToProgress:
        pointToProgress();
      case AshaMood.askingQuestion:
        askQuestion();
      case AshaMood.showingReminder:
        showReminder();
      default:
        welcome();
    }
  }

  void resetToIdle() {
    _transientTimer?.cancel();
    _transientMood = null;
    _isListening = false;
    _isSpeaking = false;
    _isThinking = false;
    _isHappy = false;
    notifyListeners();
  }

  void _setTransient(AshaMood mood, Duration duration) {
    _transientTimer?.cancel();
    _transientMood = mood;
    notifyListeners();
    _transientTimer = Timer(duration, () {
      if (_transientMood == mood) {
        _transientMood = null;
        notifyListeners();
      }
    });
  }

  @override
  void dispose() {
    _transientTimer?.cancel();
    super.dispose();
  }
}
