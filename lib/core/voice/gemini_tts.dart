import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../../features/asha/online_asha_client.dart';

/// Fetches warm, lifelike human neural speech (WAV audio bytes) from our
/// Supabase Edge Function (`asha-chat` with `mode: "tts"`), backed by
/// Gemini 2.5 Flash TTS (`Aoede` female voice).
///
/// Holds no secret AI keys — only the public Supabase Edge Function URL and
/// publishable gateway key. Returns `null` when offline or on error so
/// `LocalVoiceEngine` seamlessly falls back to on-device TTS.
class GeminiTtsClient {
  GeminiTtsClient({
    http.Client? client,
    String? apiUrl,
    String? publishableKey,
    this.voice = 'Aoede',
    this.timeout = const Duration(seconds: 22),
  }) : _client = client ?? http.Client(),
       _apiUrl =
           apiUrl ??
           const String.fromEnvironment(
             'DIGIMAMA_AI_API_URL',
             defaultValue: OnlineAshaClient.defaultProxyUrl,
           ),
       _publishableKey =
           publishableKey ??
           const String.fromEnvironment(
             'SUPABASE_PUBLISHABLE_KEY',
             defaultValue: OnlineAshaClient.defaultPublishableKey,
           );

  final http.Client _client;
  final String _apiUrl;
  final String _publishableKey;
  final String voice;
  final Duration timeout;

  bool get isConfigured => _apiUrl.trim().isNotEmpty;

  /// Synthesizes [text] into playable WAV bytes, or returns `null` on failure.
  Future<Uint8List?> synthesizeWav(String text) async {
    final cleaned = text.trim();
    if (!isConfigured || cleaned.isEmpty) return null;
    try {
      final headers = <String, String>{
        'Content-Type': 'application/json',
        if (_publishableKey.trim().isNotEmpty) 'apikey': _publishableKey.trim(),
      };
      final res = await _client
          .post(
            Uri.parse(_apiUrl.trim()),
            headers: headers,
            body: jsonEncode({
              'mode': 'tts',
              'text': cleaned,
              'voice': voice,
            }),
          )
          .timeout(timeout);
      if (res.statusCode < 200 || res.statusCode >= 300) {
        debugPrint('Gemini TTS HTTP ${res.statusCode}');
        return null;
      }
      final contentType = (res.headers['content-type'] ?? '').toLowerCase();
      if (!contentType.contains('audio/') || res.bodyBytes.length < 44) {
        return null;
      }
      return res.bodyBytes;
    } catch (e) {
      debugPrint('Gemini TTS unavailable, using device fallback: $e');
      return null;
    }
  }
}
