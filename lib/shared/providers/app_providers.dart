import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';
import '../data/pregnancy_week_guide.dart';
import '../../core/localization/tr.dart';
import '../../core/database/digimama_database.dart';
import '../../core/localization/app_localizations.dart';
import '../../core/notifications/antenatal_reminder_planner.dart';
import '../../core/notifications/local_reminder_service.dart';
import '../../core/offline/hybrid_connectivity.dart';
import '../../core/offline/sync_service.dart';
import '../../core/security/secure_vault_service.dart';
import '../../core/voice/voice_engine.dart';
import '../../features/asha/asha_controller.dart';
import '../../features/asha/asha_engine.dart';
import '../../features/asha/asha_memory_retriever.dart';
import '../../features/asha/online_asha_client.dart';
import '../models/maternal_models.dart';

const _uuid = Uuid();

final databaseProvider = Provider<DigiMamaDatabase>((ref) {
  return DigiMamaDatabase.instance;
});

final secureVaultProvider = Provider<SecureVaultService>((ref) {
  return SecureVaultService();
});

final reminderServiceProvider = Provider<LocalReminderService>((ref) {
  return LocalReminderService.instance;
});

final connectivityMonitorProvider = Provider<HybridConnectivityMonitor>((
  ref,
) {
  return HybridConnectivityMonitor();
});

final isOnlineProvider = StreamProvider<bool>((ref) {
  return ref.watch(connectivityMonitorProvider).watchIsOnline();
});

final onlineAshaClientProvider = Provider<OnlineAshaClient>((ref) {
  return OnlineAshaClient();
});

final syncServiceProvider = Provider<OfflineSyncService>((ref) {
  final service = OfflineSyncService(database: ref.watch(databaseProvider))
    ..startAutoSync();
  ref.onDispose(service.dispose);
  return service;
});

final voiceEngineProvider = Provider<VoiceEngineAdapter>((ref) {
  return LocalVoiceEngine();
});

// --- Profile & Language State ---
class UserProfileNotifier extends StateNotifier<UserProfile> {
  UserProfileNotifier(this._db, this._sync) : super(UserProfile.defaultDemo()) {
    load();
  }

  final DigiMamaDatabase _db;
  final OfflineSyncService _sync;

  Future<void> load() async {
    final loaded = await _db.getProfile();
    if (mounted) state = loaded;
  }

  Future<void> updateProfile(UserProfile updated) async {
    state = updated;
    await _db.saveProfile(updated);
    await _sync.enqueueMutation(
      entityType: 'user_profile',
      entityId: updated.id,
      action: 'upsert',
      payload: updated.toMap(),
    );
  }

  Future<void> setLanguage(AppLanguage language) async {
    await updateProfile(state.copyWith(languageCode: language.code));
  }

  Future<void> completeOnboarding() async {
    await updateProfile(
      state.copyWith(onboardingComplete: true, onboardingStep: 6),
    );
  }

  Future<void> resetAllData() async {
    await _db.deleteAllUserData();
    await load();
  }
}

final userProfileProvider =
    StateNotifierProvider<UserProfileNotifier, UserProfile>((ref) {
      return UserProfileNotifier(
        ref.watch(databaseProvider),
        ref.watch(syncServiceProvider),
      );
    });

final appLanguageProvider = Provider<AppLanguage>((ref) {
  final profile = ref.watch(userProfileProvider);
  return AppLanguage.fromCode(profile.languageCode);
});

final appStringsProvider = Provider<AppStrings>((ref) {
  return AppStrings(ref.watch(appLanguageProvider));
});

final pregnancyMetricsProvider = Provider<PregnancyMetrics>((ref) {
  final profile = ref.watch(userProfileProvider);
  final edd =
      profile.estimatedDueDate ?? DateTime.now().add(const Duration(days: 168));
  return PregnancyCalculator.calculate(estimatedDueDate: edd);
});

/// Pregnant (by week), after birth (baby's age, up to 1 year), or not set.
final journeyStatusProvider = Provider<JourneyStatus>((ref) {
  final profile = ref.watch(userProfileProvider);
  // Re-check daily so the week moves forward on its own.
  ref.watch(reminderClockProvider);
  return JourneyStatus.from(
    stage: profile.stage,
    dueDate: profile.estimatedDueDate,
    birthDate: profile.babyBirthDate,
  );
});

/// True once the mother has told Asha how far along she is.
final hasDueDateProvider = Provider<bool>((ref) {
  return ref.watch(userProfileProvider).estimatedDueDate != null;
});

final timeframeProvider = StateProvider<TimeframeOption>((ref) {
  return TimeframeOption.month;
});

// --- Appointments / CareLoop ---
class AppointmentsNotifier extends StateNotifier<List<AppointmentRecord>> {
  AppointmentsNotifier(this._db, this._sync, this._reminders)
    : super(const []) {
    load();
  }

  final DigiMamaDatabase _db;
  final OfflineSyncService _sync;
  final LocalReminderService _reminders;

  Future<void> load() async {
    final items = await _db.getAppointments();
    if (mounted) state = items;
  }

  Future<void> addAppointment({
    required String title,
    required String facility,
    required String timingLabel,
    DateTime? scheduledAt,
    String detail = 'Scheduled via DigiMama CareLoop.',
    List<String> questions = const [],
  }) async {
    final record = AppointmentRecord(
      id: _uuid.v4(),
      title: title,
      timingLabel: timingLabel,
      scheduledAt: scheduledAt ?? DateTime.now().add(const Duration(days: 2)),
      status: AppointmentStatus.nextUp,
      facility: facility,
      nextAction: 'Prepare questions for midwife',
      detail: detail,
      questions: questions,
    );
    await _db.upsertAppointment(record);
    await _sync.enqueueMutation(
      entityType: 'appointment',
      entityId: record.id,
      action: 'create',
      payload: record.toMap(),
    );
    if (record.scheduledAt != null) {
      final plan = LocalReminderService.buildAppointmentReminder(
        id: record.id.hashCode & 0x7FFFFFFF,
        appointmentTitle: record.title,
        facility: record.facility,
        appointmentTime: record.scheduledAt!,
      );
      await _reminders.scheduleReminder(plan);
    }
    await load();
  }

  Future<void> markCompleted(AppointmentRecord record) async {
    final updated = AppointmentRecord(
      id: record.id,
      title: record.title,
      timingLabel: 'Completed',
      scheduledAt: record.scheduledAt,
      status: AppointmentStatus.completed,
      facility: record.facility,
      nextAction: 'Maternity card updated',
      detail: record.detail,
      questions: record.questions,
    );
    await _db.upsertAppointment(updated);
    await load();
  }
}

final appointmentsProvider =
    StateNotifierProvider<AppointmentsNotifier, List<AppointmentRecord>>((ref) {
      return AppointmentsNotifier(
        ref.watch(databaseProvider),
        ref.watch(syncServiceProvider),
        ref.watch(reminderServiceProvider),
      );
    });

// --- Baby Growth Tracker ---
class BabyGrowthNotifier extends StateNotifier<List<BabyGrowthRecord>> {
  BabyGrowthNotifier(this._db, this._sync) : super(const []) {
    load();
  }

  final DigiMamaDatabase _db;
  final OfflineSyncService _sync;

  Future<void> load() async {
    final items = await _db.getGrowthRecords();
    if (mounted) state = items;
  }

  Future<void> addRecord({
    required double weightKg,
    required double heightCm,
    double? headCircumferenceCm,
    String notes = '',
  }) async {
    final record = BabyGrowthRecord(
      id: _uuid.v4(),
      recordedAt: DateTime.now(),
      weightKg: weightKg,
      heightCm: heightCm,
      headCircumferenceCm: headCircumferenceCm,
      notes: notes,
    );
    await _db.addGrowthRecord(record);
    await _sync.enqueueMutation(
      entityType: 'baby_growth',
      entityId: record.id,
      action: 'create',
      payload: record.toMap(),
    );
    await load();
  }
}

final babyGrowthProvider =
    StateNotifierProvider<BabyGrowthNotifier, List<BabyGrowthRecord>>((ref) {
      return BabyGrowthNotifier(
        ref.watch(databaseProvider),
        ref.watch(syncServiceProvider),
      );
    });

// --- Nutrition & Hydration ---
class NutritionNotifier extends StateNotifier<List<NutritionLogRecord>> {
  NutritionNotifier(this._db) : super(const []) {
    load();
  }

  final DigiMamaDatabase _db;

  Future<void> load() async {
    final items = await _db.getNutritionLogs();
    if (mounted) state = items;
  }

  Future<void> addMeal({
    required String mealType,
    required String foodSummary,
    required bool ironFolateTaken,
  }) async {
    final record = NutritionLogRecord(
      id: _uuid.v4(),
      loggedAt: DateTime.now(),
      mealType: mealType,
      foodSummary: foodSummary,
      ironFolateTaken: ironFolateTaken,
    );
    await _db.addNutritionLog(record);
    await load();
  }
}

final nutritionLogsProvider =
    StateNotifierProvider<NutritionNotifier, List<NutritionLogRecord>>((ref) {
      return NutritionNotifier(ref.watch(databaseProvider));
    });

class HydrationNotifier extends StateNotifier<int> {
  HydrationNotifier(this._db) : super(3) {
    load();
  }

  final DigiMamaDatabase _db;
  String get _todayKey => DateFormat('yyyy-MM-dd').format(DateTime.now());

  Future<void> load() async {
    final cups = await _db.getHydrationCups(_todayKey);
    if (mounted) state = cups;
  }

  Future<void> addCup() async {
    final next = (state + 1).clamp(0, 16);
    state = next;
    await _db.setHydrationCups(_todayKey, next);
  }

  Future<void> removeCup() async {
    final next = (state - 1).clamp(0, 16);
    state = next;
    await _db.setHydrationCups(_todayKey, next);
  }
}

final hydrationCupsProvider = StateNotifierProvider<HydrationNotifier, int>((
  ref,
) {
  return HydrationNotifier(ref.watch(databaseProvider));
});

// --- Asha Conversation ---
class AshaChatStatus {
  const AshaChatStatus({
    this.isLoading = false,
    this.lastReplyFromOnlineAi = false,
    this.lastMood,
    this.suggestedMemory,
    this.statusNote,
  });

  final bool isLoading;
  final bool lastReplyFromOnlineAi;
  final AshaMood? lastMood;
  final String? suggestedMemory;
  final String? statusNote;

  AshaChatStatus copyWith({
    bool? isLoading,
    bool? lastReplyFromOnlineAi,
    AshaMood? lastMood,
    String? suggestedMemory,
    bool clearSuggestedMemory = false,
    String? statusNote,
    bool clearStatusNote = false,
  }) {
    return AshaChatStatus(
      isLoading: isLoading ?? this.isLoading,
      lastReplyFromOnlineAi:
          lastReplyFromOnlineAi ?? this.lastReplyFromOnlineAi,
      lastMood: lastMood ?? this.lastMood,
      suggestedMemory: clearSuggestedMemory
          ? null
          : (suggestedMemory ?? this.suggestedMemory),
      statusNote: clearStatusNote ? null : (statusNote ?? this.statusNote),
    );
  }
}

final ashaChatStatusProvider = StateProvider<AshaChatStatus>(
  (ref) => const AshaChatStatus(),
);

class AshaChatNotifier extends StateNotifier<List<AshaMessageRecord>> {
  AshaChatNotifier(this._db, this._ref) : super(const []) {
    load();
  }

  final DigiMamaDatabase _db;
  final Ref _ref;

  Future<void> load() async {
    final items = await _db.getAshaMessages();
    if (mounted) state = items;
  }

  Future<AshaMessageRecord> sendMessage(
    String text, {
    String? presetReply,
    bool presetSuggestCare = false,
  }) async {
    final cleaned = text.trim();
    final priorHistory = List<AshaMessageRecord>.of(state);
    final now = DateTime.now();

    _ref.read(ashaChatStatusProvider.notifier).state = _ref
        .read(ashaChatStatusProvider)
        .copyWith(
          isLoading: true,
          clearSuggestedMemory: true,
          clearStatusNote: true,
        );

    final userMsg = AshaMessageRecord(
      id: '${now.millisecondsSinceEpoch}-u',
      sender: 'user',
      text: cleaned,
      createdAt: now,
    );
    await _db.addAshaMessage(userMsg);
    if (mounted) state = [...state, userMsg];

    final profile = _ref.read(userProfileProvider);
    final language = _ref.read(appLanguageProvider);
    final metrics = _ref.read(pregnancyMetricsProvider);

    // Layer 1: Always run offline safety & intent evaluation first (<5ms).
    final offlineReply = presetReply != null
        ? AshaReply(text: presetReply, suggestCare: presetSuggestCare)
        : AshaCompanionEngine.respond(
            input: cleaned,
            profile: profile,
            language: language,
            pregnancyWeek: metrics.completedWeeks,
          );

    // Layer 2 & 3: Upgrade non-urgent messages to online AI with multi-turn
    // history + relevant Notebook memories, then validate with AshaSafetyGuard.
    AshaReply reply = offlineReply;
    String? statusNote;
    if (presetReply == null && !offlineReply.isUrgent) {
      final onlineClient = _ref.read(onlineAshaClientProvider);
      if (onlineClient.isConfigured) {
        final isOnline =
            _ref.read(isOnlineProvider).valueOrNull ??
            await _ref.read(connectivityMonitorProvider).checkIsOnline();
        if (isOnline) {
          final memories = AshaMemoryRetriever.selectRelevant(
            memories: _ref.read(ashaMemoriesProvider),
            query: cleaned,
          );
          final cloudReply = await onlineClient.respond(
            input: cleaned,
            profile: profile,
            language: language,
            pregnancyWeek: metrics.completedWeeks,
            remainingWeeks: metrics.remainingWeeks,
            history: priorHistory,
            memories: memories,
          );
          if (cloudReply != null) {
            reply = AshaSafetyGuard.validateOnlineReply(
              aiReply: cloudReply,
              userInput: cleaned,
              offlineFallback: offlineReply,
            );
          } else {
            statusNote = 'Using offline companion while cloud AI is busy.';
          }
        }
      }
    }

    final ashaMsg = AshaMessageRecord(
      id: '${now.millisecondsSinceEpoch}-a',
      sender: 'asha',
      text: reply.text,
      createdAt: now.add(const Duration(milliseconds: 50)),
      suggestCare: reply.suggestCare,
      isUrgent: reply.isUrgent,
    );
    await _db.addAshaMessage(ashaMsg);
    await load();

    _ref.read(ashaChatStatusProvider.notifier).state = AshaChatStatus(
      isLoading: false,
      lastReplyFromOnlineAi: reply.fromOnlineAi,
      lastMood: reply.mood,
      suggestedMemory: reply.suggestedMemory,
      statusNote: statusNote,
    );

    return ashaMsg;
  }

  Future<void> clearChat() async {
    await _db.clearAshaMessages();
    state = const [];
    _ref.read(ashaChatStatusProvider.notifier).state = const AshaChatStatus();
  }
}

final ashaChatProvider =
    StateNotifierProvider<AshaChatNotifier, List<AshaMessageRecord>>((ref) {
      return AshaChatNotifier(ref.watch(databaseProvider), ref);
    });

// --- Asha's Editable Memory Notebook (Tolan-rebuilt pattern) ---
class AshaMemoriesNotifier extends StateNotifier<List<AshaMemoryItem>> {
  AshaMemoriesNotifier(this._db) : super(const []) {
    load();
  }

  final DigiMamaDatabase _db;

  Future<void> load() async {
    final items = await _db.getAshaMemories();
    if (mounted) state = items;
  }

  Future<void> addMemory({
    required String category,
    required String content,
  }) async {
    final cleaned = content.trim();
    if (cleaned.isEmpty) return;
    final item = AshaMemoryItem(
      id: _uuid.v4(),
      category: category,
      content: cleaned,
      updatedAt: DateTime.now(),
    );
    await _db.upsertAshaMemory(item);
    await load();
  }

  Future<void> updateMemory(
    AshaMemoryItem item, {
    String? category,
    String? content,
  }) async {
    final updated = item.copyWith(
      category: category ?? item.category,
      content: content?.trim() ?? item.content,
      updatedAt: DateTime.now(),
    );
    await _db.upsertAshaMemory(updated);
    await load();
  }

  Future<void> deleteMemory(String id) async {
    await _db.deleteAshaMemory(id);
    await load();
  }
}

final ashaMemoriesProvider =
    StateNotifierProvider<AshaMemoriesNotifier, List<AshaMemoryItem>>((ref) {
      return AshaMemoriesNotifier(ref.watch(databaseProvider));
    });

// --- Learning Progress ---
class LearningProgressNotifier extends StateNotifier<Set<String>> {
  LearningProgressNotifier(this._db) : super(const {}) {
    load();
  }

  final DigiMamaDatabase _db;

  Future<void> load() async {
    final ids = await _db.getCompletedLessonIds();
    if (mounted) state = ids;
  }

  Future<void> markCompleted(String lessonId) async {
    await _db.markLessonCompleted(lessonId);
    state = {...state, lessonId};
  }
}

final learningProgressProvider =
    StateNotifierProvider<LearningProgressNotifier, Set<String>>((ref) {
      return LearningProgressNotifier(ref.watch(databaseProvider));
    });

// --- Voice Language Packs ---
class VoicePacksNotifier extends StateNotifier<List<VoiceLanguagePack>> {
  VoicePacksNotifier() : super(VoiceLanguagePack.catalog());

  Future<void> startSimulatedPackInstall(String packId) async {
    state = [
      for (final p in state)
        if (p.id == packId)
          p.copyWith(
            status: VoicePackStatus.downloading,
            downloadProgress: 0.35,
          )
        else
          p,
    ];
    await Future<void>.delayed(const Duration(milliseconds: 500));
    if (!mounted) return;
    state = [
      for (final p in state)
        if (p.id == packId)
          p.copyWith(status: VoicePackStatus.installed, downloadProgress: 1.0)
        else
          p,
    ];
  }

  void removePack(String packId) {
    state = [
      for (final p in state)
        if (p.id == packId && p.status != VoicePackStatus.bundledCore)
          p.copyWith(status: VoicePackStatus.notDownloaded, downloadProgress: 0)
        else
          p,
    ];
  }
}

final voicePacksProvider =
    StateNotifierProvider<VoicePacksNotifier, List<VoiceLanguagePack>>((ref) {
      return VoicePacksNotifier();
    });

// --- SOS Loved-One Emergency Contacts ---
class EmergencyContactsNotifier extends StateNotifier<List<EmergencyContact>> {
  EmergencyContactsNotifier(this._db) : super(const []) {
    load();
  }

  final DigiMamaDatabase _db;

  Future<void> load() async {
    final items = await _db.getEmergencyContacts();
    if (mounted) state = items;
  }

  Future<EmergencyContact> saveContact({
    String? existingId,
    required String name,
    required String relationship,
    required String phone,
  }) async {
    final contact = EmergencyContact(
      id: existingId ?? _uuid.v4(),
      name: name.trim(),
      relationship: relationship.trim().isEmpty
          ? 'Loved one'
          : relationship.trim(),
      phone: phone.trim(),
      createdAt: DateTime.now(),
    );
    await _db.upsertEmergencyContact(contact);
    await load();
    return contact;
  }

  Future<void> deleteContact(String id) async {
    await _db.deleteEmergencyContact(id);
    await load();
  }
}

final emergencyContactsProvider =
    StateNotifierProvider<EmergencyContactsNotifier, List<EmergencyContact>>((
      ref,
    ) {
      return EmergencyContactsNotifier(ref.watch(databaseProvider));
    });

// --- Antenatal reminders ---

/// Ticks once a minute so reminder plans roll forward while the app is open.
final reminderClockProvider = StreamProvider<DateTime>((ref) async* {
  yield DateTime.now();
  yield* Stream.periodic(const Duration(minutes: 1), (_) => DateTime.now());
});

/// Whether the mother has allowed gentle check-ins / reminders.
final remindersEnabledProvider = Provider<bool>((ref) {
  return ref.watch(userProfileProvider).voiceRemindersEnabled;
});

/// Antenatal reminders for the next 7 days, from pregnancy week & visits.
final antenatalRemindersProvider = Provider<List<ScheduledReminderPlan>>((ref) {
  if (!ref.watch(remindersEnabledProvider)) return const [];
  final profile = ref.watch(userProfileProvider);
  final appointments = ref.watch(appointmentsProvider);
  // Re-plan hourly; the minute ticker would otherwise rebuild constantly.
  final tick = ref.watch(reminderClockProvider).valueOrNull ?? DateTime.now();
  final now = DateTime(tick.year, tick.month, tick.day, tick.hour);
  final journey = ref.watch(journeyStatusProvider);
  // Reminder text is written in the mother's language.
  currentAppLanguage = ref.watch(appLanguageProvider);
  return AntenatalReminderPlanner.plan(
    now: now,
    isPregnant: profile.stage == MaternalStage.pregnant,
    babyBirthDate: journey.isPostpartum ? journey.birthDate : null,
    // No pregnancy reminders until the mother tells Asha how far along she is.
    estimatedDueDate: profile.estimatedDueDate,
    visits: [
      for (final a in appointments)
        if (a.status != AppointmentStatus.completed && a.scheduledAt != null)
          (title: a.title, facility: a.facility, at: a.scheduledAt!),
    ],
  );
});

/// Set to a plan to pop it immediately (e.g. "Preview a reminder").
final manualReminderProvider = StateProvider<ScheduledReminderPlan?>(
  (ref) => null,
);
