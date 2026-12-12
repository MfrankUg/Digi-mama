import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../../core/localization/app_localizations.dart';
import '../../shared/models/maternal_models.dart';
import 'asha_engine.dart';

/// Optional online AI client for hybrid Asha conversations.
///
/// Configure at build/run time:
///   flutter run \
///     --dart-define=DIGIMAMA_AI_API_URL=https://your-api.example.com/v1/chat/completions \
///     --dart-define=DIGIMAMA_AI_API_KEY=your_key \
///     --dart-define=DIGIMAMA_AI_MODEL=gpt-4o-mini
///
/// When unconfigured, offline, or on timeout/error, [respond] returns `null`
/// and DigiMama seamlessly falls back to the offline [AshaCompanionEngine].
class OnlineAshaClient {
  OnlineAshaClient({
    http.Client? client,
    String? apiUrl,
    String? apiKey,
    String? model,
    this.timeout = const Duration(seconds: 12),
  }) : _client = client ?? http.Client(),
       _apiUrl = apiUrl ?? const String.fromEnvironment('DIGIMAMA_AI_API_URL'),
       _apiKey = apiKey ?? const String.fromEnvironment('DIGIMAMA_AI_API_KEY'),
       _model = model ??
           const String.fromEnvironment(
             'DIGIMAMA_AI_MODEL',
             defaultValue: 'gpt-4o-mini',
           );

  final http.Client _client;
  final String _apiUrl;
  final String _apiKey;
  final String _model;
  final Duration timeout;

  bool get isConfigured => _apiUrl.trim().isNotEmpty;

  Future<AshaReply?> respond({
    required String input,
    required UserProfile profile,
    required AppLanguage language,
    required int pregnancyWeek,
  }) async {
    if (!isConfigured || input.trim().isEmpty) return null;

    final uri = Uri.tryParse(_apiUrl.trim());
    if (uri == null || !uri.hasScheme) return null;

    final name = profile.preferredName.trim().isEmpty
        ? 'Mama'
        : profile.preferredName.trim();
    final systemPrompt =
        'You are Asha, DigiMama\'s warm, concise maternal health companion. '
        'Respond in ${language.englishName}. '
        'The mother\'s name is $name, stage: ${profile.stage.name}, '
        'pregnancy week: $pregnancyWeek. '
        'Give supportive, practical, culturally respectful guidance in 2-4 '
        'short sentences. Never diagnose medical conditions; if any warning '
        'signs are mentioned, advise seeing a midwife or clinic urgently.';

    final headers = <String, String>{
      'Content-Type': 'application/json',
      'Accept': 'application/json',
      if (_apiKey.trim().isNotEmpty) 'Authorization': 'Bearer ${_apiKey.trim()}',
    };

    final body = <String, Object?>{
      'model': _model,
      'temperature': 0.5,
      'max_tokens': 220,
      'messages': [
        {'role': 'system', 'content': systemPrompt},
        {'role': 'user', 'content': input.trim()},
      ],
      'context': {
        'language': language.code,
        'stage': profile.stage.name,
        'pregnancy_week': pregnancyWeek,
      },
    };

    try {
      final res = await _client
          .post(uri, headers: headers, body: jsonEncode(body))
          .timeout(timeout);
      if (res.statusCode < 200 || res.statusCode >= 300) {
        debugPrint('OnlineAshaClient HTTP ${res.statusCode}');
        return null;
      }

      final decoded = jsonDecode(res.body);
      final text = _extractReplyText(decoded);
      if (text == null || text.trim().isEmpty) return null;

      final suggestCare = decoded is Map && decoded['suggest_care'] == true;
      final isUrgent = decoded is Map && decoded['is_urgent'] == true;
      return AshaReply(
        text: text.trim(),
        suggestCare: suggestCare,
        isUrgent: isUrgent,
      );
    } catch (e) {
      debugPrint('OnlineAshaClient fallback to offline: $e');
      return null;
    }
  }

  static String? _extractReplyText(Object? decoded) {
    if (decoded is! Map) return null;
    // Custom DigiMama backend format: { "reply": "..." } or { "text": "..." }
    final direct = decoded['reply'] ?? decoded['text'] ?? decoded['message'];
    if (direct is String && direct.trim().isNotEmpty) return direct;

    // OpenAI-compatible format: { "choices": [{ "message": { "content": "..." } }] }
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
}
