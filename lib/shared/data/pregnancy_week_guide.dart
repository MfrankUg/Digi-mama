import '../../core/localization/tr.dart';
import '../models/maternal_models.dart';

/// What a mother should focus on in one pregnancy week.
class PregnancyWeekGuide {
  const PregnancyWeekGuide({
    required this.week,
    required this.headline,
    required this.babyUpdate,
    required this.todos,
    required this.foodsSummary,
    required this.foods,
    required this.bodySummary,
    required this.bodyNote,
  });

  final int week;

  /// Short focus for the week, e.g. "Book your first antenatal visit".
  final String headline;

  /// Baby size comparison and development note.
  final String babyUpdate;

  /// Two to four concrete things to do this week.
  final List<String> todos;

  /// Short label for this stage's food focus, e.g. "Iron & calcium foods".
  final String foodsSummary;

  /// What is usually good to eat at this stage (Ugandan foods).
  final List<String> foods;

  /// Short label for common body changes, e.g. "Nausea & tiredness".
  final String bodySummary;

  /// What the mother may feel at this stage.
  final String bodyNote;
}

/// Foods to avoid or limit throughout pregnancy.
String get pregnancyFoodsToAvoid => tr(
  'Avoid alcohol, raw eggs, undercooked meat and unboiled milk. Drink tea or coffee between meals, not with them.',
);

/// Offline, week-by-week antenatal guidance following the WHO 8-contact
/// model used in Uganda (contacts at weeks 12, 20, 26, 30, 34, 36, 38, 40).
///
/// Used by the home screen's "This week" insight and by the weekly
/// "what to do this week" reminder.
abstract final class PregnancyWeekGuides {
  static const List<int> ancContactWeeks = [12, 20, 26, 30, 34, 36, 38, 40];

  static PregnancyWeekGuide forWeek(int rawWeek) {
    final week = rawWeek.clamp(1, 42);
    final todos = <String>[];
    late final String headline;
    late final String development;

    if (week <= 8) {
      headline = tr('Start antenatal care early');
      development = tr('Your baby\'s heart has started beating.');
      todos.addAll([
        tr('Book your first antenatal visit before 12 weeks.'),
        tr('Take your folic acid tablet every day.'),
        tr(
          'Avoid alcohol, smoking and herbal medicines unless a health worker approves.',
        ),
      ]);
    } else if (week <= 12) {
      headline = week == 12
          ? tr('Your first antenatal visit is due')
          : tr('Get ready for your first visit');
      development = tr('Fingers, toes and tiny organs are forming.');
      todos.addAll([
        tr(
          'At your first visit, ask for HIV, syphilis, blood group and blood level (Hb) tests.',
        ),
        tr('Feeling sick? Eat small meals often and sip clean water.'),
        tr('Keep taking iron and folic acid daily.'),
      ]);
    } else if (week <= 16) {
      headline = tr('Protect yourself from malaria');
      development = tr('Your baby can now make small movements.');
      todos.addAll([
        tr('Ask about malaria prevention tablets (IPTp) at your next visit.'),
        tr('Sleep under a treated mosquito net every night.'),
        tr('Ask your health worker about deworming tablets.'),
        tr('Eat iron-rich foods like beans, dodo, nakati and mukene.'),
      ]);
    } else if (week <= 20) {
      headline = week == 20
          ? tr('Antenatal visit due this week')
          : tr('Plan your ultrasound scan');
      development = tr('You may start to feel your baby move (flutters).');
      todos.addAll([
        tr(
          'Have an ultrasound scan before 24 weeks to check growth and your due date.',
        ),
        tr('Ask if you need a tetanus (Td) vaccine.'),
        tr('Keep your maternity card safe and bring it to every visit.'),
      ]);
    } else if (week <= 24) {
      headline = tr('Check your blood pressure');
      development = tr('Your baby can hear your voice now.');
      todos.addAll([
        tr('Ask for your blood pressure and blood sugar to be checked.'),
        tr('Sleep on your side, not flat on your back.'),
        tr(
          'Sudden swelling of face or hands, or a bad headache? Go to a health facility today.',
        ),
      ]);
    } else if (week <= 28) {
      headline = week == 26
          ? tr('Antenatal visit due this week')
          : tr('Get to know your baby\'s movements');
      development = tr(
        'Your baby opens their eyes and has sleep and wake times.',
      );
      todos.addAll([
        if (week >= 28)
          tr('Start counting your baby\'s movements every day.')
        else
          tr('Notice your baby\'s usual pattern of movements.'),
        tr('Ask for your blood level (Hb) to be checked again.'),
        tr('Keep taking iron and folic acid daily.'),
      ]);
    } else if (week <= 32) {
      headline = week == 30
          ? tr('Antenatal visit due this week')
          : tr('Make your birth plan');
      development = tr('Your baby is gaining weight quickly.');
      todos.addAll([
        tr('Decide where you will give birth and who will go with you.'),
        tr('Save money for transport, day or night.'),
        tr(
          'Learn the danger signs: bleeding, severe headache, fits, fever, or baby moving less.',
        ),
      ]);
    } else if (week <= 36) {
      headline = (week == 34 || week == 36)
          ? tr('Antenatal visit due this week')
          : tr('Get ready for birth');
      development = tr('Your baby\'s lungs are getting ready to breathe.');
      todos.addAll([
        tr('Pack your bag: mama kit, baby clothes, maternity card and ID.'),
        tr('Keep the bag by the door and transport money ready.'),
        tr('Count your baby\'s movements every day.'),
      ]);
    } else if (week <= 40) {
      headline = (week == 38 || week == 40)
          ? tr('Antenatal visit due this week')
          : tr('Your baby could come any day');
      development = tr('Your baby is full term and ready to meet you.');
      todos.addAll([
        tr(
          'Go to the health facility when contractions come every 5 minutes, or if your waters break.',
        ),
        tr(
          'Bleeding, or baby moving less? Go to a health facility right away.',
        ),
        tr('Plan to breastfeed within the first hour after birth.'),
      ]);
    } else {
      headline = tr('Your baby is past the due date');
      development = tr('Many babies arrive a little after the due date.');
      todos.addAll([
        tr('See your health worker this week to check on you and your baby.'),
        tr('Count your baby\'s movements carefully every day.'),
        tr('Keep your bag and transport ready.'),
      ]);
    }

    final (foodsSummary, foods, bodySummary, bodyNote) = switch (week) {
      <= 12 => (
        tr('Folate-rich greens'),
        [
          tr('Dark green vegetables like dodo, nakati and spinach.'),
          tr('Feeling sick? Small, dry meals often: matooke, posho, bananas.'),
          tr('Clean, safe water, about 8 glasses a day.'),
        ],
        tr('Nausea & tiredness'),
        tr(
          'Feeling sick, very tired and having tender breasts is common now. Rest when you can.',
        ),
      ),
      <= 27 => (
        tr('Iron & calcium foods'),
        [
          tr('Iron: beans, liver, mukene (silverfish) and dark greens.'),
          tr('Calcium: milk, yoghurt and mukene for strong bones.'),
          tr(
            'Fruit like oranges, mangoes or passion fruit with meals helps your body use iron.',
          ),
        ],
        tr('Energy & back ache'),
        tr(
          'Many mothers feel more energy now. Mild back ache and heartburn are common; eat smaller meals and avoid lying down right after eating.',
        ),
      ),
      <= 36 => (
        tr('Protein for growth'),
        [
          tr('Protein: eggs, beans, groundnuts, fish and chicken.'),
          tr('Add one healthy snack a day, like groundnuts or avocado.'),
          tr('Use less salt and keep drinking water.'),
        ],
        tr('Swollen feet & poor sleep'),
        tr(
          'Back pain, swollen feet and poor sleep are common. Rest on your left side with a pillow between your knees.',
        ),
      ),
      _ => (
        tr('Energy for labour'),
        [
          tr('Energy foods: matooke, sweet potatoes and millet porridge.'),
          tr('Keep eating iron-rich beans and greens.'),
          tr('Drink plenty of clean water.'),
        ],
        tr('Getting ready for birth'),
        tr(
          'Pressure low in your belly and practice tightenings are common. Regular, painful contractions mean labour may be starting.',
        ),
      ),
    };

    return PregnancyWeekGuide(
      week: week,
      foodsSummary: foodsSummary,
      foods: foods,
      bodySummary: bodySummary,
      bodyNote: bodyNote,
      headline: headline,
      babyUpdate:
          '${PregnancyCalculator.sizeComparisonForWeek(week)}. $development',
      todos: todos,
    );
  }
}

/// Home and Insights cards for one pregnancy week, built from its guide.
List<InsightArticle> insightArticlesForWeek(int week) {
  final g = PregnancyWeekGuides.forWeek(week);
  return [
    InsightArticle(
      id: 'growth-${g.week}',
      title: tr('Baby Growth'),
      summary: tr('Week {week} · {size}', {
        'week': g.week,
        'size': g.babyUpdate.split(' · ').first,
      }),
      imageAsset: 'assets/images/insight-growth.png',
      tintStartHex: 0xFFFDF3F2,
      category: 'Development',
      fullGuidance: g.babyUpdate,
      localTip: g.week >= 18
          ? tr(
              'Rest a few minutes each day with a hand on your belly and notice your baby\'s movements.',
            )
          : tr('Talk or sing to your baby. Rest whenever you feel tired.'),
    ),
    InsightArticle(
      id: 'nutrition-${g.week}',
      title: tr('What to Eat'),
      summary: g.foodsSummary,
      imageAsset: 'assets/images/insight-nutrition.png',
      tintStartHex: 0xFFEDF9F4,
      category: 'Nutrition',
      fullGuidance: g.foods.join('\n'),
      localTip: pregnancyFoodsToAvoid,
    ),
    InsightArticle(
      id: 'body-${g.week}',
      title: tr('Your Body'),
      summary: g.bodySummary,
      imageAsset: 'assets/images/insight-symptom.png',
      tintStartHex: 0xFFEEF6FD,
      category: 'How you may feel',
      fullGuidance: g.bodyNote,
      localTip: tr(
        'This is general guidance, not a diagnosis. Share any worries with your midwife.',
      ),
      urgentNote: tr(
        'Go to a health facility right away for heavy bleeding, severe headache, blurred vision, high fever, fits, or your baby moving less.',
      ),
    ),
  ];
}

/// Converts what the mother tells Asha into an estimated due date.
abstract final class DueDateEstimator {
  /// Weeks (and extra days) pregnant today -> due date (280-day rule).
  static DateTime fromWeeksPregnant(
    int weeks, {
    int days = 0,
    DateTime? today,
  }) {
    final now = today ?? DateTime.now();
    final day = DateTime(now.year, now.month, now.day);
    final daysPregnant = weeks * 7 + days;
    return day.add(
      Duration(days: PregnancyCalculator.totalGestationDays - daysPregnant),
    );
  }

  /// Months pregnant (1-9) -> due date, using the middle of that month.
  static DateTime fromMonthsPregnant(int months, {DateTime? today}) {
    return fromWeeksPregnant(weeksForMonth(months), today: today);
  }

  /// Middle week of pregnancy month [months] (1 -> 2, 5 -> 19, 9 -> 37).
  static int weeksForMonth(int months) =>
      ((months.clamp(1, 9) - 1) * 4.345 + 2).round();

  /// Weeks and days pregnant on [today] for a given due date.
  static ({int weeks, int days}) weeksPregnant(
    DateTime dueDate, {
    DateTime? today,
  }) {
    final now = today ?? DateTime.now();
    final day = DateTime(now.year, now.month, now.day);
    final due = DateTime(dueDate.year, dueDate.month, dueDate.day);
    final daysPregnant =
        PregnancyCalculator.totalGestationDays - due.difference(day).inDays;
    final clamped = daysPregnant.clamp(0, 44 * 7);
    return (weeks: clamped ~/ 7, days: clamped % 7);
  }

  /// Most babies arrive between 37 and 42 weeks: due date -21 to +14 days.
  static ({DateTime from, DateTime to}) deliveryWindow(DateTime dueDate) {
    return (
      from: dueDate.subtract(const Duration(days: 21)),
      to: dueDate.add(const Duration(days: 14)),
    );
  }
}

/// Week-by-week guidance for the first year after birth, following Uganda's
/// immunisation schedule (UNEPI) and WHO postnatal care.
abstract final class PostpartumWeekGuides {
  /// Baby's age in weeks -> guide (0 = first week, up to 52).
  static PregnancyWeekGuide forWeek(int rawWeek) {
    final week = rawWeek.clamp(0, 52);
    final (headline, baby, todos) = switch (week) {
      0 => (
        tr('Your first days together'),
        tr('Your newborn feeds every 2 to 3 hours, day and night.'),
        [
          tr('Breastfeed only, 8 to 12 times a day. No water or other drinks.'),
          tr('Have a postnatal check for you and baby within 2 to 3 days.'),
          tr('Keep the cord clean and dry. Put nothing on it.'),
          tr('Make sure baby got BCG and polio (OPV 0) vaccines at birth.'),
        ],
      ),
      1 => (
        tr('Postnatal check this week'),
        tr('Your baby knows your voice and smell.'),
        [
          tr('Go for your 1-week postnatal check (by day 7).'),
          tr('Keep breastfeeding only, day and night.'),
          tr('Keep baby warm: skin-to-skin and a cap help.'),
        ],
      ),
      <= 5 => (
        tr('Rest and keep breastfeeding'),
        tr('Your baby is starting to look at faces and may smile soon.'),
        [
          tr('Breastfeed only: breast milk is all your baby needs.'),
          tr('Rest when your baby sleeps and accept help at home.'),
          tr('Book your 6-week check and vaccines for baby.'),
        ],
      ),
      <= 9 => (
        week <= 7
            ? tr('6-week vaccines & check-up due')
            : tr('Keep vaccines on time'),
        tr('Your baby smiles at you and follows faces with their eyes.'),
        [
          tr(
            '6-week vaccines: polio, DPT-HepB-Hib, pneumococcal (PCV) and rotavirus.',
          ),
          tr('At your 6-week check, ask about family planning.'),
          tr('Keep breastfeeding only.'),
        ],
      ),
      <= 13 => (
        week <= 11 ? tr('10-week vaccines due') : tr('Weigh your baby'),
        tr('Your baby lifts their head and coos.'),
        [
          tr(
            '10-week vaccines: second doses of polio, DPT-HepB-Hib, PCV and rotavirus.',
          ),
          tr('Weigh your baby every month at the health centre.'),
          tr('Keep breastfeeding only.'),
        ],
      ),
      <= 25 => (
        week <= 16
            ? tr('14-week vaccines due')
            : tr('Only breast milk until 6 months'),
        tr('Your baby laughs, grabs things and may start to roll over.'),
        [
          if (week <= 16)
            tr('14-week vaccines: polio (OPV and IPV), DPT-HepB-Hib and PCV.')
          else
            tr('Keep going: only breast milk until 6 months.'),
          tr('Weigh your baby every month at the health centre.'),
          tr('Sleep with baby under a treated mosquito net.'),
        ],
      ),
      <= 38 => (
        week <= 28 ? tr('Time for first foods') : tr('Feed more often'),
        tr('Your baby sits with support and is curious about food.'),
        [
          tr(
            'From 6 months, add soft foods: mashed matooke, porridge with groundnut paste, mashed beans, pumpkin or egg.',
          ),
          tr('Keep breastfeeding as well.'),
          tr('At 6 months, baby gets vitamin A. Ask about deworming.'),
        ],
      ),
      < 52 => (
        week <= 41 ? tr('9-month vaccines due') : tr('Family foods'),
        tr('Your baby crawls, babbles and picks up small things.'),
        [
          tr(
            '9-month vaccines: measles-rubella (and yellow fever where given).',
          ),
          tr('Give family foods 3 to 4 times a day plus healthy snacks.'),
          tr('Wash your hands and baby\'s hands before eating.'),
        ],
      ),
      _ => (
        tr('Happy first birthday!'),
        tr('Your baby may stand, take first steps and say first words.'),
        [
          tr('Keep breastfeeding up to 2 years or beyond.'),
          tr('Book the 18-month vaccines (measles-rubella second dose).'),
          tr('Keep weighing your baby at the health centre.'),
        ],
      ),
    };

    final (foodsSummary, foods) = week < 26
        ? (
            tr('Eating well while breastfeeding'),
            [
              tr(
                'Eat one extra meal a day: millet porridge, beans, greens, fish or eggs.',
              ),
              tr('Drink a cup of clean water every time you breastfeed.'),
              tr(
                'Keep taking iron-folic acid tablets if your health worker advised it.',
              ),
            ],
          )
        : (
            tr('Baby\'s first foods'),
            [
              tr(
                'Start soft and smooth: porridge with milk or groundnut paste, mashed matooke or sweet potato.',
              ),
              tr('Add mashed beans, egg, fish, pumpkin and greens.'),
              tr('No sugar, salt or sweet drinks for your baby.'),
            ],
          );

    final (bodySummary, bodyNote) = week < 6
        ? (
            tr('Healing after birth'),
            tr(
              'Bleeding like a heavy period, sore breasts and tiredness are normal and get better week by week.',
            ),
          )
        : (
            tr('Your mood matters'),
            tr(
              'Feeling sad, worried or unable to sleep most days is common and can be treated. Talk to a health worker.',
            ),
          );

    return PregnancyWeekGuide(
      week: week,
      headline: headline,
      babyUpdate: baby,
      todos: todos,
      foodsSummary: foodsSummary,
      foods: foods,
      bodySummary: bodySummary,
      bodyNote: bodyNote,
    );
  }

  /// Danger signs after birth, for the mother and the baby.
  static String get dangerSigns => tr(
    'Go to a health facility right away for heavy bleeding, fever, severe headache, fits or bad-smelling discharge, or if your baby will not feed, has a fever, breathes fast or has yellow skin.',
  );
}

/// Where the mother is: pregnant (by week), after birth (by baby's age in
/// weeks, up to one year), or not set yet.
enum JourneyPhase { pregnant, postpartum, notSet }

class JourneyStatus {
  const JourneyStatus._(this.phase, this.week, this.dueDate, this.birthDate);

  const JourneyStatus.notSet() : this._(JourneyPhase.notSet, 0, null, null);

  factory JourneyStatus.pregnant(DateTime dueDate, {DateTime? today}) =>
      JourneyStatus._(
        JourneyPhase.pregnant,
        DueDateEstimator.weeksPregnant(
          dueDate,
          today: today,
        ).weeks.clamp(1, 42),
        dueDate,
        null,
      );

  factory JourneyStatus.postpartum(DateTime birthDate, {DateTime? today}) =>
      JourneyStatus._(
        JourneyPhase.postpartum,
        BabyAge.weeks(birthDate, today: today),
        null,
        birthDate,
      );

  final JourneyPhase phase;

  /// Pregnancy week, or baby's age in weeks after birth.
  final int week;
  final DateTime? dueDate;
  final DateTime? birthDate;

  bool get isPregnant => phase == JourneyPhase.pregnant;
  bool get isPostpartum => phase == JourneyPhase.postpartum;

  PregnancyWeekGuide? get guide => switch (phase) {
    JourneyPhase.pregnant => PregnancyWeekGuides.forWeek(week),
    JourneyPhase.postpartum => PostpartumWeekGuides.forWeek(week),
    JourneyPhase.notSet => null,
  };

  /// Works out the phase from the profile fields. After-birth support runs
  /// until the baby's first birthday.
  static JourneyStatus from({
    required MaternalStage stage,
    required DateTime? dueDate,
    required DateTime? birthDate,
    DateTime? today,
  }) {
    if (stage == MaternalStage.pregnant) {
      return dueDate == null
          ? const JourneyStatus.notSet()
          : JourneyStatus.pregnant(dueDate, today: today);
    }
    if (birthDate != null && BabyAge.days(birthDate, today: today) <= 365) {
      return JourneyStatus.postpartum(birthDate, today: today);
    }
    return const JourneyStatus.notSet();
  }
}

abstract final class BabyAge {
  static int days(DateTime birthDate, {DateTime? today}) {
    final now = today ?? DateTime.now();
    final d = DateTime(now.year, now.month, now.day);
    final b = DateTime(birthDate.year, birthDate.month, birthDate.day);
    return d.difference(b).inDays.clamp(0, 3650);
  }

  static int weeks(DateTime birthDate, {DateTime? today}) =>
      days(birthDate, today: today) ~/ 7;

  /// Birth date for a baby who is [weeks] old today.
  static DateTime birthDateForWeeks(int weeks, {DateTime? today}) {
    final now = today ?? DateTime.now();
    return DateTime(
      now.year,
      now.month,
      now.day,
    ).subtract(Duration(days: weeks * 7));
  }

  /// Birth date for a baby who is [months] old today (middle of that month).
  static DateTime birthDateForMonths(int months, {DateTime? today}) =>
      birthDateForWeeks(weeksForMonths(months), today: today);

  /// 0 months -> 2 weeks, 6 months -> 28 weeks, 12 months -> 52 weeks.
  static int weeksForMonths(int months) =>
      months <= 0 ? 2 : (months * 4.345).round().clamp(0, 52);
}

/// Insight cards for the mother's current journey week.
List<InsightArticle> insightArticlesForJourney(JourneyStatus status) {
  if (status.isPregnant) return insightArticlesForWeek(status.week);
  final g = status.guide;
  if (g == null) return const [];
  return [
    InsightArticle(
      id: 'baby-${g.week}',
      title: tr('Your Baby'),
      summary: g.week == 1
          ? tr('1 week old')
          : tr('{weeks} weeks old', {'weeks': g.week}),
      imageAsset: 'assets/images/insight-growth.png',
      tintStartHex: 0xFFFDF3F2,
      category: 'Development',
      fullGuidance: '${g.babyUpdate}\n\n${g.todos.join('\n')}',
      localTip: tr('Talk, sing and smile with your baby every day.'),
    ),
    InsightArticle(
      id: 'pp-food-${g.week}',
      title: tr('What to Eat'),
      summary: g.foodsSummary,
      imageAsset: 'assets/images/insight-nutrition.png',
      tintStartHex: 0xFFEDF9F4,
      category: 'Nutrition',
      fullGuidance: g.foods.join('\n'),
      localTip: tr(
        'Breast milk is your baby\'s best food. Keep breastfeeding.',
      ),
    ),
    InsightArticle(
      id: 'pp-body-${g.week}',
      title: tr('Your Body'),
      summary: g.bodySummary,
      imageAsset: 'assets/images/insight-symptom.png',
      tintStartHex: 0xFFEEF6FD,
      category: 'How you may feel',
      fullGuidance: g.bodyNote,
      localTip: tr(
        'This is general guidance, not a diagnosis. Share any worries with your health worker.',
      ),
      urgentNote: PostpartumWeekGuides.dangerSigns,
    ),
  ];
}
