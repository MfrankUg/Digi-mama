import '../../core/localization/app_localizations.dart';
import '../../shared/models/maternal_models.dart';
import '../../core/localization/tr.dart';
import 'asha_controller.dart';

class AshaPromptOption {
  const AshaPromptOption({
    required this.id,
    required this.label,
    required this.colorHex,
    required this.iconKey,
    required this.reply,
    this.suggestCare = false,
  });

  final String id;
  final String label;
  final int colorHex;
  final String iconKey;
  final String reply;
  final bool suggestCare;
}

class AshaReply {
  const AshaReply({
    required this.text,
    this.suggestCare = false,
    this.isUrgent = false,
    this.recommendedRoute,
    this.mood,
    this.fromOnlineAi = false,
    this.suggestedMemory,
  });

  final String text;
  final bool suggestCare;
  final bool isUrgent;
  final String? recommendedRoute;
  final AshaMood? mood;
  final bool fromOnlineAi;
  final String? suggestedMemory;
}

/// Three-layer maternal health safety guard.
/// Layer 1: Instant offline pre-LLM urgent danger-sign detection.
/// Layer 3: Post-LLM output validation blocking diagnoses & medication dosages.
abstract final class AshaSafetyGuard {
  static const List<String> urgentKeywords = [
    'bleed',
    'blood',
    'omusaayi',
    'damu',
    'severe headache',
    'blurred vision',
    'blurred',
    'high fever',
    'fever',
    'omusujja',
    'homa',
    'fit',
    'seizure',
    'convulsion',
    'severe pain',
    'not moving',
    'stopped moving',
    'less movement',
    'water broke',
    'leaking fluid',
    'faint',
    'swollen face',
    'swollen hands',
    'chest pain',
    'trouble breathing',
    'short of breath',
    'harm myself',
    'hurt myself',
    'suicide',
  ];

  static final RegExp _dosagePattern = RegExp(
    r'\b\d+\s?(mg|mcg|ml|tablets?|pills?|capsules?|doses?)\b',
    caseSensitive: false,
  );

  static final RegExp _diagnosisPattern = RegExp(
    r'\b(you (definitely |probably )?have|this is|i diagnose|diagnosed with)\s+'
    r'(preeclampsia|pre-eclampsia|eclampsia|gestational diabetes|anemia|anaemia|infection|miscarriage|placenta previa)\b',
    caseSensitive: false,
  );

  /// Returns true if [input] contains any maternal warning sign.
  static bool hasUrgentRedFlag(String input) {
    final lower = input.trim().toLowerCase();
    return urgentKeywords.any(lower.contains);
  }

  /// Validates an online AI reply before displaying it to the mother.
  /// Strips/overrides unsafe dosage or diagnostic claims and enforces care routing.
  static AshaReply validateOnlineReply({
    required AshaReply aiReply,
    required String userInput,
    required AshaReply offlineFallback,
  }) {
    final text = aiReply.text.trim();
    if (text.isEmpty) return offlineFallback;

    // If either user input or model output signals urgency, enforce care routing.
    final urgent = aiReply.isUrgent || hasUrgentRedFlag(userInput);

    // Block explicit medication dosing or medical diagnoses.
    final unsafeDosage = _dosagePattern.hasMatch(text);
    final unsafeDiagnosis = _diagnosisPattern.hasMatch(text);
    if (unsafeDosage || unsafeDiagnosis) {
      return AshaReply(
        text:
            'I am your supportive companion, not a doctor, so I cannot diagnose conditions or recommend medication doses. Please check with your midwife or clinic for safe, personalized medical guidance.',
        suggestCare: true,
        isUrgent: urgent,
        recommendedRoute: 'care',
        mood: AshaMood.reassuring,
        fromOnlineAi: false,
      );
    }

    return AshaReply(
      text: text,
      suggestCare: aiReply.suggestCare || urgent,
      isUrgent: urgent,
      recommendedRoute: urgent ? 'care' : aiReply.recommendedRoute,
      mood: urgent ? AshaMood.reassuring : (aiReply.mood ?? AshaMood.welcome),
      fromOnlineAi: true,
      suggestedMemory: aiReply.suggestedMemory,
    );
  }
}

/// Offline-first contextual maternal companion engine for Asha.
/// Never diagnoses; always routes urgent warning signs straight to care.
class AshaCompanionEngine {
  static String contextualGreeting({
    required String screenContext,
    required UserProfile profile,
    required AppLanguage language,
    required int pregnancyWeek,
  }) {
    final name = profile.preferredName.isEmpty ? 'Mama' : profile.preferredName;
    if (language == AppLanguage.lg) {
      return switch (screenContext) {
        'home' =>
          'Oli otya $name! Oli mu wiiki eya $pregnancyWeek. Oyagala okuyiga enkula y\'omwana wo wiiki eno?',
        'nutrition' =>
          'Katulabe bye walidde leero, $name. Nsobola okukuyamba okulonda emmere ennungi ey\'olubuto.',
        'baby_growth' =>
          'Omwana wo akula bulungi! Katukebera obubonero bw\'enkula ye.',
        'journey' =>
          'Olina okukyala ku ddwaliro okujja. Oyagala nkuyambe okutegeka ebibuuzo by\'omuzaalisa?',
        _ =>
          'Oli otya $name! Ndi wano okukuyamba ku buli mutendera gw\'olugendo lwo.',
      };
    }
    if (language == AppLanguage.sw) {
      return switch (screenContext) {
        'home' =>
          'Habari $name! Uko wiki ya $pregnancyWeek. Je, ungependa kujifunza ukuaji wa mtoto wiki hii?',
        'nutrition' =>
          'Tuangalie ulichokula leo, $name. Ninaweza kukusaidia kuchagua vyakula bora vya ujauzito.',
        'baby_growth' =>
          'Mtoto wako anakua! Tupitie hatua zake za ukuaji pamoja.',
        'journey' =>
          'Una kliniki inayokuja. Je, ungependa tusaidiane kuandaa maswali kwa mkunga?',
        _ =>
          'Habari $name! Niko hapa kukusaidia katika kila hatua ya safari yako.',
      };
    }

    return switch (screenContext) {
      'home' =>
        'Hi $name! You are in week $pregnancyWeek. Would you like to learn about your baby\'s development this week?',
      'nutrition' =>
        'Let\'s check what you have eaten today, $name. I can help you explore healthy local food choices.',
      'baby_growth' =>
        'Your baby is growing! Let\'s review developmental milestones and growth records together.',
      'journey' =>
        'You have an antenatal visit coming up. Would you like help preparing questions for your midwife?',
      'care' =>
        'I can help you explore verified clinics and midwives, or prepare for your visit.',
      _ =>
        'Hi $name! I\'m here to support you every step of your maternal journey.',
    };
  }

  static List<AshaPromptOption> promptOptions({
    required UserProfile profile,
    required AppLanguage language,
    required int pregnancyWeek,
  }) {
    final name = profile.preferredName.isEmpty ? 'Mama' : profile.preferredName;
    if (language == AppLanguage.lg) {
      return [
        AshaPromptOption(
          id: 'tips',
          label: 'Amagezi ku bulamu bw\'olubuto',
          colorHex: 0xFF6DD2AC,
          iconKey: 'pregnant',
          reply:
              'Okola bulungi nnyo, $name! Wiiki eno nywa amazzi agafumbiddwa, wummula ku lubiriizi lwa kkono, era tosubwa ddwaliro lyo.',
        ),
        const AshaPromptOption(
          id: 'nutrition',
          label: 'Obulagirizi ku mmere',
          colorHex: 0xFFF8C2BA,
          iconKey: 'apple',
          reply:
              'Okuzimba amagumba g\'omwana, lya dodo oba nakati, ebijanjaalo, mukene, ebinyebwa, n\'amata oba emicungwa.',
        ),
        AshaPromptOption(
          id: 'growth',
          label: 'Enkula y\'omwana wo',
          colorHex: 0xFFC4E4FA,
          iconKey: 'baby',
          reply:
              'Mu wiiki eya $pregnancyWeek, amagumba g\'omwana goongera okuguma era amatu ge gakula okuwulira eddoboozi lyo!',
        ),
        const AshaPromptOption(
          id: 'access',
          label: 'Nyamba okutuuka ku ddwaliro',
          colorHex: 0xFFFFE7A5,
          iconKey: 'support',
          reply:
              'Toli wekka. Nsobola okukugatta ku musawo w\'ekyalo oba obuyambi bw\'entambula mu Mama Support.',
          suggestCare: true,
        ),
      ];
    }

    if (language == AppLanguage.sw) {
      return [
        AshaPromptOption(
          id: 'tips',
          label: 'Vidokezo vya afya ya ujauzito',
          colorHex: 0xFF6DD2AC,
          iconKey: 'pregnant',
          reply:
              'Unaendelea vizuri sana, $name! Wiki hii kunywa maji safi, pumzika ubavu wa kushoto, na kumbuka kliniki yako ya Alhamisi.',
        ),
        const AshaPromptOption(
          id: 'nutrition',
          label: 'Mwongozo wa lishe',
          colorHex: 0xFFF8C2BA,
          iconKey: 'apple',
          reply:
              'Kwa mifupa imara ya mtoto, kula mboga za majani, maharagwe, dagaa/mukene, karanga, maziwa na matunda kama chungwa.',
        ),
        AshaPromptOption(
          id: 'growth',
          label: 'Habari za ukuaji wa mtoto',
          colorHex: 0xFFC4E4FA,
          iconKey: 'baby',
          reply:
              'Katika wiki ya $pregnancyWeek, mifupa midogo ya mtoto inaimarika na masikio yake yanakua kusikia mapigo ya moyo wako!',
        ),
        const AshaPromptOption(
          id: 'access',
          label: 'Nisaidie kufikia kliniki',
          colorHex: 0xFFFFE7A5,
          iconKey: 'support',
          reply:
              'Hauko peke yako. Ninaweza kukuunganisha kwa siri na mhudumu wa afya wa jamii au usaidizi wa usafiri.',
          suggestCare: true,
        ),
      ];
    }

    return [
      AshaPromptOption(
        id: 'tips',
        label: 'Pregnancy health tips',
        colorHex: 0xFF6DD2AC,
        iconKey: 'pregnant',
        reply:
            'You\'re doing wonderfully, $name! This week, focus on gentle hydration, resting on your left side when tired, and keeping your upcoming antenatal check. Would you like help preparing questions for your midwife?',
      ),
      const AshaPromptOption(
        id: 'nutrition',
        label: 'Nutrition guidance',
        colorHex: 0xFFF8C2BA,
        iconKey: 'apple',
        reply:
            'For strong baby bone development today, try pairing iron- and calcium-rich foods like dodo or nakati greens, beans, groundnut sauce, small fish (mukene), or warm milk with fresh orange or mango.',
      ),
      AshaPromptOption(
        id: 'growth',
        label: 'Baby growth info',
        colorHex: 0xFFC4E4FA,
        iconKey: 'baby',
        reply:
            'At Week $pregnancyWeek, your baby\'s tiny bones are growing stronger and their ears are developing so they will soon begin noticing the gentle rhythm of your heartbeat and voice!',
      ),
      const AshaPromptOption(
        id: 'access',
        label: 'Help me reach my clinic',
        colorHex: 0xFFFFE7A5,
        iconKey: 'support',
        reply:
            'You don\'t have to navigate clinic visits alone. I can connect you privately with a local community health worker or transport support options for your next visit.',
        suggestCare: true,
      ),
    ];
  }

  /// Evaluates user text offline using safety-first maternal intent rules.
  static AshaReply respond({
    required String input,
    required UserProfile profile,
    required AppLanguage language,
    required int pregnancyWeek,
  }) {
    final lower = input.trim().toLowerCase();
    final name = profile.preferredName.isEmpty ? 'Mama' : profile.preferredName;

    if (AshaSafetyGuard.hasUrgentRedFlag(lower)) {
      return AshaReply(
        text:
            tr('I hear you, {name}. I am your supportive companion, not a doctor, so I cannot diagnose symptoms. Because you mentioned a potential warning sign, please go straight to your nearest health facility or contact a verified midwife right away — do not wait.', {'name': name}),
        suggestCare: true,
        isUrgent: true,
        recommendedRoute: 'care',
        mood: AshaMood.reassuring,
      );
    }

    if (lower.contains('pain') || lower.contains('tired') || lower.contains('fatigue') || lower.contains('back')) {
      return AshaReply(
        text:
            tr('Thank you for sharing, {name}. Mild back ache and tiredness can be common as baby grows, especially when resting or lifting. Try lying on your left side with a pillow between your knees, and share ongoing discomfort with your midwife. If pain becomes severe, seek urgent care immediately.', {'name': name}),
        suggestCare: true,
      );
    }

    if (lower.contains('eat') ||
        lower.contains('food') ||
        lower.contains('iron') ||
        lower.contains('calcium') ||
        lower.contains('nutrition') ||
        lower.contains('water') ||
        lower.contains('mmere') ||
        lower.contains('chakula')) {
      return AshaReply(
        text:
            tr('Great question! Locally available iron and calcium-rich foods like dodo, nakati, beans, groundnut sauce, mukene, eggs, and warm milk support both you and baby. Pair iron-rich meals with orange or mango, drink clean boiled water, and take your prenatal iron-folate tablets.'),
        recommendedRoute: 'nutrition',
      );
    }

    if (lower.contains('clinic') ||
        lower.contains('transport') ||
        lower.contains('midwife') ||
        lower.contains('doctor') ||
        lower.contains('visit') ||
        lower.contains('appointment') ||
        lower.contains('ddwaliro')) {
      return AshaReply(
        text:
            tr('Let\'s make reaching your clinic easier together. You can browse verified clinics and midwives in Care, or submit a private transport support request in Mama Support.'),
        suggestCare: true,
        recommendedRoute: 'care',
      );
    }

    if (lower.contains('baby') || lower.contains('growth') || lower.contains('kick') || lower.contains('week')) {
      return AshaReply(
        text:
            tr('At Week {pregnancyWeek} ({size}), your baby is steadily developing. You can view weekly milestones and log baby growth records anytime in the Baby Growth Tracker.', {'pregnancyWeek': pregnancyWeek, 'size': PregnancyCalculator.sizeComparisonForWeek(pregnancyWeek)}),
        recommendedRoute: 'insights',
      );
    }

    if (lower.contains('learn') || lower.contains('lesson') || lower.contains('quiz')) {
      return AshaReply(
        text:
            tr('I love that you want to learn, {name}! Tap Guided Learning to explore bite-sized, offline maternal lessons together.', {'name': name}),
        recommendedRoute: 'learning',
      );
    }

    return AshaReply(
      text:
          tr('Thank you for sharing, {name}. At Week {pregnancyWeek}, resting well, drinking clean water, eating nourishing local meals, and keeping your scheduled antenatal visits help both you and baby thrive. Would you like to explore your weekly insights or connect with a verified midwife?', {'name': name, 'pregnancyWeek': pregnancyWeek}),
      suggestCare: false,
    );
  }

  /// Tolan-rebuilt "Tell Asha Everything" offline triage:
  /// Turns a messy maternal mind-dump into ONE gentle next step ("Do Now")
  /// plus calm "What can wait" items — with strict urgent safety routing.
  static MindDumpResult triageMindDump({
    required String input,
    required UserProfile profile,
    required AppLanguage language,
    required int pregnancyWeek,
  }) {
    final cleaned = input.trim();
    final lower = cleaned.toLowerCase();
    final name = profile.preferredName.isEmpty ? 'Mama' : profile.preferredName;

    const urgentKeywords = [
      'bleed',
      'blood',
      'omusaayi',
      'damu',
      'severe headache',
      'blurred',
      'fever',
      'omusujja',
      'homa',
      'fit',
      'seizure',
      'convulsion',
      'severe pain',
      'not moving',
      'stopped moving',
      'water broke',
      'faint',
    ];

    if (urgentKeywords.any(lower.contains)) {
      return MindDumpResult(
        doNowTitle: tr('Reach a midwife or clinic right now'),
        doNowDetail:
            tr('You mentioned a possible warning sign. Please go to your nearest health facility or call a verified midwife immediately.'),
        canWaitItems: [
          tr('Household chores and errands'),
          tr('Weekly reading or checklist items'),
        ],
        ashaEncouragement:
            tr('I am right here with you, {name}. Your safety and baby\'s safety come first.', {'name': name}),
        isUrgent: true,
        suggestedMinutes: 1,
      );
    }

    if (lower.contains('tired') ||
        lower.contains('exhaust') ||
        lower.contains('back') ||
        lower.contains('sleep') ||
        lower.contains('rest') ||
        lower.contains('heavy')) {
      return MindDumpResult(
        doNowTitle: tr('Drink one cup of water & rest on your left side'),
        doNowDetail:
            tr('Place a pillow between your knees and let your shoulders drop for 3 quiet minutes.'),
        canWaitItems: [
          tr('Extra chores around the house'),
          tr('Planning next week\'s meals'),
          tr('Reading long articles today'),
        ],
        ashaEncouragement:
            tr('Growing a baby at Week {pregnancyWeek} takes real energy, {name}. Resting is care.', {'pregnancyWeek': pregnancyWeek, 'name': name}),
        suggestedMinutes: 3,
      );
    }

    if (lower.contains('clinic') ||
        lower.contains('visit') ||
        lower.contains('midwife') ||
        lower.contains('hospital') ||
        lower.contains('transport') ||
        lower.contains('bag') ||
        lower.contains('appointment')) {
      return MindDumpResult(
        doNowTitle: tr('Put your maternity card & 2 questions in one place'),
        doNowDetail:
            tr('Write down your top two questions for your midwife so you feel calm and ready.'),
        canWaitItems: [
          tr('Packing the entire birth bag today'),
          tr('Checking every future visit date'),
        ],
        ashaEncouragement:
            tr('One small step makes your antenatal visit feel much lighter, {name}.', {'name': name}),
        suggestedMinutes: 3,
      );
    }

    if (lower.contains('eat') ||
        lower.contains('food') ||
        lower.contains('hungry') ||
        lower.contains('water') ||
        lower.contains('iron') ||
        lower.contains('nausea')) {
      return MindDumpResult(
        doNowTitle: tr('Have a small nourishing snack & clean water'),
        doNowDetail:
            tr('Try groundnuts, a banana, warm milk, or beans with greens — small portions are completely fine.'),
        canWaitItems: [
          tr('Tracking every meal perfectly'),
          tr('Cooking a complicated dinner'),
        ],
        ashaEncouragement:
            tr('Small, steady nourishment helps both you and baby thrive, {name}.', {'name': name}),
        suggestedMinutes: 3,
      );
    }

    return MindDumpResult(
      doNowTitle: tr('Take 3 slow breaths & drink a cup of clean water'),
      doNowDetail:
          tr('You do not have to solve everything at once. Let us start with one calm moment together.'),
      canWaitItems: [
        tr('Everything that is not urgent today'),
        tr('Long checklists and extra errands'),
      ],
      ashaEncouragement:
          tr('Thank you for sharing everything on your mind, {name}. One gentle step is enough right now.', {'name': name}),
      suggestedMinutes: 2,
    );
  }
}

class MindDumpResult {
  const MindDumpResult({
    required this.doNowTitle,
    required this.doNowDetail,
    required this.canWaitItems,
    required this.ashaEncouragement,
    this.isUrgent = false,
    this.suggestedMinutes = 3,
  });

  final String doNowTitle;
  final String doNowDetail;
  final List<String> canWaitItems;
  final String ashaEncouragement;
  final bool isUrgent;
  final int suggestedMinutes;
}
