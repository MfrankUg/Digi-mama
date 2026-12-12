import '../../shared/models/maternal_models.dart';
import '../../core/localization/tr.dart';

/// Migrated DigiMama insights, verified provider directory, Ugandan nutrition
/// guidance, and Duolingo-inspired maternal learning curriculum (100% offline).
abstract final class DigiMamaContent {
  static List<InsightArticle> get insightArticles => [
    InsightArticle(
      id: 'growth',
      title: tr('Baby Growth'),
      summary: tr('Week 16 – bone development'),
      imageAsset: 'assets/images/insight-growth.png',
      tintStartHex: 0xFFFDF3F2,
      category: 'Development',
      fullGuidance:
          tr('At this stage your baby\'s tiny bones are strengthening, delicate facial muscles are moving, and baby is practicing gentle stretches inside the womb.'),
      localTip:
          tr('Take a quiet five minutes each evening to rest with a hand on your belly and note any new flutters for your next antenatal check.'),
    ),
    InsightArticle(
      id: 'nutrition',
      title: tr('Nutrition Tip'),
      summary: tr('Add calcium-rich foods today'),
      imageAsset: 'assets/images/insight-nutrition.png',
      tintStartHex: 0xFFEDF9F4,
      category: 'Daily Nutrition',
      fullGuidance:
          tr('Calcium and iron support strong bone growth for your baby and steady energy for you. Pair dark leafy greens like nakati or dodo with beans, groundnuts, mukene, milk, or fresh citrus.'),
      localTip:
          tr('Drink clean boiled or treated water throughout the day and keep your prenatal iron-folate tablets beside your evening meal.'),
    ),
    InsightArticle(
      id: 'symptom',
      title: tr('Symptom Alert'),
      summary: tr('Mild fatigue, back pain'),
      imageAsset: 'assets/images/insight-symptom.png',
      tintStartHex: 0xFFEEF6FD,
      category: 'Symptom Awareness',
      fullGuidance:
          tr('Mild lower-back ache and tiredness are common as your baby grows. Rest on your left side with a pillow between your knees and avoid heavy lifting.'),
      localTip:
          tr('General educational guidance is never a medical diagnosis. Share ongoing discomfort with your midwife.'),
      urgentNote:
          tr('Seek urgent medical care right away for heavy bleeding, severe headache, blurred vision, high fever, fits, or reduced baby movement.'),
    ),
  ];

  static List<CareProviderProfile> get providers => [
    CareProviderProfile(
      id: 'dr-grace',
      name: tr('Dr. Grace Nambasa'),
      specialty: tr('Obstetrician & Gynaecologist'),
      facility: tr('Kampala Women\'s Hospital'),
      location: tr('Nakasero, Kampala'),
      experience: tr('11 yrs experience'),
      type: 'Doctor',
      verified: true,
      availableLabel: tr('Today · 3:30 PM'),
      consultationModes: [tr('In-person visit'), tr('Phone consultation')],
      imageAsset: 'assets/images/dr-grace.jpg',
      bio:
          tr('Specialist in antenatal risk care, gentle birth planning, and maternal-foetal wellbeing across central Uganda.'),
      phone: '+256 414 231 800',
    ),
    CareProviderProfile(
      id: 'midwife-sarah',
      name: tr('Midwife Sarah Nakato'),
      specialty: tr('Maternal & Newborn Care'),
      facility: tr('Kawempe Community Health Clinic'),
      location: tr('Kawempe, Kampala'),
      experience: tr('8 yrs experience'),
      type: 'Midwife',
      verified: true,
      availableLabel: tr('Tomorrow · 9:00 AM'),
      consultationModes: [tr('In-person visit'), tr('Callback'), tr('Home follow-up')],
      imageAsset: 'assets/images/midwife-sarah.jpg',
      bio:
          tr('Registered midwife supporting mothers from first antenatal visits through safe delivery, breastfeeding, and newborn checks.'),
      phone: '+256 772 419 200',
    ),
    CareProviderProfile(
      id: 'kawempe-clinic',
      name: tr('Kawempe Maternal Clinic'),
      specialty: tr('Antenatal & Delivery Centre'),
      facility: tr('Kawempe Division Health IV'),
      location: tr('Kawempe, Kampala'),
      experience: tr('24/7 Maternity Ward'),
      type: 'Clinic',
      verified: true,
      availableLabel: tr('Open 24 Hours'),
      consultationModes: [tr('Walk-in antenatal'), tr('Emergency delivery')],
      imageAsset: 'assets/images/midwife-sarah.jpg',
      bio:
          tr('Community maternity clinic offering routine antenatal visits, immunizations, laboratory checks, and skilled delivery.'),
      phone: '+256 414 567 110',
    ),
    CareProviderProfile(
      id: 'mulago-hospital',
      name: tr('Mulago Specialized Women\'s Hospital'),
      specialty: tr('Referral Maternity Hospital'),
      facility: tr('Mulago Hill, Kampala'),
      location: tr('Mulago, Kampala'),
      experience: tr('National Referral Centre'),
      type: 'Hospital',
      verified: true,
      availableLabel: tr('24/7 Emergency Care'),
      consultationModes: [tr('Referral care'), tr('Emergency maternity'), tr('NICU')],
      imageAsset: 'assets/images/dr-grace.jpg',
      bio:
          tr('Specialized maternal and neonatal referral hospital equipped for high-risk pregnancies, caesarean care, and newborn support.'),
      phone: '+256 414 554 001',
    ),
  ];

  static List<Map<String, String>> get localNutritionIdeas => [
    {
      'title': tr('Dodo or Nakati + Beans'),
      'benefit': tr('Iron & folate for healthy blood and baby growth'),
      'tip': tr('Add a squeeze of fresh orange or lemon to help your body absorb iron.'),
    },
    {
      'title': tr('Mukene (Silver Fish) + Groundnut Sauce'),
      'benefit': tr('Rich in calcium, protein, and healthy fats for baby bones'),
      'tip': tr('Pair with posho, matooke, or sweet potatoes for lasting energy.'),
    },
    {
      'title': tr('Warm Milk, Millet Porridge & Mango'),
      'benefit': tr('Calcium, vitamin A, and gentle hydration'),
      'tip': tr('Great evening snack alongside your daily prenatal iron-folate tablet.'),
    },
  ];
}

class LearningActivity {
  const LearningActivity({
    required this.question,
    required this.options,
    required this.correctIndex,
    required this.explanation,
  });

  final String question;
  final List<String> options;
  final int correctIndex;
  final String explanation;
}

class LearningLesson {
  const LearningLesson({
    required this.id,
    required this.title,
    required this.category,
    required this.durationLabel,
    required this.ashaIntro,
    required this.objective,
    required this.cards,
    required this.activity,
    required this.summary,
    required this.accentHex,
    this.isSafetyCritical = false,
  });

  final String id;
  final String title;
  final String category;
  final String durationLabel;
  final String ashaIntro;
  final String objective;
  final List<String> cards;
  final LearningActivity activity;
  final String summary;
  final int accentHex;
  final bool isSafetyCritical;
}

abstract final class MaternalCurriculum {
  static List<LearningLesson> get lessons => [
    LearningLesson(
      id: 'lesson-week-understanding',
      title: tr('Understanding Your Pregnancy Week'),
      category: 'Pregnancy Basics',
      durationLabel: tr('3 min'),
      ashaIntro:
          tr('Hi Mama! Let\'s explore how your baby is growing this week and simple ways to feel comfortable.'),
      objective: tr('Know what changes are normal in the second trimester.'),
      cards: [
        tr('Around weeks 14–20, your baby\'s bones are hardening and facial muscles begin practicing tiny expressions.'),
        tr('You may start noticing gentle flutters — often felt like bubbles or soft butterflies.'),
        tr('Resting on your left side helps healthy blood flow to both you and your baby.'),
      ],
      activity: LearningActivity(
        question: tr('Which sleeping position supports healthy blood flow as your belly grows?'),
        options: [
          tr('Resting on your left side with a pillow for support'),
          tr('Standing upright all night'),
          tr('Skipping rest completely'),
        ],
        correctIndex: 0,
        explanation:
            tr('Sleeping on your left side with a pillow between your knees eases back pressure and supports circulation.'),
      ),
      summary:
          tr('You\'re doing great! Share any new baby movements or questions at your next antenatal check.'),
      accentHex: 0xFF6DD2AC,
    ),
    LearningLesson(
      id: 'lesson-anc-prep',
      title: tr('Preparing for Antenatal Care'),
      category: 'Antenatal Visits',
      durationLabel: tr('4 min'),
      ashaIntro:
          tr('Every antenatal visit helps protect you and your baby. Let\'s prepare together so you feel confident.'),
      objective: tr('Bring the right items and questions to your midwife visit.'),
      cards: [
        tr('WHO and Uganda Ministry of Health recommend regular antenatal visits starting in the first trimester.'),
        tr('Always carry your Maternity Health Card (booklet) so your midwife can track blood pressure, weight, and tests.'),
        tr('Write down 2–3 questions ahead of time — no question is ever too small!'),
      ],
      activity: LearningActivity(
        question: tr('What is the most helpful item to carry to every antenatal visit?'),
        options: [
          tr('Your Maternity Health Card and written questions'),
          tr('Heavy luggage'),
          tr('Nothing is needed'),
        ],
        correctIndex: 0,
        explanation:
            tr('Your Maternity Health Card helps your midwife track trends safely across every visit.'),
      ),
      summary:
          tr('Need help getting to the clinic? Use DigiMama\'s Care Journey transport support anytime.'),
      accentHex: 0xFFFFE6A4,
    ),
    LearningLesson(
      id: 'lesson-nutrition-uganda',
      title: tr('Everyday Pregnancy Nutrition'),
      category: 'Nutrition',
      durationLabel: tr('3 min'),
      ashaIntro:
          tr('Healthy pregnancy meals don\'t have to be expensive. Local Ugandan foods are packed with nutrients!'),
      objective: tr('Combine affordable local iron, calcium, and vitamin-rich foods.'),
      cards: [
        tr('Dark greens (dodo, nakati, sukuma), beans, and mukene provide iron and calcium for baby\'s bones and your energy.'),
        tr('Pair iron-rich meals with vitamin C (orange, mango, guava, tomatoes) to boost absorption.'),
        tr('Drink clean boiled or treated water throughout the day and take iron-folate tablets as advised by your midwife.'),
      ],
      activity: LearningActivity(
        question: tr('Which fruit helps your body absorb iron from dodo and beans?'),
        options: [
          tr('Fresh orange or mango (Vitamin C)'),
          tr('Very strong tea right with the meal'),
          tr('Salty soda'),
        ],
        correctIndex: 0,
        explanation:
            tr('Vitamin C from oranges, mangoes, or tomatoes boosts iron absorption, while strong tea right with meals can reduce it.'),
      ),
      summary:
          tr('Small daily food choices nourish both you and your baby. Log your meals in Nutrition anytime!'),
      accentHex: 0xFFF8C2BA,
    ),
    LearningLesson(
      id: 'lesson-danger-signs',
      title: tr('Recognizing Danger Signs Early'),
      category: 'Maternal Safety',
      durationLabel: tr('3 min'),
      ashaIntro:
          tr('Knowing when to seek urgent care is one of the strongest ways to stay safe. Let\'s review these calmly together.'),
      objective: tr('Recognize symptoms that require immediate clinic or hospital care.'),
      cards: [
        tr('Seek urgent care right away for: vaginal bleeding, severe headache with blurred vision, high fever, or convulsions/fits.'),
        tr('Also go to a health facility promptly if your water breaks early, you have severe belly pain, or baby moves much less than usual.'),
        tr('Never wait for an app or message to sync in an emergency — go straight to the nearest health facility.'),
      ],
      activity: LearningActivity(
        question: tr('If you experience heavy bleeding or severe headache with blurred vision, what should you do?'),
        options: [
          tr('Go straight to the nearest health facility immediately'),
          tr('Wait several days to see if it stops'),
          tr('Only read articles online'),
        ],
        correctIndex: 0,
        explanation:
            tr('These are urgent maternal warning signs. Prompt care from a skilled midwife or doctor saves lives.'),
      ),
      summary:
          tr('You now know the key warning signs. Keep your emergency transport contact ready in your Birth Plan.'),
      accentHex: 0xFFC4E4FA,
      isSafetyCritical: true,
    ),
    LearningLesson(
      id: 'lesson-breastfeeding-newborn',
      title: tr('Newborn Care & Breastfeeding'),
      category: 'Postpartum & Baby',
      durationLabel: tr('4 min'),
      ashaIntro:
          tr('Whether baby is coming soon or already in your arms, skin-to-skin warmth and early breastfeeding give a wonderful start.'),
      objective: tr('Understand early initiation of breastfeeding and newborn warmth.'),
      cards: [
        tr('Start breastfeeding within the first hour after birth — the first thick golden milk (colostrum) protects baby like a first vaccine.'),
        tr('Keep your newborn warm with skin-to-skin contact (Kangaroo Mother Care) and a soft hat.'),
        tr('Exclusive breastfeeding for the first 6 months gives baby all the nutrition and hydration needed.'),
      ],
      activity: LearningActivity(
        question: tr('Why is colostrum (the first golden breastmilk) so valuable?'),
        options: [
          tr('It is rich in antibodies that protect your newborn from infection'),
          tr('It should be thrown away'),
          tr('It only has water'),
        ],
        correctIndex: 0,
        explanation:
            tr('Colostrum is concentrated with protective antibodies and nutrients designed specifically for your newborn.'),
      ),
      summary:
          tr('Every mother learns breastfeeding step by step — ask your midwife for latch support whenever you need.'),
      accentHex: 0xFF6DD2AC,
    ),
  ];
}
