import 'dart:convert';
import '../../core/localization/tr.dart';

enum MaternalStage {
  pregnant('pregnant', 'I am pregnant'),
  postpartum('postpartum', 'I have recently given birth'),
  caringForBaby('caring_for_baby', 'I am caring for my baby'),
  information('information', 'I want maternal health info & support');

  const MaternalStage(this.code, this.label);
  final String code;
  final String label;

  static MaternalStage fromCode(String? code) {
    return MaternalStage.values.firstWhere(
      (s) => s.code == code,
      orElse: () => MaternalStage.pregnant,
    );
  }
}

enum TimeframeOption { month, week, trimester }

class UserProfile {
  const UserProfile({
    required this.id,
    required this.preferredName,
    required this.stage,
    this.estimatedDueDate,
    this.babyBirthDate,
    this.babyName,
    this.location = 'Kampala, Uganda',
    this.phone = '',
    this.languageCode = 'en',
    this.voiceEnabled = true,
    this.spokenGuidanceEnabled = true,
    this.voiceRemindersEnabled = false,
    this.highContrast = false,
    this.onboardingComplete = false,
    this.onboardingStep = 0,
  });

  final String id;
  final String preferredName;
  final MaternalStage stage;
  final DateTime? estimatedDueDate;
  final DateTime? babyBirthDate;
  final String? babyName;
  final String location;
  final String phone;
  final String languageCode;
  final bool voiceEnabled;
  final bool spokenGuidanceEnabled;
  final bool voiceRemindersEnabled;
  final bool highContrast;
  final bool onboardingComplete;
  final int onboardingStep;

  UserProfile copyWith({
    String? preferredName,
    MaternalStage? stage,
    DateTime? estimatedDueDate,
    bool clearDueDate = false,
    DateTime? babyBirthDate,
    bool clearBabyBirthDate = false,
    String? babyName,
    String? location,
    String? phone,
    String? languageCode,
    bool? voiceEnabled,
    bool? spokenGuidanceEnabled,
    bool? voiceRemindersEnabled,
    bool? highContrast,
    bool? onboardingComplete,
    int? onboardingStep,
  }) {
    return UserProfile(
      id: id,
      preferredName: preferredName ?? this.preferredName,
      stage: stage ?? this.stage,
      estimatedDueDate:
          clearDueDate ? null : (estimatedDueDate ?? this.estimatedDueDate),
      babyBirthDate:
          clearBabyBirthDate ? null : (babyBirthDate ?? this.babyBirthDate),
      babyName: babyName ?? this.babyName,
      location: location ?? this.location,
      phone: phone ?? this.phone,
      languageCode: languageCode ?? this.languageCode,
      voiceEnabled: voiceEnabled ?? this.voiceEnabled,
      spokenGuidanceEnabled:
          spokenGuidanceEnabled ?? this.spokenGuidanceEnabled,
      voiceRemindersEnabled:
          voiceRemindersEnabled ?? this.voiceRemindersEnabled,
      highContrast: highContrast ?? this.highContrast,
      onboardingComplete: onboardingComplete ?? this.onboardingComplete,
      onboardingStep: onboardingStep ?? this.onboardingStep,
    );
  }

  Map<String, Object?> toMap() => {
        'id': id,
        'preferred_name': preferredName,
        'stage': stage.code,
        'estimated_due_date': estimatedDueDate?.toIso8601String(),
        'baby_birth_date': babyBirthDate?.toIso8601String(),
        'baby_name': babyName,
        'location': location,
        'phone': phone,
        'language_code': languageCode,
        'voice_enabled': voiceEnabled ? 1 : 0,
        'spoken_guidance_enabled': spokenGuidanceEnabled ? 1 : 0,
        'voice_reminders_enabled': voiceRemindersEnabled ? 1 : 0,
        'high_contrast': highContrast ? 1 : 0,
        'onboarding_complete': onboardingComplete ? 1 : 0,
        'onboarding_step': onboardingStep,
      };

  factory UserProfile.fromMap(Map<String, Object?> map) => UserProfile(
        id: (map['id'] as String?) ?? 'primary-mother',
        preferredName: (map['preferred_name'] as String?) ?? 'Sarah',
        stage: MaternalStage.fromCode(map['stage'] as String?),
        estimatedDueDate: map['estimated_due_date'] != null
            ? DateTime.tryParse(map['estimated_due_date'] as String)
            : null,
        babyBirthDate: map['baby_birth_date'] != null
            ? DateTime.tryParse(map['baby_birth_date'] as String)
            : null,
        babyName: map['baby_name'] as String?,
        location: (map['location'] as String?) ?? 'Kampala, Uganda',
        phone: (map['phone'] as String?) ?? '',
        languageCode: (map['language_code'] as String?) ?? 'en',
        voiceEnabled: (map['voice_enabled'] as int?) != 0,
        spokenGuidanceEnabled: (map['spoken_guidance_enabled'] as int?) != 0,
        voiceRemindersEnabled: (map['voice_reminders_enabled'] as int?) == 1,
        highContrast: (map['high_contrast'] as int?) == 1,
        onboardingComplete: (map['onboarding_complete'] as int?) == 1,
        onboardingStep: (map['onboarding_step'] as int?) ?? 0,
      );

  static UserProfile defaultDemo({DateTime? now}) {
    final base = now ?? DateTime.now();
    // Default 24 weeks (168 days) remaining -> Week 16 matching the design reference
    return UserProfile(
      id: 'primary-mother',
      preferredName: 'Sarah',
      stage: MaternalStage.pregnant,
      estimatedDueDate: base.add(const Duration(days: 168)),
      location: 'Kampala, Uganda',
      phone: '+256 700 123 456',
      languageCode: 'en',
      voiceEnabled: true,
      spokenGuidanceEnabled: true,
      onboardingComplete: false,
      onboardingStep: 0,
    );
  }
}

/// Pure, clinically standard 280-day (40-week) gestational calculator.
/// Always communicates that dates are estimates.
class PregnancyCalculator {
  static const int totalGestationDays = 280;
  static const int totalGestationWeeks = 40;

  static PregnancyMetrics calculate({
    required DateTime estimatedDueDate,
    DateTime? referenceDate,
  }) {
    final now = referenceDate ?? DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final edd = DateTime(
      estimatedDueDate.year,
      estimatedDueDate.month,
      estimatedDueDate.day,
    );
    final rawRemainingDays = edd.difference(today).inDays;
    final remainingDays = rawRemainingDays.clamp(0, totalGestationDays);
    final completedDays = (totalGestationDays - remainingDays).clamp(0, totalGestationDays);
    final completedWeeks = (completedDays ~/ 7).clamp(1, totalGestationWeeks);
    final remainingWeeks = (totalGestationWeeks - completedWeeks).clamp(0, totalGestationWeeks);
    final progress = (completedDays / totalGestationDays).clamp(0.0, 1.0);
    final trimester = completedWeeks <= 13
        ? 1
        : completedWeeks <= 26
            ? 2
            : 3;

    return PregnancyMetrics(
      completedWeeks: completedWeeks,
      remainingWeeks: remainingWeeks,
      completedDays: completedDays,
      remainingDays: remainingDays,
      trimester: trimester,
      progress: progress,
      estimatedDueDate: edd,
    );
  }

  /// Calculates estimated due date from Last Menstrual Period (Naegele's rule: LMP + 280 days).
  static DateTime dueDateFromLmp(DateTime lmp) {
    return DateTime(lmp.year, lmp.month, lmp.day)
        .add(const Duration(days: totalGestationDays));
  }

  static String sizeComparisonForWeek(int week) {
    if (week <= 8) return tr('Size of a bean · ~1.6 cm');
    if (week <= 12) return tr('Size of a lime · ~5.4 cm');
    if (week <= 16) return tr('Size of an avocado · ~11.6 cm');
    if (week <= 20) return tr('Size of a sweet banana · ~16.4 cm');
    if (week <= 24) return tr('Size of an ear of maize · ~30 cm');
    if (week <= 28) return tr('Size of an eggplant · ~37.6 cm');
    if (week <= 32) return tr('Size of a squash · ~42.4 cm');
    if (week <= 36) return tr('Size of a papaya · ~47.4 cm');
    return tr('Size of a watermelon · ~50+ cm');
  }
}

class PregnancyMetrics {
  const PregnancyMetrics({
    required this.completedWeeks,
    required this.remainingWeeks,
    required this.completedDays,
    required this.remainingDays,
    required this.trimester,
    required this.progress,
    required this.estimatedDueDate,
  });

  final int completedWeeks;
  final int remainingWeeks;
  final int completedDays;
  final int remainingDays;
  final int trimester;
  final double progress;
  final DateTime estimatedDueDate;

  String get trimesterLabel => switch (trimester) {
        1 => '1st',
        2 => '2nd',
        _ => '3rd',
      };

  int get progressPercent => (progress * 100).round();
}

class BabyAgeCalculator {
  static BabyAgeMetrics calculate({
    required DateTime birthDate,
    DateTime? referenceDate,
  }) {
    final now = referenceDate ?? DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final dob = DateTime(birthDate.year, birthDate.month, birthDate.day);
    final days = today.difference(dob).inDays.clamp(0, 3650);
    final weeks = days ~/ 7;
    final months = days ~/ 30;
    final display = days < 28
        ? '$days days old'
        : months < 2
            ? '$weeks weeks old'
            : '$months months old';
    return BabyAgeMetrics(
      ageInDays: days,
      ageInWeeks: weeks,
      ageInMonths: months,
      displayAge: display,
    );
  }
}

class BabyAgeMetrics {
  const BabyAgeMetrics({
    required this.ageInDays,
    required this.ageInWeeks,
    required this.ageInMonths,
    required this.displayAge,
  });

  final int ageInDays;
  final int ageInWeeks;
  final int ageInMonths;
  final String displayAge;
}

class BabyGrowthRecord {
  const BabyGrowthRecord({
    required this.id,
    required this.recordedAt,
    required this.weightKg,
    required this.heightCm,
    this.headCircumferenceCm,
    this.notes = '',
  });

  final String id;
  final DateTime recordedAt;
  final double weightKg;
  final double heightCm;
  final double? headCircumferenceCm;
  final String notes;

  Map<String, Object?> toMap() => {
        'id': id,
        'recorded_at': recordedAt.toIso8601String(),
        'weight_kg': weightKg,
        'height_cm': heightCm,
        'head_circumference_cm': headCircumferenceCm,
        'notes': notes,
      };

  factory BabyGrowthRecord.fromMap(Map<String, Object?> map) =>
      BabyGrowthRecord(
        id: map['id'] as String,
        recordedAt: DateTime.parse(map['recorded_at'] as String),
        weightKg: (map['weight_kg'] as num).toDouble(),
        heightCm: (map['height_cm'] as num).toDouble(),
        headCircumferenceCm: (map['head_circumference_cm'] as num?)?.toDouble(),
        notes: (map['notes'] as String?) ?? '',
      );
}

enum AppointmentStatus { completed, nextUp, upcoming }

class AppointmentRecord {
  const AppointmentRecord({
    required this.id,
    required this.title,
    required this.timingLabel,
    this.scheduledAt,
    required this.status,
    required this.facility,
    required this.nextAction,
    required this.detail,
    this.questions = const [],
  });

  final String id;
  final String title;
  final String timingLabel;
  final DateTime? scheduledAt;
  final AppointmentStatus status;
  final String facility;
  final String nextAction;
  final String detail;
  final List<String> questions;

  Map<String, Object?> toMap() => {
        'id': id,
        'title': title,
        'timing_label': timingLabel,
        'scheduled_at': scheduledAt?.toIso8601String(),
        'status': status.name,
        'facility': facility,
        'next_action': nextAction,
        'detail': detail,
        'questions_json': jsonEncode(questions),
      };

  factory AppointmentRecord.fromMap(Map<String, Object?> map) {
    final rawQ = map['questions_json'] as String?;
    final questions = rawQ != null
        ? List<String>.from(jsonDecode(rawQ) as List)
        : const <String>[];
    return AppointmentRecord(
      id: map['id'] as String,
      title: map['title'] as String,
      timingLabel: map['timing_label'] as String,
      scheduledAt: map['scheduled_at'] != null
          ? DateTime.tryParse(map['scheduled_at'] as String)
          : null,
      status: AppointmentStatus.values.firstWhere(
        (s) => s.name == map['status'],
        orElse: () => AppointmentStatus.upcoming,
      ),
      facility: map['facility'] as String,
      nextAction: map['next_action'] as String,
      detail: map['detail'] as String,
      questions: questions,
    );
  }
}

class NutritionLogRecord {
  const NutritionLogRecord({
    required this.id,
    required this.loggedAt,
    required this.mealType,
    required this.foodSummary,
    required this.ironFolateTaken,
  });

  final String id;
  final DateTime loggedAt;
  final String mealType;
  final String foodSummary;
  final bool ironFolateTaken;

  Map<String, Object?> toMap() => {
        'id': id,
        'logged_at': loggedAt.toIso8601String(),
        'meal_type': mealType,
        'food_summary': foodSummary,
        'iron_folate_taken': ironFolateTaken ? 1 : 0,
      };

  factory NutritionLogRecord.fromMap(Map<String, Object?> map) =>
      NutritionLogRecord(
        id: map['id'] as String,
        loggedAt: DateTime.parse(map['logged_at'] as String),
        mealType: map['meal_type'] as String,
        foodSummary: map['food_summary'] as String,
        ironFolateTaken: (map['iron_folate_taken'] as int?) == 1,
      );
}

class AshaMessageRecord {
  const AshaMessageRecord({
    required this.id,
    required this.sender,
    required this.text,
    required this.createdAt,
    this.suggestCare = false,
    this.isUrgent = false,
    this.screenContext = 'asha',
  });

  final String id;
  final String sender; // 'asha' or 'user'
  final String text;
  final DateTime createdAt;
  final bool suggestCare;
  final bool isUrgent;
  final String screenContext;

  Map<String, Object?> toMap() => {
        'id': id,
        'sender': sender,
        'text': text,
        'created_at': createdAt.toIso8601String(),
        'suggest_care': suggestCare ? 1 : 0,
        'is_urgent': isUrgent ? 1 : 0,
        'screen_context': screenContext,
      };

  factory AshaMessageRecord.fromMap(Map<String, Object?> map) =>
      AshaMessageRecord(
        id: map['id'] as String,
        sender: map['sender'] as String,
        text: map['text'] as String,
        createdAt: DateTime.parse(map['created_at'] as String),
        suggestCare: (map['suggest_care'] as int?) == 1,
        isUrgent: (map['is_urgent'] as int?) == 1,
        screenContext: (map['screen_context'] as String?) ?? 'asha',
      );
}

class OfflineSyncItem {
  const OfflineSyncItem({
    required this.id,
    required this.entityType,
    required this.entityId,
    required this.action,
    required this.payloadJson,
    required this.status, // pending, failed, synced
    required this.retryCount,
    required this.createdAt,
  });

  final String id;
  final String entityType;
  final String entityId;
  final String action;
  final String payloadJson;
  final String status;
  final int retryCount;
  final DateTime createdAt;

  Map<String, Object?> toMap() => {
        'id': id,
        'entity_type': entityType,
        'entity_id': entityId,
        'action': action,
        'payload_json': payloadJson,
        'status': status,
        'retry_count': retryCount,
        'created_at': createdAt.toIso8601String(),
      };

  factory OfflineSyncItem.fromMap(Map<String, Object?> map) => OfflineSyncItem(
        id: map['id'] as String,
        entityType: map['entity_type'] as String,
        entityId: map['entity_id'] as String,
        action: map['action'] as String,
        payloadJson: map['payload_json'] as String,
        status: map['status'] as String,
        retryCount: (map['retry_count'] as int?) ?? 0,
        createdAt: DateTime.parse(map['created_at'] as String),
      );
}

class InsightArticle {
  const InsightArticle({
    required this.id,
    required this.title,
    required this.summary,
    required this.imageAsset,
    required this.tintStartHex,
    required this.category,
    required this.fullGuidance,
    required this.localTip,
    this.urgentNote,
  });

  final String id;
  final String title;
  final String summary;
  final String imageAsset;
  final int tintStartHex;
  final String category;
  final String fullGuidance;
  final String localTip;
  final String? urgentNote;
}

class CareProviderProfile {
  const CareProviderProfile({
    required this.id,
    required this.name,
    required this.specialty,
    required this.facility,
    required this.location,
    required this.experience,
    required this.type,
    required this.verified,
    required this.availableLabel,
    required this.consultationModes,
    required this.imageAsset,
    required this.bio,
    this.phone = '+256 414 000 000',
  });

  final String id;
  final String name;
  final String specialty;
  final String facility;
  final String location;
  final String experience;
  final String type; // Doctor, Midwife, Clinic, Hospital, CHW
  final bool verified;
  final String availableLabel;
  final List<String> consultationModes;
  final String imageAsset;
  final String bio;
  final String phone;
}

/// Editable local memory item stored in Asha's Notebook ("What I remember about you").
class AshaMemoryItem {
  const AshaMemoryItem({
    required this.id,
    required this.category,
    required this.content,
    required this.updatedAt,
  });

  final String id;
  final String category; // stage, visit, preference, care, note
  final String content;
  final DateTime updatedAt;

  AshaMemoryItem copyWith({
    String? category,
    String? content,
    DateTime? updatedAt,
  }) {
    return AshaMemoryItem(
      id: id,
      category: category ?? this.category,
      content: content ?? this.content,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, Object?> toMap() => {
        'id': id,
        'category': category,
        'content': content,
        'updated_at': updatedAt.toIso8601String(),
      };

  factory AshaMemoryItem.fromMap(Map<String, Object?> map) => AshaMemoryItem(
        id: map['id'] as String,
        category: (map['category'] as String?) ?? 'note',
        content: map['content'] as String,
        updatedAt: DateTime.tryParse((map['updated_at'] as String?) ?? '') ??
            DateTime.now(),
      );
}

/// Locally saved emergency contact of a close loved one for one-tap SOS calling.
class EmergencyContact {
  const EmergencyContact({
    required this.id,
    required this.name,
    required this.relationship,
    required this.phone,
    required this.createdAt,
  });

  final String id;
  final String name;
  final String relationship;
  final String phone;
  final DateTime createdAt;

  EmergencyContact copyWith({
    String? name,
    String? relationship,
    String? phone,
  }) {
    return EmergencyContact(
      id: id,
      name: name ?? this.name,
      relationship: relationship ?? this.relationship,
      phone: phone ?? this.phone,
      createdAt: createdAt,
    );
  }

  Map<String, Object?> toMap() => {
        'id': id,
        'name': name,
        'relationship': relationship,
        'phone': phone,
        'created_at': createdAt.toIso8601String(),
      };

  factory EmergencyContact.fromMap(Map<String, Object?> map) =>
      EmergencyContact(
        id: map['id'] as String,
        name: map['name'] as String,
        relationship: (map['relationship'] as String?) ?? 'Loved one',
        phone: map['phone'] as String,
        createdAt: DateTime.tryParse((map['created_at'] as String?) ?? '') ??
            DateTime.now(),
      );
}
