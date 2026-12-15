import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/design_system/digimama_widgets.dart';
import '../../core/localization/app_localizations.dart';
import '../../core/theme/digimama_colors.dart';
import '../../core/theme/digimama_theme.dart';
import '../../core/theme/digimama_typography.dart';
import '../../core/voice/voice_engine.dart';
import '../../shared/providers/app_providers.dart';
import 'asha_controller.dart';
import 'asha_engine.dart';
import 'asha_living_sky_background.dart';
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

class _AshaScreenState extends ConsumerState<AshaScreen> {
  final _textController = TextEditingController();
  late final VoiceEngineAdapter _voiceEngine;
  late final AshaController _ashaController;

  Timer? _livelyTimer;
  Timer? _greetingTimer;
  int _livelyStep = 0;
  int _greetingIndex = 0;

  VoiceInteractionState _voiceState = VoiceInteractionState.idle;
  String? _speakingMessageId;
  String? _statusNote;
  bool _showChatBar = false;
  bool _showCaption = true;
  SkyPeriod? _skyOverride;

  @override
  void initState() {
    super.initState();
    _voiceEngine = ref.read(voiceEngineProvider);
    // Start in idle so AshaMascot immediately plays her living animation loop
    // (skipping, giggling, dancing, hugging teddy, winking, hearts jump).
    _ashaController = AshaController(defaultMood: AshaMood.idle);

    // Occasional celebratory jump-spin while idle so Asha feels extra alive
    _livelyTimer = Timer.periodic(const Duration(seconds: 12), (_) {
      if (!mounted) return;
      if (_voiceState == VoiceInteractionState.listening ||
          _voiceState == VoiceInteractionState.processing ||
          _speakingMessageId != null) {
        return;
      }
      final lastMsg = ref.read(ashaChatProvider).lastOrNull;
      if (lastMsg?.isUrgent == true) return;
      _livelyStep = (_livelyStep + 1) % 2;
      if (_livelyStep == 0) {
        _ashaController.happyJump();
      } else {
        _ashaController.celebrate();
      }
    });

    // Gently rotate dynamic welcome lines when idle so the typewriter stays alive
    _greetingTimer = Timer.periodic(const Duration(seconds: 9), (_) {
      if (!mounted) return;
      if (_statusNote != null ||
          _voiceState == VoiceInteractionState.listening ||
          _voiceState == VoiceInteractionState.processing ||
          _speakingMessageId != null) {
        return;
      }
      setState(() => _greetingIndex++);
    });
  }

  @override
  void dispose() {
    _livelyTimer?.cancel();
    _greetingTimer?.cancel();
    _textController.dispose();
    _ashaController.dispose();
    _voiceEngine.stopSpeaking();
    super.dispose();
  }

  void _cycleSkyPeriod() {
    setState(() {
      _skyOverride = switch (_skyOverride) {
        null => SkyPeriod.morning,
        SkyPeriod.morning => SkyPeriod.afternoon,
        SkyPeriod.afternoon => SkyPeriod.sunset,
        SkyPeriod.sunset => SkyPeriod.night,
        SkyPeriod.night => null,
      };
    });
  }

  Future<void> _send(
    String text, {
    String? presetReply,
    bool presetSuggestCare = false,
    bool autoSpeak = true,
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
    final aiMood = ref.read(ashaChatStatusProvider).lastMood;
    final lower = cleaned.toLowerCase();
    if (reply.isUrgent) {
      _ashaController.reassure();
    } else if (aiMood != null) {
      _ashaController.applyAiMood(aiMood);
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

    if (autoSpeak && ref.read(userProfileProvider).spokenGuidanceEnabled) {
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
        if (isFinal && words.trim().isNotEmpty) {
          unawaited(_send(words, autoSpeak: true));
        }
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

  String _dynamicGreeting({
    required String rawName,
    required SkyPeriod period,
    required AppLanguage language,
    required int week,
  }) {
    final name = rawName.trim().isEmpty ? 'Mama' : rawName.trim();
    final lines = switch (language) {
      AppLanguage.sw => switch (period) {
        SkyPeriod.morning => [
          'Habari za asubuhi, $name! Unajisikiaje leo?',
          'Wiki ya $week — ungependa kuzungumza nini leo?',
          'Niko hapa kukusikiliza, $name. Gusa mic au niandikie.',
        ],
        SkyPeriod.afternoon => [
          'Habari za mchana, $name! Wewe na mtoto mnaendeleaje?',
          'Uko wiki ya $week — tukague ukuaji wa mtoto leo?',
          'Una swali lolote kuhusu ujauzito wako leo?',
        ],
        SkyPeriod.sunset => [
          'Jioni njema, $name! Siku yako imeendaje?',
          'Pumzika kidogo, $name — tuongee kuhusu unavyojisikia.',
          'Mtoto amecheza vizuri leo katika wiki ya $week?',
        ],
        SkyPeriod.night => [
          'Usiku mwema, $name. Unapumzika vizuri usiku huu?',
          'Kama huwezi kulala au una swali, niko hapa nawe.',
          'Vuta pumzi polepole, $name — tunaweza kuongea sasa.',
        ],
      },
      AppLanguage.lg => switch (period) {
        SkyPeriod.morning => [
          'Wasuze otya, $name! Owulira otya enkya eno?',
          'Oli mu wiiki eya $week — oyagala twogere ku ki leero?',
          'Ndi wano naawe, $name. Koona akazindaalo twogere.',
        ],
        SkyPeriod.afternoon => [
          'Osiibye otya, $name! Ggwe n\'omwana muli mutya?',
          'Wiiki eya $week — oyagala tumanye enkula y\'omwana?',
          'Olina ekibuuzo kyonna ku lubuto lwo leero?',
        ],
        SkyPeriod.sunset => [
          'Akawungeezi akalungi, $name! Olunaku lwo lubadde lutya?',
          'Wummulamu katono, $name — mbuulira bw\'owulira.',
          'Omwana asambidde bulungi leero mu wiiki eya $week?',
        ],
        SkyPeriod.night => [
          'Ekiro ekirungi, $name. Owummula bulungi ekiro kino?',
          'Bw\'oba olina ekikweraliikiriza, ndi wano naawe.',
          'Ssa omukka mpola, $name — nsobola okwogera naawe.',
        ],
      },
      AppLanguage.en => switch (period) {
        SkyPeriod.morning => [
          'Good morning, $name! How are you and baby feeling today?',
          'Week $week — what would you like to talk about this morning?',
          'Tap me or the mic anytime, $name. I\'m right here with you.',
        ],
        SkyPeriod.afternoon => [
          'Good afternoon, $name! How is your day going so far?',
          'You\'re in week $week — want to check in on baby or nutrition?',
          'What\'s on your mind today, $name? I\'m listening.',
        ],
        SkyPeriod.sunset => [
          'Good evening, $name! How are you feeling as the day winds down?',
          'Has baby been moving well today in week $week?',
          'Take a gentle breath, $name — tell me what you\'d like to chat about.',
        ],
        SkyPeriod.night => [
          'Good night, $name. Resting comfortably tonight?',
          'Up late in week $week? I\'m right here if anything\'s on your mind.',
          'Take a slow breath, $name — we can talk softly whenever you\'re ready.',
        ],
      },
    };
    return lines[_greetingIndex % lines.length];
  }

  @override
  Widget build(BuildContext context) {
    final messages = ref.watch(ashaChatProvider);
    final chatStatus = ref.watch(ashaChatStatusProvider);
    final profile = ref.watch(userProfileProvider);
    final language = ref.watch(appLanguageProvider);
    final metrics = ref.watch(pregnancyMetricsProvider);
    final lastAshaMsg =
        messages.where((m) => m.sender == 'asha').lastOrNull;
    final isListening = _voiceState == VoiceInteractionState.listening;
    final isSpeaking = _speakingMessageId != null;
    final activePeriod = _skyOverride ?? SkyPeriod.fromDateTime(DateTime.now());

    final liveSpeechText = chatStatus.isLoading
        ? tr('Asha is thinking…')
        : _statusNote ??
            lastAshaMsg?.text ??
            _dynamicGreeting(
              rawName: profile.preferredName,
              period: activePeriod,
              language: language,
              week: metrics.completedWeeks,
            );

    return Scaffold(
      backgroundColor: activePeriod == SkyPeriod.night
          ? const Color(0xFF071126)
          : const Color(0xFF4CD6F6),
      body: Stack(
        fit: StackFit.expand,
        children: [
          // 1. Living Time-of-Day Sky, Realistic Drifting Clouds & Meadow
          AshaLivingSkyBackground(overridePeriod: _skyOverride),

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
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Semantics(
                            button: true,
                            label: 'Sky time: ${activePeriod.label}. Tap to preview',
                            child: InkWell(
                              onTap: _cycleSkyPeriod,
                              borderRadius: BorderRadius.circular(99),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.black.withValues(alpha: 0.22),
                                  borderRadius: BorderRadius.circular(99),
                                  border: Border.all(
                                    color: Colors.white.withValues(alpha: 0.35),
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      switch (activePeriod) {
                                        SkyPeriod.morning =>
                                          Icons.wb_twilight_rounded,
                                        SkyPeriod.afternoon =>
                                          Icons.wb_sunny_rounded,
                                        SkyPeriod.sunset =>
                                          Icons.nights_stay_outlined,
                                        SkyPeriod.night =>
                                          Icons.dark_mode_rounded,
                                      },
                                      color: Colors.white,
                                      size: 15,
                                    ),
                                    const SizedBox(width: 5),
                                    Text(
                                      _skyOverride == null
                                          ? activePeriod.label
                                          : '${activePeriod.label} ·',
                                      style: DigiMamaTypography.caption(
                                        color: Colors.white,
                                      ).copyWith(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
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
                    ],
                  ),
                ),

                // Hero Animated Asha with cardless floating typewriter text right above her
                Expanded(
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (_showCaption)
                          Padding(
                            padding: const EdgeInsets.fromLTRB(28, 0, 28, 12),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                _TypewriterCaption(
                                  text: liveSpeechText,
                                  isUrgent: lastAshaMsg?.isUrgent == true,
                                ),
                                if (!chatStatus.isLoading &&
                                    chatStatus.suggestedMemory != null) ...[
                                  const SizedBox(height: 10),
                                  InkWell(
                                    onTap: () async {
                                      final note = chatStatus.suggestedMemory!;
                                      await ref
                                          .read(ashaMemoriesProvider.notifier)
                                          .addMemory(
                                            category: 'note',
                                            content: note,
                                          );
                                      ref
                                          .read(ashaChatStatusProvider.notifier)
                                          .state = chatStatus.copyWith(
                                        clearSuggestedMemory: true,
                                      );
                                      _ashaController.happyJump();
                                    },
                                    borderRadius: BorderRadius.circular(99),
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 12,
                                        vertical: 6,
                                      ),
                                      decoration: BoxDecoration(
                                        color: Colors.black.withValues(
                                          alpha: 0.28,
                                        ),
                                        borderRadius: BorderRadius.circular(99),
                                        border: Border.all(
                                          color: Colors.white.withValues(
                                            alpha: 0.45,
                                          ),
                                        ),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          const Icon(
                                            Icons.bookmark_add_outlined,
                                            size: 14,
                                            color: Colors.white,
                                          ),
                                          const SizedBox(width: 6),
                                          Text(
                                            tr('Save to Asha\'s Notebook'),
                                            style: DigiMamaTypography.caption(
                                              color: Colors.white,
                                            ).copyWith(
                                              fontSize: 11.5,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ],
                                if (lastAshaMsg?.suggestCare == true) ...[
                                  const SizedBox(height: 10),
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
                                      label: const Text('Open Care'),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        AshaMascot(
                          controller: _ashaController,
                          size: 286,
                          interactive: true,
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

/// Cardless floating typewriter text rendered directly above Asha with a soft
/// atmospheric text shadow for clear readability across all sky times.
class _TypewriterCaption extends StatefulWidget {
  const _TypewriterCaption({required this.text, this.isUrgent = false});

  final String text;
  final bool isUrgent;

  @override
  State<_TypewriterCaption> createState() => _TypewriterCaptionState();
}

class _TypewriterCaptionState extends State<_TypewriterCaption> {
  Timer? _typeTimer;
  int _visibleChars = 0;

  @override
  void initState() {
    super.initState();
    _startTyping();
  }

  @override
  void didUpdateWidget(covariant _TypewriterCaption oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.text != widget.text) {
      _startTyping();
    }
  }

  void _startTyping() {
    _typeTimer?.cancel();
    _visibleChars = 0;
    final total = widget.text.length;
    if (total == 0) return;

    _typeTimer = Timer.periodic(const Duration(milliseconds: 28), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_visibleChars >= total) {
        timer.cancel();
        return;
      }
      setState(() => _visibleChars++);
    });
  }

  @override
  void dispose() {
    _typeTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.of(context).disableAnimations;
    final done = reduceMotion || _visibleChars >= widget.text.length;
    final shown = done
        ? widget.text
        : widget.text.substring(0, _visibleChars.clamp(0, widget.text.length));

    return Text(
      done ? shown : '$shown|',
      textAlign: TextAlign.center,
      maxLines: 4,
      overflow: TextOverflow.ellipsis,
      style: DigiMamaTypography.subtitle(
        color: widget.isUrgent ? const Color(0xFFFFD6D6) : Colors.white,
      ).copyWith(
        fontWeight: FontWeight.w600,
        height: 1.35,
        shadows: const [
          Shadow(
            color: Color(0x73000000),
            blurRadius: 12,
            offset: Offset(0, 2),
          ),
          Shadow(
            color: Color(0x3D000000),
            blurRadius: 4,
            offset: Offset(0, 1),
          ),
        ],
      ),
    );
  }
}
