import 'dart:async';
import 'dart:math' as math;
import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/localization/tr.dart';
import '../../core/theme/digimama_colors.dart';
import '../../core/theme/digimama_typography.dart';
import '../../core/voice/voice_engine.dart';
import '../../shared/providers/app_providers.dart';
import 'asha_controller.dart';
import 'asha_engine.dart';
import 'asha_living_sky_background.dart';
import '../sos/sos_screen.dart';

/// Where the live call is in its turn-taking loop.
enum LiveCallPhase { connecting, listening, thinking, speaking, muted, ended }

/// Full-screen, hands-free live video call with Asha.
///
/// - The mother speaks first as soon as the camera opens.
/// - Tap Asha's floating video tile to expand Asha to full screen (moving your
///   camera into the floating PiP tile); tap the PiP tile to swap back.
/// - Asha appears with close-up animated facial reactions over a dynamic,
///   time-of-day sky & drifting clouds background.
class AshaLiveCallScreen extends ConsumerStatefulWidget {
  const AshaLiveCallScreen({super.key, this.enableCamera = true});

  /// Tests and devices without a camera can turn the preview off.
  final bool enableCamera;

  @override
  ConsumerState<AshaLiveCallScreen> createState() => _AshaLiveCallScreenState();
}

class _AshaLiveCallScreenState extends ConsumerState<AshaLiveCallScreen>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  static const List<String> _speakingFaces = [
    'assets/asha_poses/asha_face_talk_1.png',
    'assets/asha_poses/asha_face_talk_4.png',
    'assets/asha_poses/asha_face_talk_5.png',
    'assets/asha_poses/asha_face_talk_2.png',
    'assets/asha_poses/asha_face_explain.png',
    'assets/asha_poses/asha_face_talk_6.png',
    'assets/asha_poses/asha_face_talk_3.png',
    'assets/asha_poses/asha_face_talk_8.png',
    'assets/asha_poses/asha_face_talk_7.png',
    'assets/asha_poses/asha_face_thumbs_up.png',
    'assets/asha_poses/asha_face_wink.png',
  ];

  static const List<String> _encouragingSpeakingFaces = [
    'assets/asha_poses/asha_face_encourage.png',
    'assets/asha_poses/asha_face_talk_4.png',
    'assets/asha_poses/asha_face_thumbs_up.png',
    'assets/asha_poses/asha_face_talk_6.png',
    'assets/asha_poses/asha_face_cheer.png',
    'assets/asha_poses/asha_face_wink.png',
  ];

  static const List<String> _celebratingSpeakingFaces = [
    'assets/asha_poses/asha_face_joy.png',
    'assets/asha_poses/asha_face_laugh.png',
    'assets/asha_poses/asha_face_celebrate.png',
    'assets/asha_poses/asha_face_cheer.png',
    'assets/asha_poses/asha_face_talk_8.png',
  ];

  static const List<String> _reassuringSpeakingFaces = [
    'assets/asha_poses/asha_face_concerned.png',
    'assets/asha_poses/asha_face_empathy.png',
    'assets/asha_poses/asha_face_reassure.png',
    'assets/asha_poses/asha_face_talk_5.png',
    'assets/asha_poses/asha_face_talk_1.png',
  ];

  static const List<String> _listeningFaces = [
    'assets/asha_poses/asha_face_listen_1.png',
    'assets/asha_poses/asha_face_idle.png',
    'assets/asha_poses/asha_face_listen_2.png',
    'assets/asha_poses/asha_face_listen_3.png',
  ];

  static const List<String> _thinkingFaces = [
    'assets/asha_poses/asha_face_thinking.png',
    'assets/asha_poses/asha_face_think_2.png',
  ];

  static const List<String> _allFaceAssets = [
    'assets/asha_poses/asha_face_idle.png',
    'assets/asha_poses/asha_face_wink.png',
    'assets/asha_poses/asha_face_talk_1.png',
    'assets/asha_poses/asha_face_surprised.png',
    'assets/asha_poses/asha_face_thinking.png',
    'assets/asha_poses/asha_face_talk_2.png',
    'assets/asha_poses/asha_face_calm.png',
    'assets/asha_poses/asha_face_talk_3.png',
    'assets/asha_poses/asha_face_kiss.png',
    'assets/asha_poses/asha_face_celebrate.png',
    'assets/asha_poses/asha_face_concerned.png',
    'assets/asha_poses/asha_face_wave.png',
    'assets/asha_poses/asha_face_talk_4.png',
    'assets/asha_poses/asha_face_talk_5.png',
    'assets/asha_poses/asha_face_listen_1.png',
    'assets/asha_poses/asha_face_blink.png',
    'assets/asha_poses/asha_face_thumbs_up.png',
    'assets/asha_poses/asha_face_think_2.png',
    'assets/asha_poses/asha_face_reassure.png',
    'assets/asha_poses/asha_face_joy.png',
    'assets/asha_poses/asha_face_listen_2.png',
    'assets/asha_poses/asha_face_explain.png',
    'assets/asha_poses/asha_face_laugh.png',
    'assets/asha_poses/asha_face_talk_6.png',
    'assets/asha_poses/asha_face_listen_3.png',
    'assets/asha_poses/asha_face_talk_7.png',
    'assets/asha_poses/asha_face_encourage.png',
    'assets/asha_poses/asha_face_cheer.png',
    'assets/asha_poses/asha_face_talk_8.png',
    'assets/asha_poses/asha_face_empathy.png',
  ];

  late final VoiceEngineAdapter _voice;
  late final AshaController _asha;
  late final AnimationController _pulse;

  CameraController? _camera;
  List<CameraDescription> _cameras = const [];
  bool _cameraOn = true;
  bool _startingCamera = false;
  String? _cameraNote;

  /// When true, Asha fills the full screen and the user's camera moves to PiP.
  bool _ashaFullScreen = false;

  LiveCallPhase _phase = LiveCallPhase.connecting;
  bool _muted = false;
  bool _micUnavailable = false;
  String _userCaption = '';
  String _ashaCaption = '';
  bool _urgent = false;

  final Stopwatch _clock = Stopwatch();
  Timer? _clockTimer;
  Timer? _faceTimer;
  int _faceFrame = 0;
  bool _precachedFaces = false;
  int _turn = 0; // guards async callbacks from stale turns
  int _quickEmptyStops = 0;
  DateTime _listenStarted = DateTime.now();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _voice = ref.read(voiceEngineProvider);
    _asha = AshaController(defaultMood: AshaMood.listening)..isListening = true;
    _pulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    )..repeat();
    _clock.start();
    _clockTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
    _faceTimer = Timer.periodic(const Duration(milliseconds: 175), (_) {
      if (!mounted) return;
      if (_phase == LiveCallPhase.speaking ||
          _phase == LiveCallPhase.listening ||
          _phase == LiveCallPhase.thinking ||
          _phase == LiveCallPhase.connecting) {
        setState(() => _faceFrame++);
      }
    });
    if (!widget.enableCamera) {
      _cameraOn = false;
    }
    // Sequence camera setup first so Android doesn't collide CAMERA + RECORD_AUDIO,
    // wait briefly for Android's audio/camera HAL to settle, then start listening
    // so the mother speaks first!
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (widget.enableCamera) {
        await _startCamera();
        await Future<void>.delayed(const Duration(milliseconds: 350));
      }
      if (mounted && _phase != LiveCallPhase.ended) {
        await _listen();
      }
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_precachedFaces) {
      _precachedFaces = true;
      for (final asset in _allFaceAssets) {
        precacheImage(AssetImage(asset), context);
      }
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!widget.enableCamera || !_cameraOn) return;
    // Only release camera on actual backgrounding (paused), NOT on inactive
    // (which fires during Android's Microphone permission popup!).
    if (state == AppLifecycleState.paused) {
      final old = _camera;
      _camera = null;
      old?.dispose();
    } else if (state == AppLifecycleState.resumed &&
        _camera == null &&
        !_startingCamera) {
      unawaited(_startCamera());
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _turn++;
    _clockTimer?.cancel();
    _faceTimer?.cancel();
    _voice.stopListening();
    _voice.stopSpeaking();
    _camera?.dispose();
    _pulse.dispose();
    _asha.dispose();
    super.dispose();
  }

  // ---------------------------------------------------------------- camera

  Future<void> _startCamera({CameraDescription? use}) async {
    if (_startingCamera) return;
    _startingCamera = true;
    try {
      if (_cameras.isEmpty) _cameras = await availableCameras();
      if (!mounted || !_cameraOn) return;
      if (_cameras.isEmpty) {
        setState(() => _cameraNote = tr('No camera found on this device.'));
        return;
      }
      final description =
          use ??
          _cameras.firstWhere(
            (c) => c.lensDirection == CameraLensDirection.front,
            orElse: () => _cameras.first,
          );
      final old = _camera;
      if (old != null) {
        // Detach the old CameraPreview from the widget tree BEFORE disposing it,
        // and release Android's Camera2 HAL before opening the next lens so
        // switching front <-> back never crashes or deadlocks the screen.
        if (mounted) {
          setState(() {
            _camera = null;
            _cameraNote = tr('Switching camera…');
          });
        } else {
          _camera = null;
        }
        try {
          await old.dispose();
        } catch (_) {}
        await Future<void>.delayed(const Duration(milliseconds: 100));
        if (!mounted || !_cameraOn) return;
      }

      final controller = CameraController(
        description,
        ResolutionPreset.medium,
        enableAudio: false,
      );
      await controller.initialize();
      if (!mounted || !_cameraOn) {
        try {
          await controller.dispose();
        } catch (_) {}
        return;
      }
      setState(() {
        _camera = controller;
        _cameraNote = null;
      });
    } catch (_) {
      if (mounted) {
        setState(() => _cameraNote = tr('Camera is off or not allowed.'));
      }
    } finally {
      _startingCamera = false;
    }
  }

  Future<void> _flipCamera() async {
    if (_startingCamera || !_cameraOn) return;
    final current = _camera?.description;
    if (_cameras.length < 2 || current == null) return;
    final next = _cameras.firstWhere(
      (c) => c.lensDirection != current.lensDirection,
      orElse: () => _cameras.first,
    );
    await _startCamera(use: next);
  }

  Future<void> _toggleCamera() async {
    if (_startingCamera) return;
    if (_cameraOn) {
      final old = _camera;
      setState(() {
        _cameraOn = false;
        _camera = null;
      });
      try {
        await old?.dispose();
      } catch (_) {}
    } else {
      setState(() => _cameraOn = true);
      if (widget.enableCamera) await _startCamera();
    }
  }

  void _toggleFullScreenSwap() {
    setState(() => _ashaFullScreen = !_ashaFullScreen);
  }

  // ------------------------------------------------------------ voice loop

  Future<void> _say(String text, {void Function()? mood}) async {
    final turn = ++_turn;
    await _voice.stopListening();
    await Future<void>.delayed(const Duration(milliseconds: 200));
    if (!mounted || turn != _turn) return;
    mood?.call();
    _asha.isSpeaking = true;
    setState(() {
      _phase = LiveCallPhase.speaking;
      _ashaCaption = text;
    });
    final language = ref.read(appLanguageProvider);
    await _voice.speak(text, language);
    if (!mounted || turn != _turn) return;
    _asha.isSpeaking = false;
    _listen();
  }

  Future<void> _listen() async {
    if (!mounted || _phase == LiveCallPhase.ended) return;
    if (_muted) {
      setState(() => _phase = LiveCallPhase.muted);
      return;
    }
    final turn = ++_turn;
    _asha.isListening = true;
    _listenStarted = DateTime.now();
    setState(() {
      _phase = LiveCallPhase.listening;
      _micUnavailable = false;
      _userCaption = '';
    });
    final started = await _voice.startListening(
      language: ref.read(appLanguageProvider),
      onResult: (words, isFinal) {
        if (!mounted || turn != _turn) return;
        setState(() => _userCaption = words);
        if (isFinal && words.trim().isNotEmpty) _handleUtterance(words);
      },
      onError: (_) {
        if (!mounted || turn != _turn) return;
        setState(() => _micUnavailable = true);
      },
      onDone: () {
        if (!mounted || turn != _turn) return;
        if (_userCaption.trim().isNotEmpty) {
          _quickEmptyStops = 0;
          _handleUtterance(_userCaption);
          return;
        }
        final quick =
            DateTime.now().difference(_listenStarted) <
            const Duration(seconds: 1);
        _quickEmptyStops = quick ? _quickEmptyStops + 1 : 0;
        if (_quickEmptyStops >= 4) {
          _asha.isListening = false;
          setState(() => _micUnavailable = true);
          return;
        }
        Future.delayed(const Duration(milliseconds: 400), () {
          if (mounted && turn == _turn) _listen();
        });
      },
    );
    if (!started && mounted && turn == _turn) {
      _asha.isListening = false;
      setState(() => _micUnavailable = true);
    }
  }

  Future<void> _handleUtterance(
    String words, {
    String? presetReply,
    bool presetSuggestCare = false,
  }) async {
    final turn = ++_turn;
    await _voice.stopListening();
    await Future<void>.delayed(const Duration(milliseconds: 200));
    if (!mounted || turn != _turn) return;
    _asha.isListening = false;
    _asha.isThinking = true;
    setState(() {
      _phase = LiveCallPhase.thinking;
      _userCaption = words;
    });
    final reply = await ref
        .read(ashaChatProvider.notifier)
        .sendMessage(
          words,
          presetReply: presetReply,
          presetSuggestCare: presetSuggestCare,
        );
    if (!mounted || turn != _turn) return;
    _asha.isThinking = false;
    setState(() => _urgent = reply.isUrgent || reply.suggestCare);
    final aiMood = ref.read(ashaChatStatusProvider).lastMood;
    final lower = words.toLowerCase();
    await _say(
      reply.text,
      mood: reply.isUrgent
          ? _asha.reassure
          : aiMood != null
          ? () => _asha.applyAiMood(aiMood)
          : (lower.contains('pain') || lower.contains('tired'))
          ? _asha.showConcern
          : (lower.contains('baby') || lower.contains('week'))
          ? _asha.pointToProgress
          : _asha.encourage,
    );
  }

  Future<void> _interrupt() async {
    if (_phase != LiveCallPhase.speaking) return;
    final turn = ++_turn;
    await _voice.stopSpeaking();
    if (!mounted || turn != _turn) return;
    _asha.isSpeaking = false;
    _listen();
  }

  Future<void> _toggleMute() async {
    setState(() => _muted = !_muted);
    if (_muted) {
      final turn = ++_turn;
      await _voice.stopListening();
      if (!mounted || turn != _turn) return;
      _asha.isListening = false;
      if (_phase == LiveCallPhase.listening) {
        setState(() => _phase = LiveCallPhase.muted);
      }
    } else if (_phase == LiveCallPhase.muted || _micUnavailable) {
      _quickEmptyStops = 0;
      _listen();
    }
  }

  void _endCall() {
    if (_phase == LiveCallPhase.ended) return;
    _turn++;
    setState(() => _phase = LiveCallPhase.ended);
    _clock.stop();
    unawaited(_voice.stopListening());
    unawaited(_voice.stopSpeaking());
    Navigator.of(context).maybePop();
  }

  Future<void> _openSos() async {
    _turn++;
    await _voice.stopListening();
    await _voice.stopSpeaking();
    if (!mounted) return;
    _asha.isListening = false;
    _asha.isSpeaking = false;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        settings: const RouteSettings(name: '/sos'),
        builder: (ctx) => SosScreen(onBack: () => Navigator.of(ctx).pop()),
      ),
    );
    if (mounted && _phase != LiveCallPhase.ended) _listen();
  }

  // -------------------------------------------------------------------- UI

  String get _elapsed {
    final s = _clock.elapsed.inSeconds;
    return '${(s ~/ 60).toString().padLeft(2, '0')}:'
        '${(s % 60).toString().padLeft(2, '0')}';
  }

  String get _statusText => switch (_phase) {
    LiveCallPhase.connecting => tr('Connecting…'),
    LiveCallPhase.listening => _micUnavailable
        ? tr('Mic unavailable · tap a topic')
        : tr('Go ahead, speak to Asha…'),
    LiveCallPhase.thinking => tr('Asha is thinking…'),
    LiveCallPhase.speaking => tr('Asha is speaking'),
    LiveCallPhase.muted => tr('You are muted'),
    LiveCallPhase.ended => tr('Call ended'),
  };

  /// Selects the live close-up facial reaction sprite matching Asha's phase & mood.
  String _currentFaceAsset() {
    final mood = _asha.currentMood;
    if (_phase == LiveCallPhase.connecting) {
      return 'assets/asha_poses/asha_face_wave.png';
    }
    if (_phase == LiveCallPhase.thinking) {
      return _thinkingFaces[(_faceFrame ~/ 4) % _thinkingFaces.length];
    }
    if (_phase == LiveCallPhase.speaking) {
      if (_urgent ||
          mood == AshaMood.reassuring ||
          mood == AshaMood.sadConcerned) {
        return _reassuringSpeakingFaces[_faceFrame %
            _reassuringSpeakingFaces.length];
      }
      if (mood == AshaMood.celebrating ||
          mood == AshaMood.milestoneCelebration ||
          mood == AshaMood.happyJump) {
        return _celebratingSpeakingFaces[_faceFrame %
            _celebratingSpeakingFaces.length];
      }
      if (mood == AshaMood.encouraging || mood == AshaMood.pointToProgress) {
        return _encouragingSpeakingFaces[_faceFrame %
            _encouragingSpeakingFaces.length];
      }
      return _speakingFaces[_faceFrame % _speakingFaces.length];
    }
    if (mood == AshaMood.sadConcerned || _urgent) {
      return (_faceFrame ~/ 8).isEven
          ? 'assets/asha_poses/asha_face_concerned.png'
          : 'assets/asha_poses/asha_face_empathy.png';
    }
    if (mood == AshaMood.celebrating || mood == AshaMood.happyJump) {
      return (_faceFrame ~/ 6).isEven
          ? 'assets/asha_poses/asha_face_joy.png'
          : 'assets/asha_poses/asha_face_cheer.png';
    }
    if (mood == AshaMood.encouraging) {
      return (_faceFrame ~/ 8).isEven
          ? 'assets/asha_poses/asha_face_thumbs_up.png'
          : 'assets/asha_poses/asha_face_encourage.png';
    }
    if (mood == AshaMood.blowingKiss) {
      return 'assets/asha_poses/asha_face_kiss.png';
    }
    // Brief friendly wave right when the call opens
    if (_faceFrame < 10) {
      return 'assets/asha_poses/asha_face_wave.png';
    }
    // Natural blink every ~3 seconds while listening attentively
    if (_faceFrame % 18 == 0) {
      return 'assets/asha_poses/asha_face_blink.png';
    }
    if (_faceFrame % 29 == 0) {
      return 'assets/asha_poses/asha_face_calm.png';
    }
    // Gentle attentive listening posture changes every ~2 seconds
    return _listeningFaces[(_faceFrame ~/ 12) % _listeningFaces.length];
  }

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(userProfileProvider);
    final metrics = ref.watch(pregnancyMetricsProvider);
    final language = ref.watch(appLanguageProvider);
    final topics = AshaCompanionEngine.promptOptions(
      profile: profile,
      language: language,
      pregnancyWeek: metrics.completedWeeks,
    ).take(5).toList();

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        fit: StackFit.expand,
        children: [
          // 1. Full-screen stage: either User Camera OR Asha over Dynamic Sky
          if (_ashaFullScreen)
            GestureDetector(
              onTap: _phase == LiveCallPhase.speaking ? _interrupt : null,
              child: _buildAshaVideoStage(fullScreen: true),
            )
          else
            _buildCameraLayer(),

          // Subtle legibility gradients top & bottom
          const IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Color(0x88000000),
                    Color(0x00000000),
                    Color(0x00000000),
                    Color(0xB8000000),
                  ],
                  stops: [0.0, 0.22, 0.55, 1.0],
                ),
              ),
            ),
          ),

          SafeArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildTopBar(),
                const SizedBox(height: 10),
                // 2. Floating PiP tile (tap to swap full-screen <-> PiP!)
                Align(
                  alignment: Alignment.centerRight,
                  child: Padding(
                    padding: const EdgeInsets.only(right: 14),
                    child: _buildPipTile(),
                  ),
                ),
                const Spacer(),
                _buildCaptions(),
                if (_micUnavailable || _phase == LiveCallPhase.muted) ...[
                  const SizedBox(height: 10),
                  _buildTopics(topics),
                ],
                const SizedBox(height: 14),
                _buildControls(),
                const SizedBox(height: 14),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Dynamic-background Asha video feed (used both in PiP tile and Full Screen).
  Widget _buildAshaVideoStage({required bool fullScreen}) {
    final faceAsset = _currentFaceAsset();
    return Stack(
      fit: StackFit.expand,
      children: [
        // Live time-of-day sky & drifting clouds behind Asha
        const AshaLivingSkyBackground(),
        // Animated close-up facial reaction
        AnimatedBuilder(
          animation: _pulse,
          builder: (context, child) {
            final wave = math.sin(_pulse.value * 2 * math.pi);
            final speakingBob = _phase == LiveCallPhase.speaking
                ? -4.5 * math.sin(_pulse.value * 4 * math.pi).abs()
                : -2.5 * wave;
            final scale = _phase == LiveCallPhase.speaking
                ? 1.0 + 0.025 * math.sin(_pulse.value * 4 * math.pi).abs()
                : 1.0 + 0.012 * wave;
            return Align(
              alignment: fullScreen
                  ? const Alignment(0, 0.12)
                  : Alignment.bottomCenter,
              child: Transform.translate(
                offset: Offset(0, speakingBob),
                child: Transform.scale(scale: scale, child: child),
              ),
            );
          },
          child: Image.asset(
            faceAsset,
            width: fullScreen ? 320 : 128,
            height: fullScreen ? 320 : 128,
            fit: BoxFit.contain,
            gaplessPlayback: true,
          ),
        ),
      ],
    );
  }

  Widget _buildPipTile() {
    final active =
        _phase == LiveCallPhase.speaking || _phase == LiveCallPhase.listening;
    return Semantics(
      button: true,
      label: _ashaFullScreen
          ? tr('Switch back to your camera')
          : tr('Tap to make Asha full screen'),
      excludeSemantics: true,
      child: GestureDetector(
        onTap: _toggleFullScreenSwap,
        child: AnimatedBuilder(
          animation: _pulse,
          builder: (context, child) {
            final glow = active ? 0.35 + 0.30 * _pulse.value : 0.18;
            return Container(
              width: 132,
              height: 176,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                  color: _phase == LiveCallPhase.speaking && !_ashaFullScreen
                      ? Colors.white
                      : Colors.white.withValues(alpha: 0.65),
                  width: _phase == LiveCallPhase.speaking && !_ashaFullScreen
                      ? 2.8
                      : 1.5,
                ),
                boxShadow: [
                  BoxShadow(
                    color: DigiMamaColors.mintTop.withValues(alpha: glow),
                    blurRadius: 22,
                    spreadRadius: 1,
                  ),
                ],
              ),
              clipBehavior: Clip.antiAlias,
              child: child,
            );
          },
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (_ashaFullScreen)
                _buildCameraLayer(compact: true)
              else
                _buildAshaVideoStage(fullScreen: false),
              // Subtle expand/swap icon top-right
              Positioned(
                top: 8,
                right: 8,
                child: Container(
                  padding: const EdgeInsets.all(5),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.38),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.open_in_full_rounded,
                    size: 13,
                    color: Colors.white,
                  ),
                ),
              ),
              // Bottom name + voice bars
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 5),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.transparent,
                        Colors.black.withValues(alpha: 0.6),
                      ],
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        _ashaFullScreen ? tr('You') : 'Asha',
                        style: DigiMamaTypography.caption(
                          color: Colors.white,
                        ).copyWith(fontWeight: FontWeight.w700, fontSize: 11.5),
                      ),
                      if (!_ashaFullScreen) ...[
                        const SizedBox(width: 6),
                        _VoiceBars(
                          animation: _pulse,
                          active: _phase == LiveCallPhase.speaking,
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCameraLayer({bool compact = false}) {
    final camera = _camera;
    if (_cameraOn &&
        camera != null &&
        camera.value.isInitialized &&
        !camera.value.hasError) {
      final size = camera.value.previewSize;
      return ClipRect(
        child: FittedBox(
          fit: BoxFit.cover,
          child: SizedBox(
            width: size == null ? 1 : math.min(size.width, size.height),
            height: size == null ? 1 : math.max(size.width, size.height),
            child: CameraPreview(camera, key: ValueKey(camera.cameraId)),
          ),
        ),
      );
    }
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF0E3B43), Color(0xFF123047), Color(0xFF0B1F2A)],
        ),
      ),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.videocam_off_rounded,
              color: Colors.white.withValues(alpha: 0.6),
              size: compact ? 26 : 40,
            ),
            if (!compact) ...[
              const SizedBox(height: 8),
              Text(
                _cameraOn
                    ? (_cameraNote ?? tr('Starting camera…'))
                    : tr('Camera off'),
                style: DigiMamaTypography.caption(
                  color: Colors.white.withValues(alpha: 0.75),
                ),
              ),
              if (_cameraOn && _cameraNote != null && widget.enableCamera) ...[
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: () {
                    setState(() => _cameraNote = null);
                    _startCamera();
                  },
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white,
                    side: BorderSide(
                      color: Colors.white.withValues(alpha: 0.5),
                    ),
                    shape: const StadiumBorder(),
                  ),
                  icon: const Icon(Icons.refresh_rounded, size: 16),
                  label: Text(tr('Retry camera')),
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildTopBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: const Color(0xFFEF4444),
              borderRadius: BorderRadius.circular(99),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.circle, size: 8, color: Colors.white),
                const SizedBox(width: 6),
                Text(
                  'LIVE · $_elapsed',
                  style: DigiMamaTypography.caption(
                    color: Colors.white,
                  ).copyWith(fontWeight: FontWeight.w700, fontSize: 12),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              _statusText,
              style: DigiMamaTypography.caption(
                color: Colors.white,
              ).copyWith(fontWeight: FontWeight.w600),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: 10),
          _SosPill(highlight: _urgent, onTap: _openSos),
        ],
      ),
    );
  }

  Widget _buildCaptions() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_userCaption.isNotEmpty)
            Align(
              alignment: Alignment.centerRight,
              child: _CaptionBubble(
                speaker: tr('You'),
                text: _userCaption,
                light: false,
              ),
            ),
          if (_ashaCaption.isNotEmpty) ...[
            const SizedBox(height: 8),
            _CaptionBubble(speaker: 'Asha', text: _ashaCaption, light: true),
          ],
          if (_phase == LiveCallPhase.listening &&
              _userCaption.isEmpty &&
              _ashaCaption.isEmpty &&
              !_micUnavailable) ...[
            Text(
              tr('Speak to Asha…'),
              textAlign: TextAlign.center,
              style: DigiMamaTypography.caption(
                color: Colors.white.withValues(alpha: 0.85),
              ).copyWith(fontWeight: FontWeight.w600),
            ),
          ],
          if (_micUnavailable) ...[
            const SizedBox(height: 8),
            Text(
              tr(
                'Mic paused or unavailable. Tap Retry mic or pick a topic below.',
              ),
              textAlign: TextAlign.center,
              style: DigiMamaTypography.caption(color: Colors.white70),
            ),
            const SizedBox(height: 8),
            Center(
              child: OutlinedButton.icon(
                onPressed: () {
                  _quickEmptyStops = 0;
                  _muted = false;
                  _listen();
                },
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.white,
                  side: BorderSide(
                    color: Colors.white.withValues(alpha: 0.55),
                  ),
                  shape: const StadiumBorder(),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 6,
                  ),
                ),
                icon: const Icon(Icons.mic_rounded, size: 16),
                label: Text(tr('Retry mic')),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildTopics(List<AshaPromptOption> topics) {
    return SizedBox(
      height: 38,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: topics.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, i) {
          final t = topics[i];
          return Material(
            color: Colors.white.withValues(alpha: 0.18),
            shape: StadiumBorder(
              side: BorderSide(color: Colors.white.withValues(alpha: 0.35)),
            ),
            child: InkWell(
              customBorder: const StadiumBorder(),
              onTap: _phase == LiveCallPhase.ended
                  ? null
                  : () => _handleUtterance(
                      t.label,
                      presetReply: t.reply,
                      presetSuggestCare: t.suggestCare,
                    ),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: Center(
                  widthFactor: 1,
                  child: Text(
                    t.label,
                    style: DigiMamaTypography.caption(
                      color: Colors.white,
                    ).copyWith(fontWeight: FontWeight.w600),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildControls() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        _CallButton(
          label: _cameraOn ? tr('Turn camera off') : tr('Turn camera on'),
          icon: _cameraOn ? Icons.videocam_rounded : Icons.videocam_off_rounded,
          onTap: _toggleCamera,
        ),
        _CallButton(
          label: tr('Flip camera'),
          icon: Icons.cameraswitch_rounded,
          onTap: _cameras.length > 1 && _cameraOn ? _flipCamera : null,
        ),
        _CallButton(
          label: _muted ? tr('Unmute') : tr('Mute'),
          icon: _muted ? Icons.mic_off_rounded : Icons.mic_rounded,
          onTap: _toggleMute,
          highlighted: _muted,
        ),
        _CallButton(
          label: tr('End call'),
          icon: Icons.call_end_rounded,
          onTap: _endCall,
          danger: true,
        ),
      ],
    );
  }
}

class _CaptionBubble extends StatelessWidget {
  const _CaptionBubble({
    required this.speaker,
    required this.text,
    required this.light,
  });

  final String speaker;
  final String text;
  final bool light;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(maxWidth: 340),
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
      decoration: BoxDecoration(
        color: light
            ? Colors.white.withValues(alpha: 0.92)
            : Colors.black.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            speaker.toUpperCase(),
            style: DigiMamaTypography.overline(
              color: light ? DigiMamaColors.primaryTeal : Colors.white70,
            ).copyWith(fontSize: 10),
          ),
          const SizedBox(height: 2),
          Text(
            text,
            maxLines: 4,
            overflow: TextOverflow.ellipsis,
            style: DigiMamaTypography.bodyMedium(
              color: light ? DigiMamaColors.textHeading : Colors.white,
            ),
          ),
        ],
      ),
    );
  }
}

class _CallButton extends StatelessWidget {
  const _CallButton({
    required this.label,
    required this.icon,
    required this.onTap,
    this.danger = false,
    this.highlighted = false,
  });

  final String label;
  final IconData icon;
  final VoidCallback? onTap;
  final bool danger;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    final size = danger ? 66.0 : 54.0;
    final bg = danger
        ? const Color(0xFFEF4444)
        : highlighted
        ? Colors.white
        : Colors.white.withValues(alpha: 0.2);
    final fg = highlighted && !danger
        ? DigiMamaColors.textHeading
        : Colors.white;
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: Opacity(
        opacity: onTap == null ? 0.4 : 1,
        child: Material(
          color: bg,
          shape: const CircleBorder(),
          child: InkWell(
            onTap: onTap,
            customBorder: const CircleBorder(),
            child: SizedBox(
              width: size,
              height: size,
              child: Icon(icon, color: fg, size: danger ? 30 : 24),
            ),
          ),
        ),
      ),
    );
  }
}

/// Small animated equaliser shown while Asha talks.
class _VoiceBars extends StatelessWidget {
  const _VoiceBars({required this.animation, required this.active});

  final Animation<double> animation;
  final bool active;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: animation,
      builder: (context, _) {
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: List.generate(4, (i) {
            final phase = animation.value * 2 * math.pi + i * 1.3;
            final h = active ? 4 + 8 * (0.5 + 0.5 * math.sin(phase)) : 3.0;
            return Container(
              width: 3,
              height: h,
              margin: const EdgeInsets.symmetric(horizontal: 1),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(2),
              ),
            );
          }),
        );
      },
    );
  }
}

class _SosPill extends StatelessWidget {
  const _SosPill({required this.highlight, required this.onTap});

  final bool highlight;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: tr('SOS Emergency'),
      excludeSemantics: true,
      child: Material(
        color: highlight
            ? const Color(0xFFEF4444)
            : Colors.white.withValues(alpha: 0.2),
        shape: StadiumBorder(
          side: BorderSide(
            color: highlight ? Colors.white : const Color(0xFFEF4444),
            width: 1.5,
          ),
        ),
        child: InkWell(
          onTap: onTap,
          customBorder: const StadiumBorder(),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            child: Text(
              highlight ? tr('SOS · get help') : 'SOS',
              style: DigiMamaTypography.caption(
                color: Colors.white,
              ).copyWith(fontWeight: FontWeight.w800, letterSpacing: 0.4),
            ),
          ),
        ),
      ),
    );
  }
}
