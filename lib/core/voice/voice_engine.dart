import 'dart:async';
import 'dart:io';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:path_provider/path_provider.dart';
import 'package:speech_to_text/speech_to_text.dart';
import '../localization/app_localizations.dart';
import 'gemini_tts.dart';
import 'sunbird_tts.dart';

enum VoiceInteractionState {
  idle,
  listening,
  processing,
  speaking,
  completed,
  error,
  micUnavailable,
}

enum VoicePackStatus {
  bundledCore,
  notDownloaded,
  downloading,
  installed,
  failed,
}

/// Transparent metadata for each offline language & voice pack.
/// Clearly documents actual model format, license, size, and limitations.
class VoiceLanguagePack {
  const VoiceLanguagePack({
    required this.id,
    required this.language,
    required this.title,
    required this.sttStrategy,
    required this.ttsStrategy,
    required this.source,
    required this.license,
    required this.modelFormat,
    required this.sizeMb,
    required this.runtimeRequirements,
    required this.qualityLimitations,
    required this.version,
    required this.status,
    this.downloadProgress = 0.0,
  });

  final String id;
  final AppLanguage language;
  final String title;
  final String sttStrategy;
  final String ttsStrategy;
  final String source;
  final String license;
  final String modelFormat;
  final double sizeMb;
  final String runtimeRequirements;
  final String qualityLimitations;
  final String version;
  final VoicePackStatus status;
  final double downloadProgress;

  VoiceLanguagePack copyWith({
    VoicePackStatus? status,
    double? downloadProgress,
  }) {
    return VoiceLanguagePack(
      id: id,
      language: language,
      title: title,
      sttStrategy: sttStrategy,
      ttsStrategy: ttsStrategy,
      source: source,
      license: license,
      modelFormat: modelFormat,
      sizeMb: sizeMb,
      runtimeRequirements: runtimeRequirements,
      qualityLimitations: qualityLimitations,
      version: version,
      status: status ?? this.status,
      downloadProgress: downloadProgress ?? this.downloadProgress,
    );
  }

  static List<VoiceLanguagePack> catalog() => const [
    VoiceLanguagePack(
      id: 'pack-en-core',
      language: AppLanguage.en,
      title: 'English (Core + Device TTS/STT)',
      sttStrategy:
          'On-device Android SpeechRecognizer + optional Sherpa-ONNX Zipformer EN',
      ttsStrategy: 'On-device Android TTS (en-US/en-GB) + Piper ONNX ready',
      source: 'Android Platform Speech / k2-fsa Sherpa-ONNX',
      license: 'Apache-2.0 (Sherpa-ONNX) / MIT (Piper)',
      modelFormat: 'ONNX int8 (optional) / Platform Engine',
      sizeMb: 28.5,
      runtimeRequirements: 'Android 8.0+, ~120 MB RAM',
      qualityLimitations:
          'East African accent recognition improves when Sherpa-ONNX custom pack is installed.',
      version: '1.0.0',
      status: VoicePackStatus.bundledCore,
      downloadProgress: 1.0,
    ),
    VoiceLanguagePack(
      id: 'pack-lg-maternal',
      language: AppLanguage.lg,
      title: 'Luganda (Oluganda Maternal Pack)',
      sttStrategy:
          'Sunbird AI / Whisper-small Luganda ONNX adapter (verified download required) + text fallback',
      ttsStrategy:
          'Verified recorded maternal audio clips for core guidance + clear Luganda text fallback for dynamic answers',
      source: 'Sunbird AI Uganda (open weights) & DigiMama Maternal Studio',
      license: 'CC-BY-4.0 / Apache-2.0',
      modelFormat: 'ONNX int8 + Opus audio clips',
      sizeMb: 44.0,
      runtimeRequirements: 'Android 8.0+, ~180 MB RAM for ONNX STT',
      qualityLimitations:
          'Natural free-form Luganda TTS is not bundled in base APK; critical maternal alerts use curated recorded audio and dynamic replies display clear Luganda text.',
      version: '0.9.0-pilot',
      status: VoicePackStatus.notDownloaded,
    ),
    VoiceLanguagePack(
      id: 'pack-sw-east-africa',
      language: AppLanguage.sw,
      title: 'Swahili (Kiswahili East Africa Pack)',
      sttStrategy:
          'On-device Swahili STT (sw-KE/sw-TZ) + optional Whisper/Sherpa-ONNX Swahili',
      ttsStrategy:
          'On-device Swahili TTS where installed + Piper/VITS Swahili ONNX ready + text fallback',
      source: 'Android Speech / Mozilla Common Voice + Sherpa-ONNX',
      license: 'CC0 / Apache-2.0',
      modelFormat: 'ONNX int8',
      sizeMb: 36.0,
      runtimeRequirements: 'Android 8.0+, ~150 MB RAM',
      qualityLimitations:
          'On devices without Android Swahili TTS voice data, Asha speaks fallback English or displays Swahili text clearly.',
      version: '1.0.0',
      status: VoicePackStatus.notDownloaded,
    ),
  ];
}

/// Abstract STT/TTS boundary so Sherpa-ONNX or Sunbird AI models can be swapped
/// in without touching UI widgets.
abstract class VoiceEngineAdapter {
  Future<bool> initialize();

  /// [onDone] fires when the recogniser stops on its own (e.g. silence)
  /// without a final result, so hands-free callers can listen again.
  Future<bool> startListening({
    required AppLanguage language,
    required void Function(String partialOrFinal, bool isFinal) onResult,
    required void Function(String error) onError,
    void Function()? onDone,
  });
  Future<void> stopListening();
  Future<bool> speak(String text, AppLanguage language);
  Future<void> stopSpeaking();
}

/// Production-safe local voice service using device TTS & STT with honest
/// fallback when microphone permissions or language voices are unavailable.
/// Asha's voice: Sunbird AI's natural Ugandan voices (English, Swahili,
/// Luganda) when configured and online, otherwise the most natural voice
/// installed on the phone/browser. Listening uses on-device speech-to-text.
class LocalVoiceEngine implements VoiceEngineAdapter {
  LocalVoiceEngine({SunbirdTtsClient? sunbird, GeminiTtsClient? geminiTts})
    : _sunbird = sunbird ?? SunbirdTtsClient(),
      _geminiTts = geminiTts ?? GeminiTtsClient();

  final SunbirdTtsClient _sunbird;
  final GeminiTtsClient _geminiTts;
  AudioPlayer? _player;
  final Map<AppLanguage, Map<String, String>> _chosenVoice = {};
  AppLanguage? _lastAppliedLanguage;

  final FlutterTts _tts = FlutterTts();
  final SpeechToText _stt = SpeechToText();
  bool _sttAvailable = false;
  bool _initialized = false;
  bool _ttsReady = false;
  bool _ttsErrored = false;
  bool _playerConfigured = false;

  /// Completes when the current utterance finishes or is stopped.
  Completer<void>? _speech;

  /// Called once when the current listening session ends.
  void Function()? _onDone;
  void Function(String error)? _onError;
  DateTime? _sttListenStartedAt;
  List<LocaleName>? _availableSttLocales;

  Future<void> _prepareTts() async {
    if (_ttsReady) return;
    _ttsReady = true;
    try {
      // Match Fralign's reliable Android TTS setup: use the system's active
      // TTS engine directly without mid-flight setEngine() re-binding that can
      // drop the first utterance.
      await _tts.setVolume(1.0);
      await _tts.setSpeechRate(kIsWeb ? 0.96 : 0.5);
      await _tts.setPitch(1.0);
      await _tts.awaitSpeakCompletion(true);
      _tts.setCompletionHandler(() {
        final s = _speech;
        if (s != null && !s.isCompleted) s.complete();
      });
      _tts.setCancelHandler(() {
        final s = _speech;
        if (s != null && !s.isCompleted) s.complete();
      });
      _tts.setErrorHandler((msg) {
        debugPrint('Device TTS error: $msg');
        _ttsErrored = true;
        final s = _speech;
        if (s != null && !s.isCompleted) s.complete();
      });
    } catch (_) {}
  }

  @override
  Future<bool> initialize() async {
    if (_initialized && _sttAvailable) return true;
    try {
      await _prepareTts();
      _sttAvailable = await _stt.initialize(
        onStatus: (status) {
          if (status == 'done') {
            final done = _onDone;
            _onDone = null;
            done?.call();
          } else if (status == 'notListening') {
            // Android often emits a transient 'notListening' right as listen()
            // begins; ignore it during the first 700ms so we don't abort speech.
            final started = _sttListenStartedAt;
            final elapsed = started == null
                ? const Duration(seconds: 2)
                : DateTime.now().difference(started);
            if (elapsed >= const Duration(milliseconds: 700)) {
              final done = _onDone;
              _onDone = null;
              done?.call();
            }
          }
        },
        onError: (error) {
          final errCb = _onError;
          final done = _onDone;
          _onError = null;
          _onDone = null;
          final msg = error.errorMsg.toLowerCase();
          // Android frequently reports silence / timeout as "permanent":
          // treat those as normal end-of-turn so hands-free listening keeps
          // going instead of permanently disabling the mic.
          final isBenignSilence =
              msg.contains('no_match') ||
              msg.contains('speech_timeout') ||
              msg.contains('busy') ||
              msg.contains('client');
          if (error.permanent && !isBenignSilence && errCb != null) {
            errCb('Voice recognition error: ${error.errorMsg}');
          } else {
            done?.call();
          }
        },
      );
    } catch (_) {
      _sttAvailable = false;
    }
    _initialized = true;
    return _sttAvailable;
  }

  Future<String?> _resolveSttLocale(AppLanguage language) async {
    try {
      _availableSttLocales ??= await _stt.locales();
      final installed = _availableSttLocales!;
      if (installed.isEmpty) return null;
      // On Android, en_UG / en_KE are often listed as system locales even when
      // Google SpeechRecognizer has no speech model for them, causing silent
      // failures. Prefer en-US / en-GB (universally backed by Google STT).
      final preferred = switch (language) {
        AppLanguage.en => ['en_US', 'en-US', 'en_GB', 'en-GB', 'en_KE', 'en-KE'],
        AppLanguage.lg => ['en_US', 'en-US', 'en_GB', 'en-GB'],
        AppLanguage.sw => ['sw_KE', 'sw-KE', 'sw_TZ', 'sw-TZ', 'en_US', 'en-US'],
      };
      for (final p in preferred) {
        final match = installed
            .where((l) => l.localeId.toLowerCase() == p.toLowerCase())
            .firstOrNull;
        if (match != null) return match.localeId;
      }
      if (language == AppLanguage.en) {
        final anyEn = installed
            .where((l) => l.localeId.toLowerCase().startsWith('en'))
            .firstOrNull;
        if (anyEn != null) return anyEn.localeId;
      }
    } catch (_) {}
    return null;
  }

  @override
  Future<bool> startListening({
    required AppLanguage language,
    required void Function(String partialOrFinal, bool isFinal) onResult,
    required void Function(String error) onError,
    void Function()? onDone,
  }) async {
    if (!_initialized || !_sttAvailable) await initialize();
    if (!_sttAvailable) {
      onError(
        'Offline microphone recognition is unavailable on this device. You can type your question below.',
      );
      return false;
    }
    try {
      if (_stt.isListening) {
        await _stt.cancel();
        await Future<void>.delayed(const Duration(milliseconds: 180));
      }
      _sttListenStartedAt = DateTime.now();
      _onDone = onDone;
      _onError = onError;
      // Match Fralign's proven Android STT setup: en_US is universally backed
      // by Google SpeechRecognizer on Android phones.
      final localeId = switch (language) {
        AppLanguage.en => 'en_US',
        AppLanguage.lg => 'en_US',
        AppLanguage.sw => (await _resolveSttLocale(language)) ?? 'sw_KE',
      };
      await _stt.listen(
        listenOptions: SpeechListenOptions(
          localeId: localeId,
          partialResults: true,
          cancelOnError: true,
          listenMode: ListenMode.dictation,
        ),
        onResult: (res) {
          if (res.finalResult) {
            _onDone = null;
            _onError = null;
          }
          onResult(res.recognizedWords, res.finalResult);
        },
      );
      return true;
    } catch (e) {
      _onDone = null;
      _onError = null;
      onError('Could not start voice capture. Please type your message.');
      return false;
    }
  }

  @override
  Future<void> stopListening() async {
    _onDone = null;
    _onError = null;
    try {
      await _stt.stop();
    } catch (_) {}
  }

  @override
  Future<bool> speak(String text, AppLanguage language) async {
    await stopSpeaking();
    // Ensure mic is fully released so Android audio focus doesn't mute TTS.
    if (_stt.isListening) {
      await stopListening();
      await Future<void>.delayed(const Duration(milliseconds: 220));
    }
    final speech = Completer<void>();
    _speech = speech;
    try {
      final spokenText = _cleanForSpeech(text);
      if (spokenText.isEmpty) return false;

      // 1. Sunbird AI natural Ugandan voice (when token is configured).
      final url = await _sunbird.synthesizeUrl(spokenText, language);
      if (speech.isCompleted) return true; // stopped while fetching
      if (url != null && await _playUrl(url, speech)) return true;
      if (speech.isCompleted) return true;

      // 2. Gemini 2.5 Flash Studio Neural Voice via Supabase proxy (warm human
      //    female voice, works online with zero extra API keys).
      final wavBytes = await _geminiTts.synthesizeWav(spokenText);
      if (speech.isCompleted) return true;
      if (wavBytes != null && await _playBytes(wavBytes, speech)) return true;
      if (speech.isCompleted) return true;

      // 3. Offline phone / browser voice fallback.
      return await _speakOnDevice(spokenText, language, speech);
    } catch (_) {
      return false;
    } finally {
      if (!speech.isCompleted) speech.complete();
      if (identical(_speech, speech)) _speech = null;
    }
  }

  Future<AudioPlayer> _ensurePlayer() async {
    final player = _player ??= AudioPlayer();
    if (!_playerConfigured) {
      _playerConfigured = true;
      try {
        await player.setReleaseMode(ReleaseMode.stop);
        await player.setVolume(1.0);
        if (!kIsWeb) {
          await player.setAudioContext(
            AudioContext(
              android: const AudioContextAndroid(
                isSpeakerphoneOn: false,
                stayAwake: false,
                contentType: AndroidContentType.speech,
                usageType: AndroidUsageType.media,
                audioFocus: AndroidAudioFocus.gainTransientMayDuck,
              ),
              iOS: AudioContextIOS(
                category: AVAudioSessionCategory.playback,
                options: const {AVAudioSessionOptions.duckOthers},
              ),
            ),
          );
        }
      } catch (e) {
        debugPrint('AudioPlayer context setup warning: $e');
      }
    }
    return player;
  }

  Future<bool> _playBytes(Uint8List bytes, Completer<void> speech) async {
    File? tempFile;
    StreamSubscription<void>? completeSub;
    StreamSubscription<PlayerState>? stateSub;
    try {
      final player = await _ensurePlayer();
      var startedPlaying = false;
      completeSub = player.onPlayerComplete.listen((_) {
        if (!speech.isCompleted) speech.complete();
      });
      stateSub = player.onPlayerStateChanged.listen((state) {
        if (state == PlayerState.playing) {
          startedPlaying = true;
        } else if (startedPlaying &&
            (state == PlayerState.stopped || state == PlayerState.completed)) {
          if (!speech.isCompleted) speech.complete();
        }
      });

      Source source;
      if (kIsWeb) {
        source = BytesSource(bytes, mimeType: 'audio/wav');
      } else {
        final dir = await getTemporaryDirectory();
        tempFile = File(
          '${dir.path}${Platform.pathSeparator}asha_tts_${DateTime.now().microsecondsSinceEpoch}.wav',
        );
        await tempFile.writeAsBytes(bytes, flush: true);
        source = DeviceFileSource(tempFile.path, mimeType: 'audio/wav');
      }

      await player.setVolume(1.0);
      await player.play(source);
      await speech.future.timeout(
        const Duration(minutes: 2),
        onTimeout: () {
          player.stop();
        },
      );
      return true;
    } catch (e) {
      debugPrint('Could not play Gemini neural audio: $e');
      return false;
    } finally {
      await completeSub?.cancel();
      await stateSub?.cancel();
      if (tempFile != null) {
        try {
          if (await tempFile.exists()) await tempFile.delete();
        } catch (_) {}
      }
    }
  }

  Future<bool> _playUrl(String url, Completer<void> speech) async {
    StreamSubscription<void>? completeSub;
    try {
      final player = await _ensurePlayer();
      completeSub = player.onPlayerComplete.listen((_) {
        if (!speech.isCompleted) speech.complete();
      });
      await player.setVolume(1.0);
      await player.play(UrlSource(url));
      // Safety net in case the stream stalls without a completion event.
      await speech.future.timeout(
        const Duration(minutes: 2),
        onTimeout: () {
          player.stop();
        },
      );
      return true;
    } catch (e) {
      debugPrint('Could not play Sunbird audio: $e');
      return false;
    } finally {
      await completeSub?.cancel();
    }
  }

  String _cleanForSpeech(String raw) {
    return raw
        .replaceAll(RegExp(r'[*_`#]+'), '')
        .replaceAll(RegExp(r'\s+•\s+|\s+-\s+'), ', ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  Future<bool> _speakOnDevice(
    String text,
    AppLanguage language,
    Completer<void> speech,
  ) async {
    await _prepareTts();
    final spokenText = _cleanForSpeech(text);
    if (spokenText.isEmpty) return false;

    final String locale;
    if (language == AppLanguage.lg) {
      // Most devices lack a native Luganda voice: check rather than
      // mispronounce.
      final available = await _tts.isLanguageAvailable('lg-UG');
      if (available != true) return false;
      locale = 'lg-UG';
    } else {
      locale = language == AppLanguage.sw ? 'sw-KE' : 'en-US';
    }

    // Only call setLanguage when switching language or when no specific neural
    // voice was found — calling setLanguage on every utterance resets Android's
    // selected voice back to the default robotic voice!
    final voice = await _resolveNaturalDeviceVoice(language);
    if (voice != null) {
      if (_lastAppliedLanguage != language) {
        await _tts.setLanguage(voice['locale'] ?? locale);
      }
      await _tts.setVoice(voice);
      _lastAppliedLanguage = language;
    } else {
      await _tts.setLanguage(locale);
      _lastAppliedLanguage = language;
    }

    _ttsErrored = false;
    dynamic speakResult;
    // Resolves when speech ends (Android & web) or when stopped.
    unawaited(
      _tts
          .speak(spokenText)
          .then(
            (res) {
              speakResult = res;
              if (!speech.isCompleted) speech.complete();
            },
            onError: (_) {
              _ttsErrored = true;
              if (!speech.isCompleted) speech.complete();
            },
          ),
    );
    await speech.future;

    // If a specific Android voice wasn't downloaded on disk and errored out,
    // clear it and retry once with the plain system default locale so the user
    // always hears Asha instead of silence.
    if ((_ttsErrored || speakResult == 0) && voice != null) {
      _chosenVoice.remove(language);
      _ttsErrored = false;
      final retrySpeech = Completer<void>();
      _speech = retrySpeech;
      await _tts.setLanguage(locale);
      _lastAppliedLanguage = language;
      unawaited(
        _tts
            .speak(spokenText)
            .then(
              (_) {
                if (!retrySpeech.isCompleted) retrySpeech.complete();
              },
              onError: (_) {
                if (!retrySpeech.isCompleted) retrySpeech.complete();
              },
            ),
      );
      await retrySpeech.future;
    }
    return true;
  }

  /// Prefers Google's warmest, most natural Android/iOS neural female voices
  /// (e.g. `en-gb-x-gba-network`, `en-us-x-tpf-local`, `en-ke`, `en-ng`)
  /// and strongly avoids robotic engines like eSpeak/Pico.
  Future<Map<String, String>?> _resolveNaturalDeviceVoice(
    AppLanguage language,
  ) async {
    final cached = _chosenVoice[language];
    if (cached != null) return cached;
    try {
      var voices = await _tts.getVoices;
      if (voices is! List || voices.isEmpty) {
        await Future<void>.delayed(const Duration(milliseconds: 180));
        voices = await _tts.getVoices;
      }
      if (voices is! List || voices.isEmpty) return null;
      final prefixes = switch (language) {
        AppLanguage.en => ['en-us', 'en-gb', 'en-ke', 'en-ng', 'en-za', 'en'],
        AppLanguage.sw => ['sw-ke', 'sw-tz', 'sw'],
        AppLanguage.lg => ['lg-ug', 'lg'],
      };
      // Known warm, lifelike female Google Android & iOS/Edge TTS voice IDs
      const preferredFemaleIds = [
        'x-gba', // en-GB warm female
        'x-gbc', // en-GB bright female
        'x-fis', // en-GB soft female
        'x-tpf', // en-US warm female
        'x-tpc', // en-US clear female
        'x-sfg', // en-US natural female
        'x-iob', // en-US expressive female
        'x-iol', // en-US warm female
        'x-tfn', // en-NG warm female
        'samantha',
        'karen',
        'serena',
        'martha',
        'aria',
        'jenny',
        'sonia',
        'libby',
      ];
      // Known male voice IDs to deprioritize for Asha
      const deprioritizedMaleIds = [
        'x-gbb',
        'x-gbd',
        'x-rjs',
        'x-iom',
        'x-tpd',
        'x-iol-male',
      ];
      Map<String, String>? best;
      var bestScore = -999;
      for (final v in voices) {
        if (v is! Map) continue;
        final name = '${v['name'] ?? ''}';
        final rawLocale = '${v['locale'] ?? ''}';
        final locale = rawLocale.toLowerCase().replaceAll('_', '-');
        final rank = prefixes.indexWhere(locale.startsWith);
        if (rank < 0) continue;

        final lower = name.toLowerCase();
        // NEVER pick '-network' Android TTS voices: they frequently produce
        // complete silence on handsets without active Google TTS cloud sync.
        if (lower.contains('-network')) continue;
        var score = (prefixes.length - rank) * 8;
        if (lower.contains('neural') ||
            lower.contains('natural') ||
            lower.contains('wavenet')) {
          score += 45;
        }
        if (lower.contains('-local')) score += 35;
        if (lower.contains('google')) score += 22;
        if (preferredFemaleIds.any(lower.contains)) score += 40;
        if (deprioritizedMaleIds.any(lower.contains)) score -= 25;
        if (lower.contains('female')) score += 15;
        if (lower.contains('male') && !lower.contains('female')) score -= 18;
        if (lower.contains('espeak') || lower.contains('pico')) score -= 120;

        if (score > bestScore) {
          bestScore = score;
          best = {'name': name, 'locale': rawLocale};
        }
      }
      if (best != null) {
        _chosenVoice[language] = best;
      }
      return best;
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> stopSpeaking() async {
    final speech = _speech;
    _speech = null;
    try {
      await _player?.stop();
    } catch (_) {}
    try {
      await _tts.stop();
    } catch (_) {}
    // flutter_tts on web never resolves a cancelled speak(); finish it here.
    if (speech != null && !speech.isCompleted) speech.complete();
  }
}
