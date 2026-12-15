import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../../core/localization/app_localizations.dart';
import '../../shared/models/maternal_models.dart';
import 'asha_controller.dart';
import 'asha_engine.dart';

/// Secure HTTP client for Asha's online AI conversations.
///
/// Recommended free-tier setup (no API key inside Flutter):
///   `flutter run --dart-define=DIGIMAMA_AI_API_URL=https://PROJECT.supabase.co/functions/v1/asha-chat`
///
/// Also supports OpenAI-compatible endpoints during local testing if
/// `DIGIMAMA_AI_API_KEY` is provided at build time (never commit keys).
///
/// When unconfigured, offline, rate-limited, or on error, [respond] returns
/// `null` so DigiMama seamlessly falls back to [AshaCompanionEngine].
class OnlineAshaClient {
  /// Public Supabase Edge Function URL (safe in client; holds no AI secret).
  static const String defaultProxyUrl =
      'https://qefmwtfnxqbioeminfuz.supabase.co/functions/v1/asha-chat';

  /// Public Supabase publishable key (client-safe; required by Supabase gateway).
  static const String defaultPublishableKey =
      'sb_publishable_S6nx3H2C6VY2tkQ_Y4igaQ_6eDq6pmo';

  OnlineAshaClient({
    http.Client? client,
    String? apiUrl,
    String? apiKey,
    String? publishableKey,
    String? model,
    this.timeout = const Duration(seconds: 14),
  }) : _client = client ?? http.Client(),
       _apiUrl = apiUrl ??
           const String.fromEnvironment(
             'DIGIMAMA_AI_API_URL',
             defaultValue: defaultProxyUrl,
           ),
       _apiKey = apiKey ?? const String.fromEnvironment('DIGIMAMA_AI_API_KEY'),
       _publishableKey = publishableKey ??
           const String.fromEnvironment(
             'SUPABASE_PUBLISHABLE_KEY',
             defaultValue: defaultPublishableKey,
           ),
       _model = model ??
           const String.fromEnvironment(
             'DIGIMAMA_AI_MODEL',
             defaultValue: 'gemini-3.5-flash-lite',
           );

  final http.Client _client;
  final String _apiUrl;
  final String _apiKey;
  final String _publishableKey;
  final String _model;
  final Duration timeout;

  bool get isConfigured => _apiUrl.trim().isNotEmpty;

  /// Sends [input] along with recent [history] (up to 10 turns) and retrieved
  /// Notebook [memories] to the configured AI proxy.
  Future<AshaReply?> respond({
    required String input,
    required UserProfile profile,
    required AppLanguage language,
    required int pregnancyWeek,
    int? remainingWeeks,
    List<AshaMessageRecord> history = const [],
    List<AshaMemoryItem> memories = const [],
  }) async {
    if (!isConfigured || input.trim().isEmpty) return null;

    final uri = Uri.tryParse(_apiUrl.trim());
    if (uri == null || !uri.hasScheme) return null;

    final recentHistory = history.length > 10
        ? history.sublist(history.length - 10)
        : history;

    final memoryStrings = memories
        .map((m) => '[${m.category}] ${m.content}')
        .toList(growable: false);

    final headers = <String, String>{
      'Content-Type': 'application/json',
      'Accept': 'application/json',
      if (_publishableKey.trim().isNotEmpty) 'apikey': _publishableKey.trim(),
      if (_apiKey.trim().isNotEmpty) 'Authorization': 'Bearer ${_apiKey.trim()}',
    };

    // Unified payload compatible with our Supabase `asha-chat` Edge Function
    // AND OpenAI-compatible endpoints.
    final name = profile.preferredName.trim().isEmpty
        ? 'Mama'
        : profile.preferredName.trim();
    final remWeeks = remainingWeeks ?? (40 - pregnancyWeek).clamp(0, 40);

    final body = <String, Object?>{
      'message': input.trim(),
      'history': [
        for (final msg in recentHistory)
          {
            'role': msg.sender == 'asha' ? 'assistant' : 'user',
            'content': msg.text,
          },
      ],
      'memories': memoryStrings,
      'context': {
        'preferred_name': name,
        'language': language.code,
        'stage': profile.stage.name,
        'pregnancy_week': pregnancyWeek,
        'remaining_weeks': remWeeks,
      },
      // OpenAI-compatible fallback fields if pointed directly at a compatible gateway
      'model': _model,
      'temperature': 0.55,
      'max_tokens': 260,
      'messages': [
        {
          'role': 'system',
          'content': _buildFallbackSystemPrompt(
            name: name,
            language: language,
            stage: profile.stage.name,
            pregnancyWeek: pregnancyWeek,
            remainingWeeks: remWeeks,
            memories: memoryStrings,
          ),
        },
        for (final msg in recentHistory)
          {
            'role': msg.sender == 'asha' ? 'assistant' : 'user',
            'content': msg.text,
          },
        {'role': 'user', 'content': input.trim()},
      ],
    };

    // Try up to 2 attempts (1 retry on transient 5xx / timeout; never retry 429).
    for (var attempt = 0; attempt < 2; attempt++) {
      try {
        final res = await _client
            .post(uri, headers: headers, body: jsonEncode(body))
            .timeout(timeout);

        if (res.statusCode >= 200 && res.statusCode < 300) {
          return parseResponseBody(res.body);
        }

        debugPrint('OnlineAshaClient HTTP ${res.statusCode} (attempt ${attempt + 1})');
        // Do not retry client errors or 429 rate limits.
        if (res.statusCode == 429 || (res.statusCode >= 400 && res.statusCode < 500)) {
          return null;
        }
      } catch (e) {
        debugPrint('OnlineAshaClient attempt ${attempt + 1} failed: $e');
      }

      if (attempt == 0) {
        await Future<void>.delayed(const Duration(milliseconds: 500));
      }
    }
    return null;
  }

  /// Parses JSON from either our Supabase `asha-chat` proxy or OpenAI-compatible APIs.
  static AshaReply? parseResponseBody(String rawBody) {
    try {
      final decoded = jsonDecode(rawBody);
      final text = _extractReplyText(decoded);
      if (text == null || text.trim().isEmpty) return null;

      final map = decoded is Map ? decoded : const <String, Object?>{};
      final suggestCare = map['suggest_care'] == true;
      final isUrgent = map['is_urgent'] == true;
      final moodStr = map['mood'] is String ? map['mood'] as String : null;
      final suggestedMemory = map['suggested_memory'] is String &&
              (map['suggested_memory'] as String).trim().isNotEmpty
          ? (map['suggested_memory'] as String).trim()
          : null;

      return AshaReply(
        text: text.trim(),
        suggestCare: suggestCare || isUrgent,
        isUrgent: isUrgent,
        recommendedRoute: isUrgent ? 'care' : null,
        mood: parseMood(moodStr),
        fromOnlineAi: true,
        suggestedMemory: suggestedMemory,
      );
    } catch (e) {
      debugPrint('OnlineAshaClient parse error: $e');
      return null;
    }
  }

  /// Maps semantic AI emotion labels to [AshaMood] avatar states.
  static AshaMood parseMood(String? raw) {
    return switch (raw?.trim().toLowerCase()) {
      'reassuring' || 'calm' => AshaMood.reassuring,
      'concerned' || 'empathetic' || 'sad' => AshaMood.sadConcerned,
      'encouraging' || 'supportive' => AshaMood.encouraging,
      'celebrating' || 'excited' || 'happy' => AshaMood.celebrating,
      'informative' || 'progress' => AshaMood.pointToProgress,
      'curious' || 'question' => AshaMood.askingQuestion,
      'thinking' => AshaMood.thinking,
      _ => AshaMood.welcome,
    };
  }

  static String? _extractReplyText(Object? decoded) {
    if (decoded is! Map) return null;
    final direct = decoded['reply'] ?? decoded['text'] ?? decoded['message'];
    if (direct is String && direct.trim().isNotEmpty) return direct;

    final choices = decoded['choices'];
    if (choices is List && choices.isNotEmpty) {
      final first = choices.first;
      if (first is Map) {
        final message = first['message'];
        if (message is Map && message['content'] is String) {
          return message['content'] as String;
        }
        if (first['text'] is String) return first['text'] as String;
      }
    }
    return null;
  }

  static String _buildFallbackSystemPrompt({
    required String name,
    required AppLanguage language,
    required String stage,
    required int pregnancyWeek,
    required int remainingWeeks,
    required List<String> memories,
  }) {
    final memSection = memories.isEmpty
        ? ''
        : ' Known about $name: ${memories.join('; ')}.';
    return 'You are Asha, DigiMama\'s warm maternal health companion in Uganda & East Africa. '
        'Respond in ${language.englishName} in 2-4 warm, concise sentences. '
        'Mother: $name, stage: $stage, week $pregnancyWeek ($remainingWeeks weeks left).$memSection '
        'Never diagnose or prescribe medication dosages. Advise seeing a midwife or clinic urgently for any danger signs.';
  }
}
