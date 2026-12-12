import 'package:digimama_app/core/notifications/antenatal_reminder_planner.dart';
import 'package:digimama_app/shared/data/pregnancy_week_guide.dart';
import 'package:digimama_app/shared/models/maternal_models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final today = DateTime(2026, 12, 12);

  test('weeks pregnant converts to a due date and back', () {
    final edd = DueDateEstimator.fromWeeksPregnant(16, days: 3, today: today);
    expect(edd, today.add(const Duration(days: 280 - 115)));
    final along = DueDateEstimator.weeksPregnant(edd, today: today);
    expect(along.weeks, 16);
    expect(along.days, 3);
  });

  test('delivery window is 37 to 42 weeks', () {
    final edd = DateTime(2027, 6, 1);
    final w = DueDateEstimator.deliveryWindow(edd);
    expect(w.from, DateTime(2027, 5, 11));
    expect(w.to, DateTime(2027, 6, 15));
  });

  test('every week has a headline and things to do', () {
    for (var week = 1; week <= 42; week++) {
      final g = PregnancyWeekGuides.forWeek(week);
      expect(g.headline, isNotEmpty);
      expect(g.todos.length, inInclusiveRange(2, 4));
    }
    expect(
      PregnancyWeekGuides.forWeek(28).todos.first,
      contains('counting your baby'),
    );
  });

  test('a "what to do" reminder pops for the current week', () {
    final now = DateTime(2026, 12, 12, 10);
    final edd = DueDateEstimator.fromWeeksPregnant(20, today: now);
    final plans = AntenatalReminderPlanner.plan(
      now: now,
      isPregnant: true,
      estimatedDueDate: edd,
      visits: const [],
    );
    final guide = plans.where((p) => p.title == 'Week 20: what to do');
    expect(guide, hasLength(1));
    expect(guide.single.body, contains('ultrasound'));
  });

  test('no pregnancy reminders until the week is known', () {
    final plans = AntenatalReminderPlanner.plan(
      now: DateTime(2026, 12, 12, 10),
      isPregnant: true,
      estimatedDueDate: null,
      visits: const [],
    );
    expect(plans, isEmpty);
  });

  test('months pregnant uses the middle of that month', () {
    expect(DueDateEstimator.weeksForMonth(1), 2);
    expect(DueDateEstimator.weeksForMonth(5), 19);
    expect(DueDateEstimator.weeksForMonth(9), 37);
  });

  test('insight cards follow the pregnancy week', () {
    final early = insightArticlesForWeek(8);
    final late = insightArticlesForWeek(34);
    expect(early.first.summary, startsWith('Week 8'));
    expect(early[1].summary, 'Folate-rich greens');
    expect(late[1].summary, 'Protein for growth');
  });

  group('after birth (up to 1 year)', () {
    test('journey status follows the chosen stage', () {
      final birth = today.subtract(const Duration(days: 45));
      final pp = JourneyStatus.from(
        stage: MaternalStage.postpartum,
        dueDate: null,
        birthDate: birth,
        today: today,
      );
      expect(pp.isPostpartum, isTrue);
      expect(pp.week, 6);
      expect(pp.guide!.todos.first, contains('6-week vaccines'));

      final care = JourneyStatus.from(
        stage: MaternalStage.caringForBaby,
        dueDate: null,
        birthDate: birth,
        today: today,
      );
      expect(care.isPostpartum, isTrue);

      final tooOld = JourneyStatus.from(
        stage: MaternalStage.caringForBaby,
        dueDate: null,
        birthDate: today.subtract(const Duration(days: 400)),
        today: today,
      );
      expect(tooOld.phase, JourneyPhase.notSet);

      final info = JourneyStatus.from(
        stage: MaternalStage.information,
        dueDate: null,
        birthDate: null,
        today: today,
      );
      expect(info.phase, JourneyPhase.notSet);
    });

    test('every week of the first year has guidance', () {
      for (var w = 0; w <= 52; w++) {
        final g = PostpartumWeekGuides.forWeek(w);
        expect(g.todos, isNotEmpty);
        expect(g.foods, isNotEmpty);
      }
      expect(PostpartumWeekGuides.forWeek(30).foodsSummary, "Baby's first foods");
    });

    test('baby age converts to a birthday', () {
      expect(
        BabyAge.birthDateForWeeks(6, today: today),
        today.subtract(const Duration(days: 42)),
      );
      expect(BabyAge.weeksForMonths(6), 26);
    });

    test('vaccine reminders and next check after birth', () {
      final now = DateTime(2026, 12, 12, 7);
      // Baby is 40 days old: 6-week vaccines are 2 days away.
      final birth = DateTime(2026, 11, 2);
      final next = AntenatalReminderPlanner.nextPostnatalEvent(
        birth,
        today: now,
      );
      expect(next!.title, '6-week vaccines & check-up');
      expect(next.inDays, 2);

      final plans = AntenatalReminderPlanner.plan(
        now: now,
        isPregnant: false,
        estimatedDueDate: null,
        babyBirthDate: birth,
        visits: const [],
      );
      final titles = plans.map((p) => p.title).toList();
      expect(titles, contains('6-week vaccines & check-up'));
      expect(titles, contains('Tomorrow: 6-week vaccines & check-up'));
      expect(titles.any((t) => t.startsWith('Baby is 5 weeks')), isTrue);
    });
  });
}
