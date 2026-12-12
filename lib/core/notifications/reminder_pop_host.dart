import 'dart:async';
import 'dart:collection';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../features/asha/asha_controller.dart';
import '../../shared/providers/app_providers.dart';
import '../theme/digimama_colors.dart';
import '../theme/digimama_typography.dart';
import 'antenatal_reminder_planner.dart';
import 'local_reminder_service.dart';
import '../localization/tr.dart';

/// Watches antenatal reminder plans, pops due reminders as an in-app banner
/// in real time, and keeps the Android OS schedule in sync for when the app
/// is closed.
class ReminderPopHost extends ConsumerStatefulWidget {
  const ReminderPopHost({
    super.key,
    required this.active,
    required this.onOpenVisits,
  });

  /// False on splash, onboarding and the SOS page: reminders queue up and
  /// pop once the mother is back in the app.
  final bool active;

  /// Opens the CareLoop journey (for visit reminders).
  final VoidCallback onOpenVisits;

  @override
  ConsumerState<ReminderPopHost> createState() => _ReminderPopHostState();
}

class _ReminderPopHostState extends ConsumerState<ReminderPopHost> {
  static const _prefsKey = 'digimama_shown_reminder_ids';
  static const _stale = Duration(hours: 6);
  static const _autoHide = Duration(seconds: 10);

  final Set<int> _shown = {};
  final Queue<ScheduledReminderPlan> _queue = Queue();
  ScheduledReminderPlan? _current;
  Timer? _ticker;
  Timer? _hideTimer;
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    _loadShown();
    _ticker = Timer.periodic(const Duration(seconds: 15), (_) => _checkDue());
    // Keep the OS schedule in step with the plan (Android; no-op elsewhere).
    ref.listenManual<List<ScheduledReminderPlan>>(antenatalRemindersProvider, (
      _,
      plans,
    ) {
      ref
          .read(reminderServiceProvider)
          .replaceAll(plans.where((p) => !_shown.contains(p.id)).toList());
      WidgetsBinding.instance.addPostFrameCallback((_) => _checkDue());
    }, fireImmediately: true);
    ref.listenManual<ScheduledReminderPlan?>(manualReminderProvider, (_, plan) {
      if (plan == null) return;
      _queue.addFirst(plan);
      ref.read(reminderServiceProvider).showNow(plan);
      ref.read(manualReminderProvider.notifier).state = null;
      _showNext();
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    _hideTimer?.cancel();
    super.dispose();
  }

  Future<void> _loadShown() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final ids = prefs.getStringList(_prefsKey) ?? const [];
      _shown.addAll(ids.map(int.tryParse).whereType<int>());
    } catch (_) {
      // Preferences unavailable (e.g. tests): remember in memory only.
    }
    _loaded = true;
    _checkDue();
  }

  Future<void> _saveShown() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final ids = _shown.toList();
      final recent = ids.length > 300 ? ids.sublist(ids.length - 300) : ids;
      await prefs.setStringList(
        _prefsKey,
        recent.map((e) => e.toString()).toList(),
      );
    } catch (_) {}
  }

  void _checkDue() {
    if (!mounted || !_loaded) return;
    final now = DateTime.now();
    final plans = ref.read(antenatalRemindersProvider);
    for (final plan in plans) {
      if (_shown.contains(plan.id)) continue;
      if (plan.scheduledAt.isAfter(now)) continue;
      if (now.difference(plan.scheduledAt) > _stale) continue;
      if (_queue.any((p) => p.id == plan.id) || _current?.id == plan.id) {
        continue;
      }
      _queue.add(plan);
    }
    _showNext();
  }

  void _showNext() {
    if (!mounted || !widget.active || _current != null || _queue.isEmpty) {
      return;
    }
    final next = _queue.removeFirst();
    _shown.add(next.id);
    _saveShown();
    // The in-app banner replaces the system notification while open.
    ref.read(reminderServiceProvider).cancelReminder(next.id);
    setState(() => _current = next);
    _hideTimer?.cancel();
    _hideTimer = Timer(_autoHide, _dismiss);
  }

  void _dismiss() {
    _hideTimer?.cancel();
    if (!mounted) return;
    setState(() => _current = null);
    // Small gap so stacked reminders feel like separate pops.
    Timer(const Duration(milliseconds: 600), _showNext);
  }

  void _open(ScheduledReminderPlan plan) {
    _dismiss();
    if (plan.category == ReminderCategory.visit) widget.onOpenVisits();
  }

  @override
  void didUpdateWidget(covariant ReminderPopHost oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.active && !oldWidget.active) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _showNext());
    }
  }

  @override
  Widget build(BuildContext context) {
    // Keep the OS schedule in step with the plan (Android; no-op elsewhere).
    final plan = _current;
    final visible = plan != null && widget.active;
    final reduceMotion = MediaQuery.of(context).disableAnimations;

    return Positioned(
      left: 0,
      right: 0,
      top: 0,
      child: SafeArea(
        bottom: false,
        child: IgnorePointer(
          ignoring: !visible,
          child: AnimatedSlide(
            offset: visible ? Offset.zero : const Offset(0, -1.3),
            duration: reduceMotion
                ? Duration.zero
                : const Duration(milliseconds: 320),
            curve: Curves.easeOutCubic,
            child: AnimatedOpacity(
              opacity: visible ? 1 : 0,
              duration: const Duration(milliseconds: 200),
              child: plan == null
                  ? const SizedBox.shrink()
                  : _ReminderBanner(
                      plan: plan,
                      onTap: () => _open(plan),
                      onClose: _dismiss,
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ReminderBanner extends StatelessWidget {
  const _ReminderBanner({
    required this.plan,
    required this.onTap,
    required this.onClose,
  });

  final ScheduledReminderPlan plan;
  final VoidCallback onTap;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final (icon, tint) = switch (plan.category) {
      ReminderCategory.medication => (
        Icons.medication_rounded,
        DigiMamaColors.coralTintStart,
      ),
      ReminderCategory.hydration => (
        Icons.water_drop_rounded,
        DigiMamaColors.skyTintStart,
      ),
      ReminderCategory.visit => (
        Icons.event_available_rounded,
        DigiMamaColors.butterTint,
      ),
      ReminderCategory.movement => (
        Icons.child_friendly_rounded,
        DigiMamaColors.lightMint,
      ),
      ReminderCategory.milestone => (
        Icons.auto_awesome_rounded,
        DigiMamaColors.lightMint,
      ),
    };

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
      child: Semantics(
        container: true,
        liveRegion: true,
        label: 'Reminder: ${plan.title}. ${plan.body}',
        child: Material(
          color: DigiMamaColors.surfaceWhite,
          elevation: 10,
          shadowColor: const Color(0x33000000),
          borderRadius: BorderRadius.circular(22),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(22),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 12, 4, 12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: tint,
                      shape: BoxShape.circle,
                    ),
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        Positioned.fill(
                          child: Image.asset(
                            AshaMood.showingReminder.assetPath,
                            fit: BoxFit.contain,
                          ),
                        ),
                        Positioned(
                          right: -4,
                          bottom: -4,
                          child: Container(
                            padding: const EdgeInsets.all(3),
                            decoration: const BoxDecoration(
                              color: DigiMamaColors.primaryTeal,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(icon, size: 12, color: Colors.white),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          tr('ASHA REMINDER'),
                          style: DigiMamaTypography.overline().copyWith(
                            fontSize: 10,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          plan.title,
                          style: DigiMamaTypography.bodyMedium(
                            color: DigiMamaColors.textHeading,
                          ).copyWith(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          plan.body,
                          style: DigiMamaTypography.caption(),
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  // No IconButton tooltip: this banner sits above the
                  // Navigator, outside any Overlay.
                  Semantics(
                    button: true,
                    label: tr('Dismiss reminder'),
                    excludeSemantics: true,
                    child: InkResponse(
                      onTap: onClose,
                      radius: 22,
                      child: const SizedBox(
                        width: 44,
                        height: 44,
                        child: Icon(
                          Icons.close_rounded,
                          size: 20,
                          color: DigiMamaColors.textSubtle,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
