import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/design_system/digimama_widgets.dart';
import '../../core/theme/digimama_colors.dart';
import '../../core/theme/digimama_theme.dart';
import '../../core/theme/digimama_typography.dart';
import '../../core/voice/voice_engine.dart';
import '../../shared/providers/app_providers.dart';
import 'asha_controller.dart';
import 'asha_engine.dart';
import 'asha_mascot.dart';
import 'asha_live_call_screen.dart';
import '../../core/localization/tr.dart';

/// Full-bleed Living World "Meet Asha" companion screen featuring a lush
/// painted green meadow environment, lively waving/jumping/asking Asha,
/// top dismiss & explore controls, and bottom +, chat, and stop/mic dock.
class AshaScreen extends ConsumerStatefulWidget {
  const AshaScreen({
    super.key,
    required this.onBack,
    required this.onOpenCare,
  });

  final VoidCallback onBack;
  final VoidCallback onOpenCare;

  @override
  ConsumerState<AshaScreen> createState() => _AshaScreenState();
}

class _AshaScreenState extends ConsumerState<AshaScreen>
    with SingleTickerProviderStateMixin {
  final _textController = TextEditingController();
  late final VoiceEngineAdapter _voiceEngine;
  late final AshaController _ashaController;
  late final AnimationController _ambientCtrl;

  Timer? _livelyTimer;
  int _livelyStep = 0;

  VoiceInteractionState _voiceState = VoiceInteractionState.idle;
  String? _speakingMessageId;
  String? _statusNote;
  bool _showChatBar = false;
  bool _showCaption = true;

  @override
  void initState() {
    super.initState();
    _voiceEngine = ref.read(voiceEngineProvider);
    _ashaController = AshaController(defaultMood: AshaMood.waveHello)
      ..waveHello();
    _ambientCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 12),
    )..repeat();

    // Autonomous lively motion loop: wave -> happy jump -> ask question
    _livelyTimer = Timer.periodic(const Duration(milliseconds: 3600), (_) {
      if (!mounted) return;
      if (_voiceState == VoiceInteractionState.listening ||
          _voiceState == VoiceInteractionState.processing ||
          _speakingMessageId != null) {
        return;
      }
      _livelyStep = (_livelyStep + 1) % 3;
      switch (_livelyStep) {
        case 0:
          _ashaController.waveHello();
        case 1:
          _ashaController.happyJump();
        default:
          _ashaController.askQuestion();
      }
    });
  }

  @override
  void dispose() {
    _livelyTimer?.cancel();
    _ambientCtrl.dispose();
    _textController.dispose();
    _ashaController.dispose();
    _voiceEngine.stopSpeaking();
    super.dispose();
  }

  Future<void> _send(
    String text, {
    String? presetReply,
    bool presetSuggestCare = false,
  }) async {
    final cleaned = text.trim();
    if (cleaned.isEmpty) return;
    _textController.clear();
    _ashaController.isThinking = true;
    setState(() {
      _voiceState = VoiceInteractionState.processing;
      _statusNote = null;
    });

    final reply = await ref.read(ashaChatProvider.notifier).sendMessage(
          cleaned,
          presetReply: presetReply,
          presetSuggestCare: presetSuggestCare,
        );

    if (!mounted) return;
    _ashaController.isThinking = false;
    final lower = cleaned.toLowerCase();
    if (reply.isUrgent) {
      _ashaController.reassure();
    } else if (lower.contains('pain') ||
        lower.contains('tired') ||
        lower.contains('sad')) {
      _ashaController.showConcern();
    } else if (lower.contains('growth') ||
        lower.contains('baby') ||
        lower.contains('week')) {
      _ashaController.pointToProgress();
    } else if (lower.contains('clinic') || lower.contains('visit')) {
      _ashaController.showReminder();
    } else {
      _ashaController.happyJump();
    }

    setState(() => _voiceState = VoiceInteractionState.completed);

    if (ref.read(userProfileProvider).spokenGuidanceEnabled) {
      await _toggleSpeak(reply.id, reply.text);
    }
  }

  Future<void> _toggleMic() async {
    final engine = ref.read(voiceEngineProvider);
    final language = ref.read(appLanguageProvider);
    if (_voiceState == VoiceInteractionState.listening) {
      await engine.stopListening();
      _ashaController.isListening = false;
      setState(() {
        _voiceState = VoiceInteractionState.idle;
        _statusNote = null;
      });
      return;
    }

    _ashaController.isListening = true;
    setState(() {
      _voiceState = VoiceInteractionState.listening;
      _statusNote = 'Listening (${language.nativeName})...';
    });

    final started = await engine.startListening(
      language: language,
      onResult: (words, isFinal) {
        if (!mounted) return;
        setState(() {
          _textController.text = words;
          _showChatBar = true;
          if (isFinal) {
            _ashaController.isListening = false;
            _voiceState = VoiceInteractionState.idle;
            _statusNote = null;
          }
        });
      },
      onError: (err) {
        if (!mounted) return;
        _ashaController.isListening = false;
        setState(() {
          _voiceState = VoiceInteractionState.micUnavailable;
          _statusNote = err;
        });
      },
    );

    if (!started && mounted) {
      _ashaController.isListening = false;
      setState(() => _voiceState = VoiceInteractionState.micUnavailable);
    }
  }

  Future<void> _toggleSpeak(String messageId, String text) async {
    final engine = ref.read(voiceEngineProvider);
    final language = ref.read(appLanguageProvider);
    if (_speakingMessageId == messageId) {
      await engine.stopSpeaking();
      _ashaController.isSpeaking = false;
      setState(() {
        _speakingMessageId = null;
        _voiceState = VoiceInteractionState.idle;
      });
      return;
    }
    _ashaController.isSpeaking = true;
    setState(() {
      _speakingMessageId = messageId;
      _voiceState = VoiceInteractionState.speaking;
    });
    await engine.speak(text, language);
    if (mounted && _speakingMessageId == messageId) {
      _ashaController.isSpeaking = false;
      setState(() {
        _speakingMessageId = null;
        _voiceState = VoiceInteractionState.idle;
      });
    }
  }

  /// Red button: Stop Asha speaking / stop listening, otherwise close the
  /// chat bar.
  Future<void> _handleRedAction() async {
    if (_speakingMessageId != null) {
      await _stopSpeaking();
      return;
    }
    if (_voiceState == VoiceInteractionState.listening) {
      await _voiceEngine.stopListening();
      _ashaController.isListening = false;
      setState(() {
        _voiceState = VoiceInteractionState.idle;
        _statusNote = null;
      });
      return;
    }
    if (_showChatBar) {
      setState(() => _showChatBar = false);
      return;
    }
    _ashaController.waveHello();
  }

  Future<void> _stopSpeaking() async {
    await _voiceEngine.stopSpeaking();
    _ashaController.isSpeaking = false;
    if (!mounted) return;
    setState(() {
      _speakingMessageId = null;
      _voiceState = VoiceInteractionState.idle;
    });
  }

  /// Video button: start a live, hands-free video call with Asha.
  Future<void> _openVideoCallSheet() async {
    if (_speakingMessageId != null) await _stopSpeaking();
    if (_voiceState == VoiceInteractionState.listening) {
      await _voiceEngine.stopListening();
      _ashaController.isListening = false;
      if (mounted) setState(() => _voiceState = VoiceInteractionState.idle);
    }
    if (!mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        settings: const RouteSettings(name: '/asha-live'),
        fullscreenDialog: true,
        builder: (_) => const AshaLiveCallScreen(),
      ),
    );
    if (mounted) _ashaController.waveHello();
  }

  void _openPromptsSheet() {
    final profile = ref.read(userProfileProvider);
    final language = ref.read(appLanguageProvider);
    final metrics = ref.read(pregnancyMetricsProvider);
    final prompts = AshaCompanionEngine.promptOptions(
      profile: profile,
      language: language,
      pregnancyWeek: metrics.completedWeeks,
    );

    showDigiMamaSheet(
      context: context,
      builder: (ctx) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(tr('Ask Asha'), style: DigiMamaTypography.cardTitle()),
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(),
                child: Text(tr('Close')),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ...prompts.map((option) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: InkWell(
                onTap: () {
                  Navigator.of(ctx).pop();
                  _send(
                    option.label,
                    presetReply: option.reply,
                    presetSuggestCare: option.suggestCare,
                  );
                },
                borderRadius: BorderRadius.circular(DigiMamaRadii.pill),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 14,
                  ),
                  decoration: BoxDecoration(
                    color: Color(option.colorHex),
                    borderRadius: BorderRadius.circular(DigiMamaRadii.pill),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        switch (option.iconKey) {
                          'pregnant' => Icons.pregnant_woman_rounded,
                          'apple' => Icons.eco_rounded,
                          'baby' => Icons.child_care_rounded,
                          _ => Icons.local_hospital_rounded,
                        },
                        size: 20,
                        color: DigiMamaColors.charcoal,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          option.label,
                          style: DigiMamaTypography.bodyMedium(
                            color: DigiMamaColors.charcoal,
                          ).copyWith(fontWeight: FontWeight.w600),
                        ),
                      ),
                      const Icon(
                        Icons.arrow_forward_rounded,
                        size: 18,
                        color: DigiMamaColors.charcoal,
                      ),
                    ],
                  ),
                ),
              ),
            );
          }),
        ],
      ),
    );
  }

  void _openHistorySheet() {
    final messages = ref.read(ashaChatProvider);
    showDigiMamaSheet(
      context: context,
      builder: (ctx) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(tr('Conversation'), style: DigiMamaTypography.cardTitle()),
              if (messages.isNotEmpty)
                TextButton(
                  onPressed: () {
                    ref.read(ashaChatProvider.notifier).clearChat();
                    Navigator.of(ctx).pop();
                  },
                  child: Text(tr('Clear')),
                ),
            ],
          ),
          const SizedBox(height: 8),
          if (messages.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 18),
              child: Text(
                tr('Tap + or the mic to start talking with Asha.'),
                textAlign: TextAlign.center,
                style: DigiMamaTypography.body(
                  color: DigiMamaColors.textSecondary,
                ),
              ),
            )
          else
            ...messages.reversed.take(10).map((msg) {
              final isAsha = msg.sender == 'asha';
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: isAsha
                        ? DigiMamaColors.lightMint
                        : DigiMamaColors.canvas,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isAsha ? tr('Asha') : tr('You'),
                        style: DigiMamaTypography.caption(
                          color: DigiMamaColors.primaryTeal,
                        ).copyWith(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 4),
                      Text(msg.text, style: DigiMamaTypography.body()),
                    ],
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final messages = ref.watch(ashaChatProvider);
    final profile = ref.watch(userProfileProvider);
    final lastAshaMsg =
        messages.where((m) => m.sender == 'asha').lastOrNull;
    final isListening = _voiceState == VoiceInteractionState.listening;
    final isSpeaking = _speakingMessageId != null;
    final reduceMotion = MediaQuery.of(context).disableAnimations;

    final liveSpeechText = _statusNote ??
        lastAshaMsg?.text ??
        tr('Hi {preferredName}! What would you like to talk about today?', {'preferredName': profile.preferredName});

    return Scaffold(
      backgroundColor: const Color(0xFF4CD6F6),
      body: Stack(
        fit: StackFit.expand,
        children: [
          // 1. Full-bleed Painted Green Meadow Environment
          AnimatedBuilder(
            animation: _ambientCtrl,
            builder: (context, _) {
              return CustomPaint(
                painter: _GreenMeadowPainter(
                  phase: reduceMotion ? 0 : _ambientCtrl.value * 2 * math.pi,
                ),
              );
            },
          ),

          // 2. Main Foreground Stage
          SafeArea(
            child: Column(
              children: [
                // Top Bar: Standard Back (top-left) · White Down-Arrow (toggles history/caption, does NOT close) · Explore Topics (top-right)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Semantics(
                        button: true,
                        label: tr('Back'),
                        child: InkWell(
                          onTap: widget.onBack,
                          customBorder: const CircleBorder(),
                          child: Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.24),
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.45),
                              ),
                            ),
                            child: const Icon(
                              Icons.chevron_left_rounded,
                              color: Colors.white,
                              size: 28,
                            ),
                          ),
                        ),
                      ),
                      Semantics(
                        button: true,
                        label: tr('Conversation drawer'),
                        child: InkWell(
                          onTap: () {
                            setState(() => _showCaption = !_showCaption);
                            _openHistorySheet();
                          },
                          customBorder: const CircleBorder(),
                          child: Container(
                            width: 44,
                            height: 44,
                            decoration: const BoxDecoration(
                              color: Colors.white,
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: Color(0x1F000000),
                                  blurRadius: 12,
                                  offset: Offset(0, 4),
                                ),
                              ],
                            ),
                            child: Icon(
                              _showCaption
                                  ? Icons.keyboard_arrow_down_rounded
                                  : Icons.keyboard_arrow_up_rounded,
                              color: const Color(0xFFE0524D),
                              size: 26,
                            ),
                          ),
                        ),
                      ),
                      Semantics(
                        button: true,
                        label: tr('Explore topics'),
                        child: IconButton(
                          onPressed: _openPromptsSheet,
                          icon: const Icon(
                            Icons.explore_outlined,
                            color: Colors.white,
                            size: 28,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // Subtle floating speech caption bubble above Asha
                if (_showCaption)
                Padding(
                  padding: const EdgeInsets.fromLTRB(22, 8, 22, 0),
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 240),
                    child: Container(
                      key: ValueKey(liveSpeechText),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: lastAshaMsg?.isUrgent == true
                            ? DigiMamaColors.urgentBg.withValues(alpha: 0.96)
                            : Colors.white.withValues(alpha: 0.88),
                        borderRadius: BorderRadius.circular(24),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x14000000),
                            blurRadius: 16,
                            offset: Offset(0, 6),
                          ),
                        ],
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            liveSpeechText,
                            textAlign: TextAlign.center,
                            maxLines: 4,
                            overflow: TextOverflow.ellipsis,
                            style: DigiMamaTypography.body(
                              color: lastAshaMsg?.isUrgent == true
                                  ? DigiMamaColors.urgentTitle
                                  : DigiMamaColors.charcoal,
                            ).copyWith(fontWeight: FontWeight.w500),
                          ),
                          if (lastAshaMsg?.suggestCare == true) ...[
                            const SizedBox(height: 8),
                            SizedBox(
                              height: 36,
                              child: ElevatedButton.icon(
                                onPressed: widget.onOpenCare,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor:
                                      lastAshaMsg?.isUrgent == true
                                          ? DigiMamaColors.urgentTitle
                                          : DigiMamaColors.primaryTeal,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                  ),
                                ),
                                icon: const Icon(
                                  Icons.local_hospital_rounded,
                                  size: 16,
                                ),
                                label: Text(tr('Open Care')),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),

                // Hero Animated Asha standing in the green meadow
                Expanded(
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        AshaMascot(
                          controller: _ashaController,
                          size: 286,
                          interactive: true,
                        ),
                        // Soft natural ground shadow beneath Asha's feet
                        Container(
                          width: 138,
                          height: 18,
                          decoration: BoxDecoration(
                            color: const Color(0x33224A1B),
                            borderRadius: BorderRadius.circular(99),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                // Optional floating text chat input bar when chat icon is tapped
                if (_showChatBar)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(18, 0, 18, 12),
                    child: Container(
                      padding: const EdgeInsets.fromLTRB(16, 4, 6, 4),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.96),
                        borderRadius: BorderRadius.circular(99),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x26000000),
                            blurRadius: 18,
                            offset: Offset(0, 6),
                          ),
                        ],
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _textController,
                              textInputAction: TextInputAction.send,
                              onSubmitted: (v) => _send(v),
                              decoration: InputDecoration(
                                hintText: tr('Message Asha...'),
                                border: InputBorder.none,
                                filled: false,
                                contentPadding: EdgeInsets.symmetric(
                                  vertical: 10,
                                ),
                              ),
                            ),
                          ),
                          IconButton(
                            onPressed: () => _send(_textController.text),
                            icon: const Icon(
                              Icons.arrow_upward_rounded,
                              color: DigiMamaColors.primaryTeal,
                            ),
                            tooltip: tr('Send message'),
                          ),
                        ],
                      ),
                    ),
                  ),

                // Bottom Control Dock: + (Live Video Chat with Asha) · Chat (center) · White Pill [Red Stop | Mic] (right)
                Padding(
                  padding: const EdgeInsets.fromLTRB(22, 4, 22, 18),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Semantics(
                        button: true,
                        label: tr('Live video chat with Asha'),
                        child: InkWell(
                          onTap: _openVideoCallSheet,
                          customBorder: const CircleBorder(),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 180),
                            width: 48,
                            height: 48,
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.2),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.videocam_rounded,
                              color: Colors.white,
                              size: 26,
                            ),
                          ),
                        ),
                      ),
                      Semantics(
                        button: true,
                        label: tr('Type a message'),
                        child: IconButton(
                          onPressed: () {
                            setState(() => _showChatBar = !_showChatBar);
                          },
                          icon: Icon(
                            _showChatBar
                                ? Icons.chat_bubble_rounded
                                : Icons.chat_bubble_outline_rounded,
                            color: Colors.white,
                            size: 27,
                          ),
                        ),
                      ),
                      // Iconic White Pill with Red Stop/Close Circle + Mic Button
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 7,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(99),
                          boxShadow: const [
                            BoxShadow(
                              color: Color(0x2B000000),
                              blurRadius: 18,
                              offset: Offset(0, 6),
                            ),
                          ],
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Semantics(
                              button: true,
                              label: isSpeaking
                                  ? tr('Stop Asha speaking')
                                  : isListening
                                  ? tr('Stop listening')
                                  : tr('Close'),
                              child: InkWell(
                                onTap: _handleRedAction,
                                customBorder: const CircleBorder(),
                                child: Container(
                                  width: 42,
                                  height: 42,
                                  decoration: const BoxDecoration(
                                    color: Color(0xFFEF5350),
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(
                                    isSpeaking || isListening
                                        ? Icons.stop_rounded
                                        : Icons.close_rounded,
                                    color: Colors.white,
                                    size: isSpeaking || isListening ? 24 : 22,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Semantics(
                              button: true,
                              label: isListening
                                  ? tr('Stop listening')
                                  : tr('Talk to Asha'),
                              child: InkWell(
                                onTap: _toggleMic,
                                customBorder: const CircleBorder(),
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 180),
                                  width: 42,
                                  height: 42,
                                  decoration: BoxDecoration(
                                    color: isListening
                                        ? DigiMamaColors.primaryTeal
                                        : Colors.transparent,
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(
                                    isListening
                                        ? Icons.graphic_eq_rounded
                                        : Icons.mic_rounded,
                                    color: isListening
                                        ? Colors.white
                                        : DigiMamaColors.charcoal,
                                    size: 24,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Lush, sunlit painted green meadow backdrop modeled on the Tolan Living World.
class _GreenMeadowPainter extends CustomPainter {
  _GreenMeadowPainter({required this.phase});

  final double phase;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // 1. Bright Aqua-Sky Gradient
    final skyPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Color(0xFF42D1F5),
          Color(0xFF8BE8FA),
          Color(0xFFD5F9EE),
        ],
        stops: [0.0, 0.45, 0.72],
      ).createShader(Rect.fromLTWH(0, 0, w, h));
    canvas.drawRect(Rect.fromLTWH(0, 0, w, h), skyPaint);

    // 2. Soft Drifting Clouds
    final cloudShift = math.sin(phase) * 14;
    final cloudPaint = Paint()..color = Colors.white.withValues(alpha: 0.32);
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(w * 0.22 + cloudShift, h * 0.17),
        width: w * 0.42,
        height: 44,
      ),
      cloudPaint,
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(w * 0.78 - cloudShift * 0.8, h * 0.23),
        width: w * 0.36,
        height: 38,
      ),
      cloudPaint,
    );

    // 3. Stylised Right-Side Lush Tree Canopy (matching reference)
    final treeSway = math.sin(phase * 1.2) * 3;
    final treePaint = Paint()..color = const Color(0xFF63A85A);
    canvas.drawCircle(
      Offset(w * 1.02 + treeSway, h * 0.41),
      w * 0.24,
      treePaint,
    );
    canvas.drawCircle(
      Offset(w * 0.90 + treeSway, h * 0.48),
      w * 0.14,
      Paint()..color = const Color(0xFF72B864),
    );

    // 4. Distant Rolling Green Hill (Left-to-Center)
    final backHill = Path()
      ..moveTo(0, h * 0.62)
      ..quadraticBezierTo(w * 0.26, h * 0.54, w * 0.56, h * 0.62)
      ..quadraticBezierTo(w * 0.82, h * 0.68, w, h * 0.58)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(backHill, Paint()..color = const Color(0xFF83C65E));

    // 5. Midground Warm Meadow Hill
    final midHill = Path()
      ..moveTo(0, h * 0.69)
      ..quadraticBezierTo(w * 0.35, h * 0.63, w * 0.70, h * 0.70)
      ..quadraticBezierTo(w * 0.88, h * 0.73, w, h * 0.67)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(midHill, Paint()..color = const Color(0xFF6FB952));

    // 6. Sunlit Foreground Grass Gradient
    final frontHill = Path()
      ..moveTo(0, h * 0.76)
      ..quadraticBezierTo(w * 0.48, h * 0.70, w, h * 0.78)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    final frontPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Color(0xFF9BE05E),
          Color(0xFF65B343),
          Color(0xFF478E35),
        ],
      ).createShader(Rect.fromLTWH(0, h * 0.70, w, h * 0.30));
    canvas.drawPath(frontHill, frontPaint);
  }

  @override
  bool shouldRepaint(covariant _GreenMeadowPainter oldDelegate) {
    return oldDelegate.phase != phase;
  }
}
