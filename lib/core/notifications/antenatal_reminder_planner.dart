import '../../shared/data/pregnancy_week_guide.dart';
import '../localization/tr.dart';
import 'local_reminder_service.dart';

/// Kind of reminder, used for the pop-up icon and tap action.
enum ReminderCategory { medication, hydration, visit, milestone, movement }

/// One antenatal suggestion tied to a pregnancy week.
class _WeekSuggestion {
  const _WeekSuggestion(
    this.week,
    this.title,
    this.body, {
    this.category = ReminderCategory.milestone,
  });

  final int week;
  final String title;
  final String body;
  final ReminderCategory category;
}

/// Pure, offline planner that turns the mother's pregnancy week, due date and
/// booked visits into concrete reminder times.
///
/// Schedule follows the WHO 8-contact antenatal model used in Uganda:
/// contacts at weeks 12, 20, 26, 30, 34, 36, 38 and 40, plus daily
/// iron-folic acid, hydration, and kick counts from week 28.
class AntenatalReminderPlanner {
  const AntenatalReminderPlanner._();

  /// How far ahead reminders are planned (and handed to the OS scheduler).
  static const Duration horizon = Duration(days: 7);

  static const List<int> ancContactWeeks = [12, 20, 26, 30, 34, 36, 38, 40];

  static List<_WeekSuggestion> get _weekSuggestions => [
    _WeekSuggestion(
      13,
      tr('Malaria prevention'),
      tr(
        'From 13 weeks, ask at your antenatal visit about malaria prevention tablets (IPTp). Sleep under a treated mosquito net every night.',
      ),
    ),
    _WeekSuggestion(
      18,
      tr('Ultrasound scan'),
      tr(
        'Try to have an ultrasound scan before 24 weeks. It checks your baby\'s growth and your due date.',
      ),
    ),
    _WeekSuggestion(
      20,
      tr('Tetanus protection'),
      tr(
        'Ask your midwife if you need a tetanus (Td) vaccine to protect you and your baby.',
      ),
    ),
    _WeekSuggestion(
      24,
      tr('Blood pressure & sugar'),
      tr(
        'Ask for your blood pressure and blood sugar to be checked at your next visit.',
      ),
    ),
    _WeekSuggestion(
      28,
      tr('Start counting kicks'),
      tr(
        'From now, notice your baby\'s movements every day. Fewer movements than usual? Contact your health worker right away.',
      ),
      category: ReminderCategory.movement,
    ),
    _WeekSuggestion(
      32,
      tr('Make your birth plan'),
      tr(
        'Decide where you will give birth, who will go with you, and how you will get there, day or night. Save money for transport.',
      ),
    ),
    _WeekSuggestion(
      36,
      tr('Pack your bag'),
      tr(
        'Pack your mama kit, baby clothes, your maternity card and ID. Keep the bag by the door.',
      ),
    ),
  ];

  /// Builds every reminder due between [now] and [now] + [horizon].
  ///
  /// Suggestions for the current week are scheduled a few seconds from [now]
  /// (if their usual time has passed) so they pop up right away; callers
  /// should de-duplicate by [ScheduledReminderPlan.id].
  static List<ScheduledReminderPlan> plan({
    required DateTime now,
    required bool isPregnant,
    required DateTime? estimatedDueDate,
    required List<({String title, String facility, DateTime at})> visits,
    DateTime? babyBirthDate,
  }) {
    final plans = <ScheduledReminderPlan>[];
    final end = now.add(horizon);
    final today = DateTime(now.year, now.month, now.day);

    if (isPregnant && estimatedDueDate != null) {
      final conception = estimatedDueDate.subtract(const Duration(days: 280));
      int weekOn(DateTime day) => day.difference(conception).inDays ~/ 7;

      // Daily routines.
      for (var d = 0; d <= horizon.inDays; d++) {
        final day = today.add(Duration(days: d));
        final week = weekOn(day);
        if (week < 4 || week > 42) continue;
        final key = _dayKey(day);

        _addIfInWindow(
          plans,
          now,
          end,
          ScheduledReminderPlan(
            id: stableId('iron-$key'),
            title: tr('Iron & folic acid'),
            body: tr(
              'Time for today\'s iron-folic acid tablet. Take it with water or juice, not tea.',
            ),
            scheduledAt: day.add(const Duration(hours: 8)),
            channelId: 'digimama_daily',
            category: ReminderCategory.medication,
          ),
        );
        for (final (hour, minute) in [(11, 0), (15, 30)]) {
          _addIfInWindow(
            plans,
            now,
            end,
            ScheduledReminderPlan(
              id: stableId('water-$key-$hour'),
              title: tr('Drink some water'),
              body: tr(
                'A glass of clean, safe water now helps you and your baby.',
              ),
              scheduledAt: day.add(Duration(hours: hour, minutes: minute)),
              channelId: 'digimama_daily',
              category: ReminderCategory.hydration,
            ),
          );
        }
        if (week >= 28) {
          _addIfInWindow(
            plans,
            now,
            end,
            ScheduledReminderPlan(
              id: stableId('kicks-$key'),
              title: tr('Baby movement check'),
              body: tr(
                'Lie on your left side and count your baby\'s movements. Fewer than usual? Contact your health worker today.',
              ),
              scheduledAt: day.add(const Duration(hours: 19)),
              channelId: 'digimama_daily',
              category: ReminderCategory.movement,
            ),
          );
        }
      }

      // Week-based suggestions: this week and any week starting in the window.
      final currentWeek = weekOn(now);
      for (var week = currentWeek; week <= weekOn(end); week++) {
        final weekStart = conception.add(Duration(days: week * 7));
        final usual = DateTime(
          weekStart.year,
          weekStart.month,
          weekStart.day,
          9,
          30,
        );
        // Already past this week's usual time: pop it shortly.
        final at = usual.isBefore(now)
            ? now.add(const Duration(seconds: 5))
            : usual;

        if (week >= 4 && week <= 42) {
          final guide = PregnancyWeekGuides.forWeek(week);
          _addIfInWindow(
            plans,
            now,
            end,
            ScheduledReminderPlan(
              id: stableId('week-guide-$week'),
              title: tr('Week {week}: what to do', {'week': week}),
              body: guide.todos.join(' '),
              scheduledAt: at.add(const Duration(seconds: 1)),
              channelId: 'digimama_tips',
              category: ReminderCategory.milestone,
            ),
            inclusiveStart: true,
          );
        }
        if (ancContactWeeks.contains(week)) {
          _addIfInWindow(
            plans,
            now,
            end,
            ScheduledReminderPlan(
              id: stableId('anc-week-$week'),
              title: tr('Antenatal visit due (week {week})', {'week': week}),
              body: tr(
                'This week is one of your recommended antenatal visits. Book or confirm it in CareLoop and bring your maternity card.',
              ),
              scheduledAt: at,
              channelId: 'digimama_appointments',
              category: ReminderCategory.visit,
            ),
            inclusiveStart: true,
          );
        }
        for (final s in _weekSuggestions.where((s) => s.week == week)) {
          _addIfInWindow(
            plans,
            now,
            end,
            ScheduledReminderPlan(
              id: stableId('tip-week-$week-${s.title}'),
              title: s.title,
              body: s.body,
              scheduledAt: at.add(const Duration(seconds: 2)),
              channelId: 'digimama_tips',
              category: s.category,
            ),
            inclusiveStart: true,
          );
        }
      }
    }

    if (!isPregnant && babyBirthDate != null) {
      _planPostpartum(plans, now, end, babyBirthDate);
    }

    // Booked visits: evening before and two hours before.
    for (final v in visits) {
      if (!v.at.isAfter(now)) continue;
      final dayBefore = DateTime(
        v.at.year,
        v.at.month,
        v.at.day,
      ).subtract(const Duration(hours: 6)); // 18:00 the day before
      _addIfInWindow(
        plans,
        now,
        end,
        ScheduledReminderPlan(
          id: stableId('visit-eve-${v.title}-${v.at.toIso8601String()}'),
          title: tr('Visit tomorrow: {title}', {'title': v.title}),
          body: tr(
            'At {facility}. Plan your transport and review your questions for the midwife.',
            {'facility': v.facility},
          ),
          scheduledAt: dayBefore,
          channelId: 'digimama_appointments',
          category: ReminderCategory.visit,
        ),
      );
      _addIfInWindow(
        plans,
        now,
        end,
        ScheduledReminderPlan(
          id: stableId('visit-soon-${v.title}-${v.at.toIso8601String()}'),
          title: tr('Visit in 2 hours: {title}', {'title': v.title}),
          body: tr('At {facility}. Remember your maternity card.', {
            'facility': v.facility,
          }),
          scheduledAt: v.at.subtract(const Duration(hours: 2)),
          channelId: 'digimama_appointments',
          category: ReminderCategory.visit,
        ),
      );
    }

    plans.sort((a, b) => a.scheduledAt.compareTo(b.scheduledAt));
    return plans;
  }

  /// Postnatal checks and vaccine days by baby's age (in days), Uganda
  /// UNEPI schedule.
  static List<(int, String, String)> get postnatalEvents => [
    (
      2,
      tr('Postnatal check due'),
      tr('Have a check for you and baby in the first 2 to 3 days after birth.'),
    ),
    (
      7,
      tr('1-week postnatal check'),
      tr('Go for your 1-week postnatal check today or tomorrow.'),
    ),
    (
      42,
      tr('6-week vaccines & check-up'),
      tr(
        'Baby\'s 6-week vaccines are due: polio, DPT-HepB-Hib, PCV and rotavirus. Ask about family planning at your check.',
      ),
    ),
    (
      70,
      tr('10-week vaccines'),
      tr('Baby\'s 10-week vaccines are due. Bring the child health card.'),
    ),
    (
      98,
      tr('14-week vaccines'),
      tr(
        'Baby\'s 14-week vaccines are due, including IPV. Bring the child health card.',
      ),
    ),
    (
      183,
      tr('6 months: vitamin A & first foods'),
      tr(
        'Baby is 6 months: time for vitamin A and soft first foods. Keep breastfeeding.',
      ),
    ),
    (
      274,
      tr('9-month vaccines'),
      tr('Baby\'s measles-rubella vaccine is due at 9 months.'),
    ),
  ];

  /// The next postnatal check or vaccine on or after [today], with days to go.
  static ({String title, int inDays})? nextPostnatalEvent(
    DateTime birthDate, {
    DateTime? today,
  }) {
    final now = today ?? DateTime.now();
    final day = DateTime(now.year, now.month, now.day);
    final birth = DateTime(birthDate.year, birthDate.month, birthDate.day);
    for (final (days, title, _) in postnatalEvents) {
      final inDays = birth.add(Duration(days: days)).difference(day).inDays;
      if (inDays >= 0) return (title: title, inDays: inDays);
    }
    return null;
  }

  static void _planPostpartum(
    List<ScheduledReminderPlan> plans,
    DateTime now,
    DateTime end,
    DateTime birthDate,
  ) {
    final birth = DateTime(birthDate.year, birthDate.month, birthDate.day);
    DateTime popAt(DateTime day) {
      final usual = day.add(const Duration(hours: 9, minutes: 30));
      return usual.isBefore(now) ? now.add(const Duration(seconds: 5)) : usual;
    }

    // Weekly "what to do" for the baby's age in weeks.
    final firstWeek = now.difference(birth).inDays ~/ 7;
    final lastWeek = end.difference(birth).inDays ~/ 7;
    for (var week = firstWeek; week <= lastWeek && week <= 52; week++) {
      if (week < 0) continue;
      final start = birth.add(Duration(days: week * 7));
      // Only pop "this week" if it started today or later, or for the
      // current week (so a new user sees it once).
      if (start.isBefore(now) && week != firstWeek) continue;
      final guide = PostpartumWeekGuides.forWeek(week);
      _addIfInWindow(
        plans,
        now,
        end,
        ScheduledReminderPlan(
          id: stableId('pp-week-${birth.toIso8601String()}-$week'),
          title: week == 0
              ? tr('Your baby\'s first week')
              : tr('Baby is {week} weeks: what to do', {'week': week}),
          body: guide.todos.join(' '),
          scheduledAt: popAt(start).add(const Duration(seconds: 1)),
          channelId: 'digimama_tips',
          category: ReminderCategory.milestone,
        ),
        inclusiveStart: true,
      );
    }

    for (final (days, title, body) in postnatalEvents) {
      final day = birth.add(Duration(days: days));
      // Also remind the day before vaccines and checks.
      for (final (offset, prefix) in [(-1, tr('Tomorrow: ')), (0, '')]) {
        final d = day.add(Duration(days: offset));
        final dayStart = DateTime(d.year, d.month, d.day);
        if (dayStart.isBefore(DateTime(now.year, now.month, now.day))) {
          continue;
        }
        _addIfInWindow(
          plans,
          now,
          end,
          ScheduledReminderPlan(
            id: stableId('pp-event-${birth.toIso8601String()}-$days-$offset'),
            title: '$prefix$title',
            body: body,
            scheduledAt: offset == 0
                ? popAt(dayStart)
                : dayStart.add(const Duration(hours: 18)),
            channelId: 'digimama_appointments',
            category: ReminderCategory.visit,
          ),
          inclusiveStart: true,
        );
      }
    }
  }

  static void _addIfInWindow(
    List<ScheduledReminderPlan> plans,
    DateTime now,
    DateTime end,
    ScheduledReminderPlan plan, {
    bool inclusiveStart = false,
  }) {
    final at = plan.scheduledAt;
    final afterStart = inclusiveStart ? !at.isBefore(now) : at.isAfter(now);
    if (afterStart && at.isBefore(end)) plans.add(plan);
  }

  static String _dayKey(DateTime d) => '${d.year}-${d.month}-${d.day}';

  /// Deterministic 31-bit id (FNV-1a), stable across app launches so
  /// already-shown reminders can be remembered.
  static int stableId(String key) {
    var hash = 0x811c9dc5;
    for (final unit in key.codeUnits) {
      hash ^= unit;
      hash = (hash * 0x01000193) & 0xFFFFFFFF;
    }
    return hash & 0x7FFFFFFF;
  }
}
