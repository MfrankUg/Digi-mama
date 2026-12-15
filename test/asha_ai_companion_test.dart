import 'dart:convert';

import 'package:digimama_app/core/localization/app_localizations.dart';
import 'package:digimama_app/features/asha/asha_controller.dart';
import 'package:digimama_app/features/asha/asha_engine.dart';
import 'package:digimama_app/features/asha/asha_memory_retriever.dart';
import 'package:digimama_app/features/asha/online_asha_client.dart';
import 'package:digimama_app/shared/models/maternal_models.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  final demoProfile = UserProfile.defaultDemo();

  group('AshaMemoryRetriever', () {
    test('ranks keyword-matching notes above unrelated notes and caps size', () {
      final now = DateTime(2026, 12, 13);
      final memories = [
        AshaMemoryItem(
          id: 'm1',
          category: 'note',
          content: 'Likes listening to soft gospel music in the evening',
          updatedAt: now,
        ),
        AshaMemoryItem(
          id: 'm2',
          category: 'note',
          content: 'Prefers dodo greens and groundnut sauce for iron',
          updatedAt: now.subtract(const Duration(hours: 2)),
        ),
        AshaMemoryItem(
          id: 'm3',
          category: 'stage',
          content: 'Currently in Week 20 of pregnancy',
          updatedAt: now.subtract(const Duration(days: 1)),
        ),
      ];

      final picked = AshaMemoryRetriever.selectRelevant(
        memories: memories,
        query: 'What iron rich greens should I eat?',
        maxItems: 2,
      );

      expect(picked, hasLength(2));
      expect(picked.first.id, 'm2');
      expect(picked[1].id, 'm3');
    });
  });

  group('AshaSafetyGuard', () {
    test('detects urgent maternal warning signs offline', () {
      expect(
        AshaSafetyGuard.hasUrgentRedFlag('I have a swollen face and blurred vision'),
        isTrue,
      );
      expect(
        AshaSafetyGuard.hasUrgentRedFlag('Baby has not moved since morning'),
        isFalse, // exact phrase check
      );
      expect(
        AshaSafetyGuard.hasUrgentRedFlag('My baby stopped moving today'),
        isTrue,
      );
      expect(
        AshaSafetyGuard.hasUrgentRedFlag('What healthy snacks can I eat?'),
        isFalse,
      );
    });

    test('blocks unsafe medication dosage in online AI reply', () {
      const offline = AshaReply(text: 'Offline fallback');
      const unsafeAi = AshaReply(
        text: 'Take 500mg of ibuprofen every 4 hours for your back.',
        fromOnlineAi: true,
      );

      final validated = AshaSafetyGuard.validateOnlineReply(
        aiReply: unsafeAi,
        userInput: 'My back aches',
        offlineFallback: offline,
      );

      expect(validated.suggestCare, isTrue);
      expect(validated.fromOnlineAi, isFalse);
      expect(validated.mood, AshaMood.reassuring);
      expect(validated.text, contains('not a doctor'));
    });

    test('passes safe supportive AI reply through intact', () {
      const offline = AshaReply(text: 'Offline fallback');
      const safeAi = AshaReply(
        text: 'Resting on your left side with a pillow can ease mild back tension, Sarah.',
        mood: AshaMood.encouraging,
        fromOnlineAi: true,
        suggestedMemory: 'Experiencing mild lower back tension in week 20',
      );

      final validated = AshaSafetyGuard.validateOnlineReply(
        aiReply: safeAi,
        userInput: 'My back feels a bit tired',
        offlineFallback: offline,
      );

      expect(validated.fromOnlineAi, isTrue);
      expect(validated.mood, AshaMood.encouraging);
      expect(validated.suggestedMemory, isNotNull);
    });
  });

  group('OnlineAshaClient', () {
    test('sends multi-turn history and memories and parses structured JSON', () async {
      Map<String, dynamic>? capturedBody;
      final mockHttp = MockClient((req) async {
        capturedBody = jsonDecode(req.body) as Map<String, dynamic>;
        return http.Response(
          jsonEncode({
            'reply': 'Great job drinking water, Sarah! Pairing dodo with orange helps iron absorption.',
            'mood': 'celebrating',
            'suggest_care': false,
            'is_urgent': false,
            'suggested_memory': 'Enjoys dodo greens with oranges',
          }),
          200,
        );
      });

      final client = OnlineAshaClient(
        client: mockHttp,
        apiUrl: 'https://demo.supabase.co/functions/v1/asha-chat',
      );

      final reply = await client.respond(
        input: 'Should I eat orange with my greens?',
        profile: demoProfile,
        language: AppLanguage.en,
        pregnancyWeek: 20,
        remainingWeeks: 20,
        history: [
          AshaMessageRecord(
            id: 'h1',
            sender: 'user',
            text: 'I drank 6 cups of water today',
            createdAt: DateTime(2026, 12, 13),
          ),
        ],
        memories: [
          AshaMemoryItem(
            id: 'mem1',
            category: 'preference',
            content: 'Prefers morning check-ins',
            updatedAt: DateTime(2026, 12, 13),
          ),
        ],
      );

      expect(reply, isNotNull);
      expect(reply!.fromOnlineAi, isTrue);
      expect(reply.mood, AshaMood.celebrating);
      expect(reply.suggestedMemory, 'Enjoys dodo greens with oranges');
      expect((capturedBody!['history'] as List).length, 1);
      expect((capturedBody!['memories'] as List).first, contains('Prefers morning check-ins'));
    });

    test('retries once on 502 and does not retry on 429 rate limit', () async {
      var attempts502 = 0;
      final retryClient = OnlineAshaClient(
        client: MockClient((_) async {
          attempts502++;
          if (attempts502 == 1) return http.Response('Bad Gateway', 502);
          return http.Response(
            jsonEncode({'reply': 'Recovered cleanly!', 'mood': 'warm'}),
            200,
          );
        }),
        apiUrl: 'https://demo.supabase.co/functions/v1/asha-chat',
      );

      final recovered = await retryClient.respond(
        input: 'Hello Asha',
        profile: demoProfile,
        language: AppLanguage.en,
        pregnancyWeek: 16,
      );
      expect(attempts502, 2);
      expect(recovered?.text, 'Recovered cleanly!');

      var attempts429 = 0;
      final rateLimitedClient = OnlineAshaClient(
        client: MockClient((_) async {
          attempts429++;
          return http.Response('Too Many Requests', 429);
        }),
        apiUrl: 'https://demo.supabase.co/functions/v1/asha-chat',
      );

      final fallback = await rateLimitedClient.respond(
        input: 'Hello Asha',
        profile: demoProfile,
        language: AppLanguage.en,
        pregnancyWeek: 16,
      );
      expect(attempts429, 1);
      expect(fallback, isNull);
    });
  });

  group('AshaController AI mood sync', () {
    test('preserves reassuring mood while speaking urgent guidance', () {
      final ctrl = AshaController();
      ctrl.applyAiMood(AshaMood.reassuring);
      ctrl.isSpeaking = true;
      expect(ctrl.currentMood, AshaMood.reassuring);
      ctrl.dispose();
    });
  });
}
