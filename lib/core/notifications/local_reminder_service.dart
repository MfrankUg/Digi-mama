import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import 'antenatal_reminder_planner.dart';
import '../localization/tr.dart';

class ScheduledReminderPlan {
  const ScheduledReminderPlan({
    required this.id,
    required this.title,
    required this.body,
    required this.scheduledAt,
    required this.channelId,
    this.category = ReminderCategory.visit,
  });

  final int id;
  final String title;
  final String body;
  final DateTime scheduledAt;
  final String channelId;
  final ReminderCategory category;
}

/// Offline-first local reminder delivery.
///
/// On Android, reminders are handed to the OS scheduler via
/// flutter_local_notifications, so they pop up even when DigiMama is closed
/// (and survive reboots). On web and in tests the native layer is a no-op;
/// the in-app pop-up host still shows reminders while the app is open.
class LocalReminderService {
  LocalReminderService._();

  static final LocalReminderService instance = LocalReminderService._();

  /// Kept for older call sites; returns the shared instance.
  factory LocalReminderService() => instance;

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  final Map<int, ScheduledReminderPlan> _scheduled = {};
  bool _initialized = false;
  bool _nativeReady = false;

  static bool get _isAndroid => !kIsWeb && Platform.isAndroid;

  List<ScheduledReminderPlan> get scheduledReminders =>
      List.unmodifiable(_scheduled.values);

  Future<void> initialize() async {
    if (_initialized) return;
    _initialized = true;
    if (!_isAndroid) return;
    try {
      tzdata.initializeTimeZones();
      final local = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(local.identifier));
      await _plugin.initialize(
        settings: InitializationSettings(
          android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        ),
      );
      _nativeReady = true;
    } catch (e) {
      debugPrint('Reminder notifications unavailable: $e');
    }
  }

  /// Asks for Android 13+ notification permission. Returns true if granted
  /// (or not needed on this platform).
  Future<bool> requestPermission() async {
    await initialize();
    if (!_nativeReady) return true;
    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    return await android?.requestNotificationsPermission() ?? true;
  }

  NotificationDetails _details(ScheduledReminderPlan plan) {
    final (name, description) = switch (plan.channelId) {
      'digimama_appointments' => (
        tr('Antenatal visits'),
        tr('Reminders before your antenatal visits'),
      ),
      'digimama_tips' => (
        tr('Pregnancy week tips'),
        tr('Antenatal suggestions for your pregnancy week'),
      ),
      _ => (tr('Daily care'), tr('Iron, water and baby movement reminders')),
    };
    return NotificationDetails(
      android: AndroidNotificationDetails(
        plan.channelId,
        name,
        channelDescription: description,
        importance: Importance.high,
        priority: Priority.high,
        styleInformation: BigTextStyleInformation(plan.body),
      ),
    );
  }

  /// Pure helper to compute an appointment reminder 24 hours prior (or 1 hour
  /// from now if the visit is already within 24 hours).
  static ScheduledReminderPlan buildAppointmentReminder({
    required int id,
    required String appointmentTitle,
    required String facility,
    required DateTime appointmentTime,
    DateTime? now,
  }) {
    final current = now ?? DateTime.now();
    final dayBefore = appointmentTime.subtract(const Duration(hours: 24));
    final fireAt = dayBefore.isAfter(current)
        ? dayBefore
        : current.add(const Duration(hours: 1));
    return ScheduledReminderPlan(
      id: id,
      title: tr('Upcoming Visit: {appointmentTitle}', {'appointmentTitle': appointmentTitle}),
      body:
          tr('At {facility}. Tap to review your midwife questions & transport plan.', {'facility': facility}),
      scheduledAt: fireAt,
      channelId: 'digimama_appointments',
    );
  }

  Future<bool> scheduleReminder(ScheduledReminderPlan plan) async {
    await initialize();
    _scheduled[plan.id] = plan;
    if (!_nativeReady || !plan.scheduledAt.isAfter(DateTime.now())) {
      return true;
    }
    try {
      await _plugin.zonedSchedule(
        id: plan.id,
        title: plan.title,
        body: plan.body,
        scheduledDate: tz.TZDateTime.from(plan.scheduledAt, tz.local),
        notificationDetails: _details(plan),
        // Inexact keeps battery use low and needs no exact-alarm permission.
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      );
      return true;
    } catch (e) {
      debugPrint('Could not schedule reminder ${plan.id}: $e');
      return false;
    }
  }

  /// Replaces every scheduled reminder with [plans].
  Future<void> replaceAll(List<ScheduledReminderPlan> plans) async {
    await cancelAll();
    for (final plan in plans) {
      await scheduleReminder(plan);
    }
  }

  /// Shows a system notification right now (Android only).
  Future<void> showNow(ScheduledReminderPlan plan) async {
    await initialize();
    if (!_nativeReady) return;
    await _plugin.show(
      id: plan.id,
      title: plan.title,
      body: plan.body,
      notificationDetails: _details(plan),
    );
  }

  Future<void> cancelReminder(int id) async {
    _scheduled.remove(id);
    if (_nativeReady) await _plugin.cancel(id: id);
  }

  Future<void> cancelAll() async {
    _scheduled.clear();
    if (_nativeReady) await _plugin.cancelAll();
  }
}
