import 'dart:async';
import 'dart:math' as math;
import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/localization/app_localizations.dart';
import '../../core/theme/digimama_colors.dart';
import '../../core/theme/digimama_typography.dart';
import '../../core/voice/voice_engine.dart';
import '../../shared/providers/app_providers.dart';
import 'asha_controller.dart';
import 'asha_engine.dart';
import 'asha_mascot.dart';
import '../sos/sos_screen.dart';
import '../../core/localization/tr.dart';

/// Where the live call is in its turn-taking loop.
enum LiveCallPhase { connecting, listening, thinking, speaking, muted, ended }

/// Full-screen, hands-free live video call with Asha.
///
/// The mother sees herself (front or back camera) with Asha as the caller in
/// a floating tile. Asha greets her, listens, answers out loud and listens
/// again, like a phone call. She can interrupt Asha, mute, flip or turn off
/// the camera, or tap a topic. Danger signs surface a one-tap way to reach
/// her care team.
///
/// Asha's answers come from the offline companion engine: she hears the
/// mother but does not interpret the camera picture.
class AshaLiveCallScreen extends ConsumerStatefulWidget {
  const AshaLiveCallScreen({super.key, this.enableCamera = true});

  /// Tests and devices without a camera can turn the preview off.
  final bool enableCamera;

  @override
  ConsumerState<AshaLiveCallScreen> createState() => _AshaLiveCallScreenState();
}

class _AshaLiveCallScreenState extends ConsumerState<AshaLiveCallScreen>
    with SingleTickerProviderStateMixin {
  late final VoiceEngineAdapter _voice;
  late final AshaController _asha;
  late final AnimationController _pulse;

  CameraController? _camera;
  List<CameraDescription> _cameras = const [];
  bool _cameraOn = true;
  String? _cameraNote;

  LiveCallPhase _phase = LiveCallPhase.connecting;
  bool _muted = false;
  bool _micUnavailable = false;
  String _userCaption = '';
  String _ashaCaption = '';
  bool _urgent = false;

  final Stopwatch _clock = Stopwatch();
  Timer? _clockTimer;
  int _turn = 0; // guards async callbacks from stale turns
  int _quickEmptyStops = 0; // mic sessions that ended at once, unheard
  DateTime _listenStarted = DateTime.now();

  @override
  void initState() {
    super.initState();
    _voice = ref.read(voiceEngineProvider);
    _asha = AshaController(defaultMood: AshaMood.welcome)..welcome();
    _pulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat();
    _clock.start();
    _clockTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
    if (widget.enableCamera) {
      _startCamera();
    } else {
      _cameraOn = false;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) => _greet());
  }

  @override
  void dispose() {
    _turn++;
    _clockTimer?.cancel();
    _voice.stopListening();
    _voice.stopSpeaking();
    _camera?.dispose();
    _pulse.dispose();
    _asha.dispose();
    super.dispose();
  }

  // ---------------------------------------------------------------- camera

  Future<void> _startCamera({CameraDescription? use}) async {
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
      final controller = CameraController(
        description,
        ResolutionPreset.medium,
        enableAudio: false, // the microphone is used for talking to Asha
      );
      await controller.initialize();
      if (!mounted || !_cameraOn) {
        await controller.dispose();
        return;
      }
      setState(() {
        _camera = controller;
        _cameraNote = null;
      });
      await old?.dispose();
    } catch (_) {
      if (mounted) {
        setState(() => _cameraNote = tr('Camera is off or not allowed.'));
      }
    }
  }

  Future<void> _flipCamera() async {
    final current = _camera?.description;
    if (_cameras.length < 2 || current == null) return;
    final next = _cameras.firstWhere(
      (c) => c.lensDirection != current.lensDirection,
      orElse: () => _cameras.first,
    );
    await _startCamera(use: next);
  }

  Future<void> _toggleCamera() async {
    if (_cameraOn) {
      final old = _camera;
      setState(() {
        _cameraOn = false;
        _camera = null;
      });
      await old?.dispose();
    } else {
      setState(() => _cameraOn = true);
      if (widget.enableCamera) await _startCamera();
    }
  }

  // ------------------------------------------------------------ voice loop

  Future<void> _greet() async {
    final name = ref.read(userProfileProvider).preferredName.trim();
    final who = name.isEmpty ? 'Mama' : name;
    final greeting = switch (ref.read(appLanguageProvider)) {
      AppLanguage.en =>
        'Hi $who, I\'m here with you. How are you and the baby feeling today?',
      AppLanguage.sw =>
        'Habari $who, niko hapa nawe. Wewe na mtoto mnajisikiaje leo?',
      AppLanguage.lg =>
        'Oli otya $who, ndi wano naawe. Ggwe n\'omwana muwulira mutya leero?',
    };
    await _say(greeting, mood: _asha.waveHello);
  }

  Future<void> _say(String text, {void Function()? mood}) async {
    final turn = ++_turn;
    await _voice.stopListening();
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
        // Silence: keep the line open and listen again.
        if (!mounted || turn != _turn) return;
        if (_userCaption.trim().isNotEmpty) {
          _quickEmptyStops = 0;
          _handleUtterance(_userCaption);
          return;
        }
        // A session that ends almost at once means the mic is failing
        // (e.g. permission denied); stop retrying after a few.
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
    final lower = words.toLowerCase();
    await _say(
      reply.text,
      mood: reply.isUrgent
          ? _asha.reassure
          : (lower.contains('pain') || lower.contains('tired'))
          ? _asha.showConcern
          : (lower.contains('baby') || lower.contains('week'))
          ? _asha.pointToProgress
          : _asha.encourage,
    );
  }

  /// Tap Asha (or "Interrupt") while she talks: stop and listen.
  Future<void> _interrupt() async {
    if (_phase != LiveCallPhase.speaking) {
      _asha.happyJump();
      return;
    }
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
    } else if (_phase == LiveCallPhase.muted) {
      _listen();
    }
  }

  /// Hang up immediately; voice shutdown finishes in the background
  /// (dispose also stops it).
  void _endCall() {
    if (_phase == LiveCallPhase.ended) return;
    _turn++;
    setState(() => _phase = LiveCallPhase.ended);
    _clock.stop();
    unawaited(_voice.stopListening());
    unawaited(_voice.stopSpeaking());
    Navigator.of(context).maybePop();
  }

  /// Emergency help stays one tap away during the call.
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
    LiveCallPhase.listening =>
      _micUnavailable ? tr('Mic unavailable · tap a topic') : tr('Listening…'),
    LiveCallPhase.thinking => tr('Asha is thinking…'),
    LiveCallPhase.speaking => tr('Asha is speaking · tap her to interrupt'),
    LiveCallPhase.muted => tr('You are muted'),
    LiveCallPhase.ended => tr('Call ended'),
  };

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
          _buildCameraLayer(),
          // Legibility gradients top & bottom
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0x99000000),
                  Color(0x00000000),
                  Color(0x00000000),
                  Color(0xCC000000),
                ],
                stops: [0.0, 0.22, 0.5, 1.0],
              ),
            ),
          ),
          SafeArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildTopBar(),
                const SizedBox(height: 10),
                Align(
                  alignment: Alignment.centerRight,
                  child: Padding(
                    padding: const EdgeInsets.only(right: 14),
                    child: _buildAshaTile(),
                  ),
                ),
                const Spacer(),
                _buildCaptions(),
                if (_micUnavailable) ...[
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

  Widget _buildCameraLayer() {
    final camera = _camera;
    if (_cameraOn && camera != null && camera.value.isInitialized) {
      final size = camera.value.previewSize;
      return ClipRect(
        child: FittedBox(
          fit: BoxFit.cover,
          child: SizedBox(
            // previewSize is landscape; swap for portrait phones.
            width: size == null ? 1 : math.min(size.width, size.height),
            height: size == null ? 1 : math.max(size.width, size.height),
            child: CameraPreview(camera),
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
              size: 40,
            ),
            const SizedBox(height: 8),
            Text(
              _cameraOn ? (_cameraNote ?? tr('Starting camera…')) : tr('Camera off'),
              style: DigiMamaTypography.caption(
                color: Colors.white.withValues(alpha: 0.75),
              ),
            ),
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

  Widget _buildAshaTile() {
    final active =
        _phase == LiveCallPhase.speaking || _phase == LiveCallPhase.listening;
    return Semantics(
      button: true,
      label: _phase == LiveCallPhase.speaking
          ? tr('Interrupt Asha')
          : tr('Asha on the call'),
      excludeSemantics: true,
      child: GestureDetector(
        onTap: _interrupt,
        child: AnimatedBuilder(
          animation: _pulse,
          builder: (context, child) {
            final glow = active ? 0.35 + 0.35 * _pulse.value : 0.2;
            return Container(
              width: 140,
              height: 184,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [DigiMamaColors.mintTop, DigiMamaColors.primaryTeal],
                ),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                  color: _phase == LiveCallPhase.speaking
                      ? Colors.white
                      : Colors.white.withValues(alpha: 0.5),
                  width: _phase == LiveCallPhase.speaking ? 3 : 1.5,
                ),
                boxShadow: [
                  BoxShadow(
                    color: DigiMamaColors.mintTop.withValues(alpha: glow),
                    blurRadius: 24,
                    spreadRadius: 2,
                  ),
                ],
              ),
              child: child,
            );
          },
          child: Stack(
            children: [
              Positioned.fill(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(6, 6, 6, 26),
                  // IgnorePointer: the mascot's own tap handler would otherwise win
                  // the gesture and block "tap to interrupt".
                  child: IgnorePointer(
                    child: AshaMascot(
                      controller: _asha,
                      size: 132,
                      interactive: false,
                    ),
                  ),
                ),
              ),
              Positioned(
                left: 0,
                right: 0,
                bottom: 6,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      tr('Asha'),
                      style: DigiMamaTypography.caption(
                        color: Colors.white,
                      ).copyWith(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(width: 6),
                    _VoiceBars(
                      animation: _pulse,
                      active: _phase == LiveCallPhase.speaking,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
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
            _CaptionBubble(speaker: tr('Asha'), text: _ashaCaption, light: true),
          ],
          if (_micUnavailable) ...[
            const SizedBox(height: 8),
            Text(
              tr('I can\'t hear you on this device. Tap a topic below and I\'ll answer.'),
              textAlign: TextAlign.center,
              style: DigiMamaTypography.caption(color: Colors.white70),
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
              highlight ? tr('SOS · get help') : tr('SOS'),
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
