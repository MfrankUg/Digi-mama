import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/calling/call_launcher.dart';
import '../../core/design_system/digimama_widgets.dart';
import '../../core/notifications/antenatal_reminder_planner.dart';
import '../../core/notifications/local_reminder_service.dart';
import '../../core/theme/digimama_colors.dart';
import '../../core/theme/digimama_typography.dart';
import '../../shared/models/maternal_models.dart';
import '../../shared/providers/app_providers.dart';
import 'sos_alarm_player.dart';

enum _SosStage { standby, countdown, active }

class _EmergencyTypeOption {
  const _EmergencyTypeOption({
    required this.id,
    required this.label,
    required this.icon,
  });

  final String id;
  final String label;
  final IconData icon;
}

/// Minimal, card-free 2-state Emergency SOS screen:
/// 1. Standby: Location bar, concise prompt, sculpted 3D coral SOS orb
///    (hold 3s or tap), triage chips, and horizontal avatar Emergency Circle.
/// 2. Active Radar & Alarm: Pulsing coral radar rings with orbiting contact
///    avatars, 5-second countdown, loud synthesized siren + haptics, one-tap call.
class SosScreen extends ConsumerStatefulWidget {
  const SosScreen({super.key, required this.onBack});

  final VoidCallback onBack;

  @override
  ConsumerState<SosScreen> createState() => _SosScreenState();
}

class _SosScreenState extends ConsumerState<SosScreen>
    with TickerProviderStateMixin {
  static const _relationships = <String>[
    'Partner',
    'Mother',
    'Sister',
    'Midwife',
    'Friend',
  ];

  static const _emergencyTypes = <_EmergencyTypeOption>[
    _EmergencyTypeOption(
      id: 'medical',
      label: 'Medical',
      icon: Icons.medical_services_outlined,
    ),
    _EmergencyTypeOption(
      id: 'pain',
      label: 'Pain',
      icon: Icons.monitor_heart_outlined,
    ),
    _EmergencyTypeOption(
      id: 'bleeding',
      label: 'Bleeding',
      icon: Icons.water_drop_outlined,
    ),
    _EmergencyTypeOption(
      id: 'baby',
      label: 'Baby',
      icon: Icons.child_care_outlined,
    ),
    _EmergencyTypeOption(
      id: 'transport',
      label: 'Transport',
      icon: Icons.local_hospital_outlined,
    ),
    _EmergencyTypeOption(
      id: 'unsafe',
      label: 'Unsafe',
      icon: Icons.shield_outlined,
    ),
  ];

  static const _previewAvatars = <String>[
    'assets/images/dr-grace.jpg',
    'assets/images/midwife-sarah.jpg',
    'assets/images/avatar-sarah.jpg',
    'assets/images/crushing_it_belly.jpg',
  ];

  late final AnimationController _radarCtrl;
  late final AnimationController _holdCtrl;
  final SosAlarmPlayer _alarm = SosAlarmPlayer();

  _SosStage _stage = _SosStage.standby;
  int _countdownSeconds = 5;
  Timer? _countdownTimer;
  bool _alarmMuted = false;
  String _selectedEmergencyId = 'medical';

  String get _selectedEmergencyLabel => _emergencyTypes
      .firstWhere(
        (e) => e.id == _selectedEmergencyId,
        orElse: () => _emergencyTypes.first,
      )
      .label;

  @override
  void initState() {
    super.initState();
    _radarCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    )..repeat();

    _holdCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    )..addStatusListener((status) {
      if (status == AnimationStatus.completed &&
          _stage == _SosStage.standby &&
          mounted) {
        _holdCtrl.reset();
        _beginEmergencyCountdown();
      }
    });
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    unawaited(_alarm.dispose());
    _radarCtrl.dispose();
    _holdCtrl.dispose();
    super.dispose();
  }

  // ------------------------------------------------------- SOS & Alarm flow

  void _onHoldStart() {
    if (_stage != _SosStage.standby) return;
    HapticFeedback.selectionClick();
    _holdCtrl.forward(from: 0);
  }

  void _onHoldEnd() {
    if (_holdCtrl.isAnimating && _holdCtrl.value < 1.0) {
      _holdCtrl.reverse();
    }
  }

  void _beginEmergencyCountdown() {
    if (_stage != _SosStage.standby) return;
    _countdownTimer?.cancel();
    setState(() {
      _stage = _SosStage.countdown;
      _countdownSeconds = 5;
      _alarmMuted = false;
    });
    unawaited(_alarm.setMuted(false));
    unawaited(_alarm.playCountdownBeep());

    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_countdownSeconds <= 1) {
        timer.cancel();
        _activateFullEmergency();
      } else {
        setState(() => _countdownSeconds--);
        unawaited(_alarm.playCountdownBeep());
      }
    });
  }

  Future<void> _activateFullEmergency() async {
    if (!mounted) return;
    setState(() {
      _stage = _SosStage.active;
      _countdownSeconds = 0;
    });

    await _alarm.startAlarm();

    final profile = ref.read(userProfileProvider);
    final contacts = ref.read(emergencyContactsProvider);
    unawaited(
      ref
          .read(syncServiceProvider)
          .enqueueMutation(
            entityType: 'sos_alert',
            entityId: 'sos-${DateTime.now().millisecondsSinceEpoch}',
            action: 'create',
            payload: {
              'emergency_type': _selectedEmergencyLabel,
              'location': profile.location,
              'contacts_count': contacts.length,
              'triggered_at': DateTime.now().toIso8601String(),
            },
          ),
    );

    unawaited(
      ref
          .read(reminderServiceProvider)
          .showNow(
            ScheduledReminderPlan(
              id: 999001,
              title: 'SOS · $_selectedEmergencyLabel',
              body: 'Alert active at ${profile.location}.',
              scheduledAt: DateTime.now(),
              channelId: 'digimama_daily',
              category: ReminderCategory.visit,
            ),
          ),
    );
  }

  Future<void> _cancelEmergency() async {
    _countdownTimer?.cancel();
    _countdownTimer = null;
    await _alarm.stopAlarm();
    if (!mounted) return;
    setState(() {
      _stage = _SosStage.standby;
      _countdownSeconds = 5;
    });
  }

  Future<void> _toggleAlarmMute() async {
    final next = !_alarmMuted;
    setState(() => _alarmMuted = next);
    await _alarm.setMuted(next);
  }

  Future<void> _testSirenBrief() async {
    await _alarm.playCountdownBeep();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        backgroundColor: Color(0xFF1F2429),
        duration: Duration(seconds: 2),
        content: Text('Alarm sound ready.'),
      ),
    );
  }

  Future<void> _dialNumber(String name, String phone) async {
    final outcome = await CallLauncher.dial(phone);
    if (outcome == CallLaunchResult.invalid) return;
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: const Color(0xFF1F2429),
        content: Text(
          outcome == CallLaunchResult.opened
              ? 'Calling $name ($phone)'
              : '$name: $phone (copied)',
        ),
      ),
    );
  }

  void _openAddContactSheet({EmergencyContact? existing}) {
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final phoneCtrl = TextEditingController(text: existing?.phone ?? '');
    String relationship =
        existing != null && _relationships.contains(existing.relationship)
        ? existing.relationship
        : 'Partner';
    String? error;

    showDigiMamaSheet(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  existing == null ? 'Add Contact' : 'Edit Contact',
                  style: DigiMamaTypography.cardTitle(),
                ),
                if (existing != null)
                  TextButton(
                    onPressed: () async {
                      await ref
                          .read(emergencyContactsProvider.notifier)
                          .deleteContact(existing.id);
                      if (ctx.mounted) Navigator.of(ctx).pop();
                    },
                    style: TextButton.styleFrom(
                      foregroundColor: const Color(0xFFD92D20),
                    ),
                    child: const Text('Remove'),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _relationships.map((rel) {
                final selected = relationship == rel;
                return ChoiceChip(
                  label: Text(rel),
                  selected: selected,
                  onSelected: (_) => setSheetState(() => relationship = rel),
                  selectedColor: const Color(0xFF16181A),
                  backgroundColor: const Color(0xFFF3F4F6),
                  labelStyle: DigiMamaTypography.caption(
                    color: selected ? Colors.white : const Color(0xFF1F2937),
                  ).copyWith(fontWeight: FontWeight.w600),
                  shape: const StadiumBorder(),
                  side: BorderSide.none,
                  showCheckmark: false,
                );
              }).toList(),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: nameCtrl,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                hintText: 'Name',
                prefixIcon: Icon(Icons.person_outline_rounded),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: phoneCtrl,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(
                hintText: '+256 700 123 456',
                prefixIcon: Icon(Icons.phone_outlined),
              ),
            ),
            if (error != null) ...[
              const SizedBox(height: 8),
              Text(
                error!,
                style: DigiMamaTypography.caption(
                  color: const Color(0xFFD92D20),
                ),
              ),
            ],
            const SizedBox(height: 14),
            ElevatedButton(
              onPressed: () async {
                final name = nameCtrl.text.trim();
                final phone = phoneCtrl.text.trim();
                final digits = CallLauncher.sanitize(phone).replaceAll('+', '');
                if (name.isEmpty || digits.length < 7) {
                  setSheetState(() => error = 'Enter a valid name and number.');
                  return;
                }
                await ref
                    .read(emergencyContactsProvider.notifier)
                    .saveContact(
                      existingId: existing?.id,
                      name: name,
                      relationship: relationship,
                      phone: phone,
                    );
                if (ctx.mounted) Navigator.of(ctx).pop();
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFFF5A52),
                foregroundColor: Colors.white,
              ),
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }

  // -------------------------------------------------------------------- UI

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(userProfileProvider);
    final contacts = ref.watch(emergencyContactsProvider);

    return PopScope(
      canPop: _stage == _SosStage.standby,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _stage != _SosStage.standby) {
          _cancelEmergency();
        }
      },
      child: Scaffold(
        backgroundColor: DigiMamaColors.surfaceSoft,
        body: AnimatedSwitcher(
          duration: const Duration(milliseconds: 340),
          switchInCurve: Curves.easeOutCubic,
          switchOutCurve: Curves.easeInCubic,
          child: _stage == _SosStage.standby
              ? _buildStandbyView(profile, contacts)
              : _buildRadarAlertView(profile, contacts),
        ),
      ),
    );
  }

  // ======================== STATE 1: CENTERED STANDBY ========================

  Widget _buildStandbyView(
    UserProfile profile,
    List<EmergencyContact> contacts,
  ) {
    final location = profile.location.trim().isEmpty
        ? 'Kampala, Uganda'
        : profile.location.trim();
    final primaryContact = contacts.isNotEmpty ? contacts.first : null;

    return Container(
      key: const ValueKey('sos_standby'),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            DigiMamaColors.surfaceWhite,
            DigiMamaColors.surfaceSoft,
            DigiMamaColors.canvas,
          ],
          stops: [0.0, 0.55, 1.0],
        ),
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // 1. Balanced Top Bar: Back · Centered Location Pill · Alarm Test
              Padding(
                padding: const EdgeInsets.only(top: 6, bottom: 10),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    IconButton(
                      onPressed: widget.onBack,
                      style: IconButton.styleFrom(
                        backgroundColor: DigiMamaColors.surfaceWhite,
                        side: const BorderSide(
                          color: DigiMamaColors.borderSubtle,
                        ),
                      ),
                      icon: const Icon(
                        Icons.arrow_back_ios_new_rounded,
                        size: 18,
                        color: DigiMamaColors.textHeading,
                      ),
                      tooltip: 'Back',
                    ),
                    Flexible(
                      child: Container(
                        margin: const EdgeInsets.symmetric(horizontal: 10),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 7,
                        ),
                        decoration: BoxDecoration(
                          color: DigiMamaColors.lightMint,
                          borderRadius: BorderRadius.circular(99),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.location_on_rounded,
                              size: 15,
                              color: DigiMamaColors.primaryTeal,
                            ),
                            const SizedBox(width: 4),
                            Flexible(
                              child: Text(
                                location,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: DigiMamaTypography.caption(
                                  color: DigiMamaColors.deepTeal,
                                ).copyWith(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 12.5,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: _testSirenBrief,
                      style: IconButton.styleFrom(
                        backgroundColor: DigiMamaColors.surfaceWhite,
                        side: const BorderSide(
                          color: DigiMamaColors.borderSubtle,
                        ),
                      ),
                      icon: const Icon(
                        Icons.notifications_active_outlined,
                        size: 20,
                        color: DigiMamaColors.textHeading,
                      ),
                      tooltip: 'Test alarm',
                    ),
                  ],
                ),
              ),

              // 2. Centered, High-Contrast Emergency Prompt
              const SizedBox(height: 6),
              Text(
                'Need Help Now?',
                textAlign: TextAlign.center,
                style: DigiMamaTypography.pageTitle(
                  color: DigiMamaColors.textHeading,
                ).copyWith(fontSize: 26, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 6),
              Text(
                'Tap or hold SOS to sound alarm & alert help',
                textAlign: TextAlign.center,
                style: DigiMamaTypography.body(
                  color: DigiMamaColors.textSecondary,
                ).copyWith(fontSize: 14),
              ),

              // 3. Centered Sculpted 3D SOS Orb in Primary Thumb Zone
              Expanded(
                child: Center(
                  child: Semantics(
                    button: true,
                    label: 'SOS emergency trigger',
                    child: GestureDetector(
                      onTap: _beginEmergencyCountdown,
                      onLongPressStart: (_) => _onHoldStart(),
                      onLongPressEnd: (_) => _onHoldEnd(),
                      onLongPressCancel: _onHoldEnd,
                      child: AnimatedBuilder(
                        animation: Listenable.merge([_radarCtrl, _holdCtrl]),
                        builder: (context, _) {
                          final wave = math.sin(_radarCtrl.value * 2 * math.pi);
                          final breathe = 1.0 + 0.024 * wave;
                          final holdProgress = _holdCtrl.value;
                          return SizedBox(
                            width: 236,
                            height: 236,
                            child: Stack(
                              alignment: Alignment.center,
                              children: [
                                // Soft ambient outer pulse ring
                                Transform.scale(
                                  scale: 1.0 + 0.05 * wave.abs(),
                                  child: Container(
                                    width: 224,
                                    height: 224,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: const Color(
                                        0xFFFF5A52,
                                      ).withValues(alpha: 0.08),
                                    ),
                                  ),
                                ),
                                // Sculpted white bezel ring
                                Container(
                                  width: 196,
                                  height: 196,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: DigiMamaColors.surfaceWhite,
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black.withValues(
                                          alpha: 0.07,
                                        ),
                                        blurRadius: 22,
                                        offset: const Offset(0, 10),
                                      ),
                                    ],
                                  ),
                                ),
                                if (holdProgress > 0.01)
                                  SizedBox(
                                    width: 192,
                                    height: 192,
                                    child: CircularProgressIndicator(
                                      value: holdProgress,
                                      strokeWidth: 5,
                                      backgroundColor: Colors.transparent,
                                      valueColor:
                                          const AlwaysStoppedAnimation<Color>(
                                            Color(0xFFE53935),
                                          ),
                                    ),
                                  ),
                                // Core coral-red 3D SOS orb
                                Transform.scale(
                                  scale: holdProgress > 0 ? 0.95 : breathe,
                                  child: Container(
                                    width: 162,
                                    height: 162,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      gradient: const LinearGradient(
                                        begin: Alignment.topCenter,
                                        end: Alignment.bottomCenter,
                                        colors: [
                                          Color(0xFFFF7A6E),
                                          Color(0xFFFF5249),
                                          Color(0xFFD92D20),
                                        ],
                                      ),
                                      boxShadow: [
                                        BoxShadow(
                                          color: const Color(
                                            0xFFFF5249,
                                          ).withValues(alpha: 0.40),
                                          blurRadius: 26,
                                          offset: const Offset(0, 10),
                                        ),
                                      ],
                                    ),
                                    child: Column(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        const Text(
                                          'SOS',
                                          style: TextStyle(
                                            color: Colors.white,
                                            fontSize: 38,
                                            fontWeight: FontWeight.w900,
                                            letterSpacing: 1.6,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          holdProgress > 0
                                              ? 'Keep holding…'
                                              : 'Tap or Hold 3s',
                                          style: TextStyle(
                                            color: Colors.white.withValues(
                                              alpha: 0.92,
                                            ),
                                            fontSize: 12,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                ),
              ),

              // 4. Uniform 3x2 Emergency Type Grid (symmetric & easy to tap)
              Column(
                children: [
                  for (var row = 0; row < 2; row++) ...[
                    if (row > 0) const SizedBox(height: 10),
                    Row(
                      children: [
                        for (var col = 0; col < 3; col++) ...[
                          if (col > 0) const SizedBox(width: 10),
                          Expanded(
                            child: _buildEmergencyTile(
                              _emergencyTypes[row * 3 + col],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ],
              ),

              const SizedBox(height: 18),

              // 5. Centered Trusted Circle Avatars (tap to call, long-press to edit)
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    for (var i = 0; i < contacts.length; i++)
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        child: GestureDetector(
                          onTap: () =>
                              _dialNumber(contacts[i].name, contacts[i].phone),
                          onLongPress: () =>
                              _openAddContactSheet(existing: contacts[i]),
                          child: SizedBox(
                            width: 56,
                            child: Column(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(2),
                                  decoration: const BoxDecoration(
                                    color: DigiMamaColors.surfaceWhite,
                                    shape: BoxShape.circle,
                                  ),
                                  child: ClipOval(
                                    child: Image.asset(
                                      _previewAvatars[i %
                                          _previewAvatars.length],
                                      width: 44,
                                      height: 44,
                                      fit: BoxFit.cover,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  contacts[i].name.split(' ').first,
                                  textAlign: TextAlign.center,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: DigiMamaTypography.caption(
                                    color: DigiMamaColors.textHeading,
                                  ).copyWith(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      child: GestureDetector(
                        onTap: () => _openAddContactSheet(),
                        child: SizedBox(
                          width: 56,
                          child: Column(
                            children: [
                              Container(
                                width: 48,
                                height: 48,
                                decoration: BoxDecoration(
                                  color: DigiMamaColors.lightMint,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: DigiMamaColors.mintTop,
                                  ),
                                ),
                                child: const Icon(
                                  Icons.add_rounded,
                                  size: 22,
                                  color: DigiMamaColors.primaryTeal,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Add',
                                textAlign: TextAlign.center,
                                style: DigiMamaTypography.caption(
                                  color: DigiMamaColors.primaryTeal,
                                ).copyWith(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              // 6. Easy-to-Reach Bottom Thumb-Zone Instant Call Button
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () => _dialNumber(
                    primaryContact?.name ?? 'Emergency 999',
                    primaryContact?.phone ?? '999',
                  ),
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size(0, 52),
                    backgroundColor: DigiMamaColors.primaryTeal,
                    foregroundColor: Colors.white,
                    shape: const StadiumBorder(),
                    elevation: 0,
                  ),
                  icon: const Icon(Icons.call_rounded, size: 20),
                  label: Text(
                    primaryContact != null
                        ? 'Call ${primaryContact.name.split(' ').first} Now'
                        : 'Call Emergency 999',
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 14),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmergencyTile(_EmergencyTypeOption type) {
    final selected = _selectedEmergencyId == type.id;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () {
          HapticFeedback.selectionClick();
          setState(() => _selectedEmergencyId = type.id);
        },
        borderRadius: BorderRadius.circular(16),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 170),
          height: 64,
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
          decoration: BoxDecoration(
            color: selected
                ? const Color(0xFFFFF1F0)
                : DigiMamaColors.surfaceWhite,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: selected
                  ? const Color(0xFFFF5249)
                  : DigiMamaColors.borderSubtle,
              width: selected ? 1.6 : 1.0,
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                type.icon,
                size: 20,
                color: selected
                    ? const Color(0xFFD92D20)
                    : DigiMamaColors.textSecondary,
              ),
              const SizedBox(height: 5),
              Text(
                type.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: DigiMamaTypography.caption(
                  color: selected
                      ? const Color(0xFFD92D20)
                      : DigiMamaColors.textHeading,
                ).copyWith(
                  fontSize: 12,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ================== STATE 2: RADAR COUNTDOWN & ALARM ==================

  Widget _buildRadarAlertView(
    UserProfile profile,
    List<EmergencyContact> contacts,
  ) {
    final isCounting = _stage == _SosStage.countdown;
    final location = profile.location.trim().isEmpty
        ? 'Kampala, Uganda'
        : profile.location.trim();

    final radarPeople = <({String name, String avatar})>[
      if (contacts.isNotEmpty)
        for (var i = 0; i < math.min(contacts.length, 4); i++)
          (
            name: contacts[i].name.split(' ').first,
            avatar: _previewAvatars[i % _previewAvatars.length],
          )
      else ...[
        (name: 'Midwife', avatar: _previewAvatars[0]),
        (name: 'Sister', avatar: _previewAvatars[1]),
        (name: 'Partner', avatar: _previewAvatars[2]),
        (name: 'Mother', avatar: _previewAvatars[3]),
      ],
    ];

    final primaryContact = contacts.isNotEmpty ? contacts.first : null;

    return Container(
      key: const ValueKey('sos_radar_active'),
      color: Colors.white,
      child: Stack(
        fit: StackFit.expand,
        children: [
          AnimatedBuilder(
            animation: _radarCtrl,
            builder: (context, _) {
              return CustomPaint(
                painter: _RadarWavesPainter(
                  progress: _radarCtrl.value,
                  urgentPulse: !isCounting,
                ),
              );
            },
          ),
          SafeArea(
            child: Column(
              children: [
                const SizedBox(height: 28),
                Text(
                  isCounting ? 'Requesting Help…' : 'SOS Alert Active',
                  textAlign: TextAlign.center,
                  style: DigiMamaTypography.pageTitle(
                    color: const Color(0xFF14171A),
                  ).copyWith(fontSize: 22, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 6),
                Text(
                  '$_selectedEmergencyLabel · $location',
                  style: DigiMamaTypography.caption(
                    color: const Color(0xFF4B5563),
                  ).copyWith(fontSize: 13.5, fontWeight: FontWeight.w500),
                ),

                // Radar center with orbiting avatars
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final cx = constraints.maxWidth / 2;
                      final cy = constraints.maxHeight / 2;
                      final ringRadius =
                          math.min(
                            constraints.maxWidth,
                            constraints.maxHeight,
                          ) *
                          0.36;

                      const orbitAngles = [-2.45, -0.58, 0.25, 2.25];
                      const orbitScale = [1.05, 0.96, 1.02, 0.92];

                      return Stack(
                        clipBehavior: Clip.none,
                        children: [
                          for (var i = 0; i < radarPeople.length; i++)
                            Positioned(
                              left:
                                  cx +
                                  math.cos(
                                        orbitAngles[i % orbitAngles.length],
                                      ) *
                                      ringRadius *
                                      orbitScale[i % orbitScale.length] -
                                  34,
                              top:
                                  cy +
                                  math.sin(
                                        orbitAngles[i % orbitAngles.length],
                                      ) *
                                      ringRadius *
                                      orbitScale[i % orbitScale.length] -
                                  28,
                              child: SizedBox(
                                width: 68,
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.all(2),
                                      decoration: const BoxDecoration(
                                        color: Colors.white,
                                        shape: BoxShape.circle,
                                      ),
                                      child: ClipOval(
                                        child: Image.asset(
                                          radarPeople[i].avatar,
                                          width: 38,
                                          height: 38,
                                          fit: BoxFit.cover,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      radarPeople[i].name,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                        color: Color(0xFF1F2937),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),

                          Center(
                            child: AnimatedBuilder(
                              animation: _radarCtrl,
                              builder: (context, child) {
                                final pulse = isCounting
                                    ? 1.0 +
                                          0.03 *
                                              math.sin(
                                                _radarCtrl.value * 4 * math.pi,
                                              )
                                    : 1.0 +
                                          0.06 *
                                              math.sin(
                                                _radarCtrl.value * 6 * math.pi,
                                              );
                                return Transform.scale(
                                  scale: pulse,
                                  child: child,
                                );
                              },
                              child: Container(
                                width: 174,
                                height: 174,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: Colors.white,
                                  boxShadow: [
                                    BoxShadow(
                                      color: const Color(
                                        0xFFFF5A52,
                                      ).withValues(alpha: 0.34),
                                      blurRadius: 32,
                                      spreadRadius: 4,
                                    ),
                                  ],
                                ),
                                child: Center(
                                  child: Container(
                                    width: 142,
                                    height: 142,
                                    decoration: const BoxDecoration(
                                      shape: BoxShape.circle,
                                      gradient: LinearGradient(
                                        begin: Alignment.topCenter,
                                        end: Alignment.bottomCenter,
                                        colors: [
                                          Color(0xFFFF7A6E),
                                          Color(0xFFFF5A52),
                                          Color(0xFFEA4335),
                                        ],
                                      ),
                                    ),
                                    child: Center(
                                      child: isCounting
                                          ? Text(
                                              _countdownSeconds
                                                  .toString()
                                                  .padLeft(2, '0'),
                                              style: const TextStyle(
                                                color: Colors.white,
                                                fontSize: 48,
                                                fontWeight: FontWeight.w800,
                                              ),
                                            )
                                          : Column(
                                              mainAxisAlignment:
                                                  MainAxisAlignment.center,
                                              children: [
                                                Icon(
                                                  _alarmMuted
                                                      ? Icons
                                                            .volume_off_rounded
                                                      : Icons
                                                            .campaign_rounded,
                                                  color: Colors.white,
                                                  size: 38,
                                                ),
                                                const SizedBox(height: 4),
                                                Text(
                                                  _alarmMuted
                                                      ? 'MUTED'
                                                      : 'ALARM',
                                                  style: const TextStyle(
                                                    color: Colors.white,
                                                    fontSize: 13,
                                                    fontWeight: FontWeight.w800,
                                                    letterSpacing: 1.0,
                                                  ),
                                                ),
                                              ],
                                            ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),

                // Minimal bottom actions
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          IconButton.outlined(
                            onPressed: _toggleAlarmMute,
                            style: IconButton.styleFrom(
                              minimumSize: const Size(50, 50),
                              backgroundColor: Colors.white,
                              side: const BorderSide(color: Color(0xFFE5E7EB)),
                            ),
                            icon: Icon(
                              _alarmMuted
                                  ? Icons.volume_up_rounded
                                  : Icons.volume_off_rounded,
                              color: const Color(0xFF1F2937),
                            ),
                            tooltip: _alarmMuted ? 'Unmute' : 'Mute',
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: ElevatedButton.icon(
                              onPressed: () => _dialNumber(
                                primaryContact?.name ?? '999',
                                primaryContact?.phone ?? '999',
                              ),
                              style: ElevatedButton.styleFrom(
                                minimumSize: const Size(0, 50),
                                backgroundColor: const Color(0xFFFF5A52),
                                foregroundColor: Colors.white,
                                shape: const StadiumBorder(),
                                elevation: 0,
                              ),
                              icon: const Icon(Icons.call_rounded, size: 20),
                              label: Text(
                                primaryContact != null
                                    ? 'Call ${primaryContact.name.split(' ').first}'
                                    : 'Call 999',
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      TextButton(
                        onPressed: _cancelEmergency,
                        style: TextButton.styleFrom(
                          foregroundColor: const Color(0xFF6B7280),
                        ),
                        child: Text(
                          isCounting ? 'Cancel' : 'I\'m safe · Stop',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Soft radial coral-rose glow + concentric animated dashed radar rings.
class _RadarWavesPainter extends CustomPainter {
  _RadarWavesPainter({required this.progress, required this.urgentPulse});

  final double progress;
  final bool urgentPulse;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height * 0.50);
    final maxR = math.min(size.width, size.height) * 0.62;

    final glowAlpha = urgentPulse
        ? 0.42 + 0.14 * math.sin(progress * 4 * math.pi)
        : 0.36;
    final glowPaint = Paint()
      ..shader = RadialGradient(
        colors: [
          const Color(0xFFFF7A70).withValues(alpha: glowAlpha),
          const Color(0xFFFFA59E).withValues(alpha: glowAlpha * 0.55),
          const Color(0xFFFFE5E3).withValues(alpha: 0.18),
          Colors.white.withValues(alpha: 0.0),
        ],
        stops: const [0.0, 0.42, 0.72, 1.0],
      ).createShader(Rect.fromCircle(center: center, radius: maxR));
    canvas.drawCircle(center, maxR, glowPaint);

    const ringCount = 4;
    for (var i = 0; i < ringCount; i++) {
      final t = (progress + i / ringCount) % 1.0;
      final r = 82.0 + t * (maxR * 0.88 - 82.0);
      final opacity = (1.0 - t).clamp(0.0, 0.75);
      _drawDashedCircle(
        canvas,
        center: center,
        radius: r,
        color: Colors.white.withValues(alpha: opacity),
        strokeWidth: 1.4,
      );
    }
  }

  void _drawDashedCircle(
    Canvas canvas, {
    required Offset center,
    required double radius,
    required Color color,
    required double strokeWidth,
  }) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;
    final circumference = 2 * math.pi * radius;
    const dashLen = 6.0;
    const gapLen = 6.0;
    final count = (circumference / (dashLen + gapLen)).floor().clamp(12, 120);
    final step = (2 * math.pi) / count;
    final sweep = step * 0.52;
    final rect = Rect.fromCircle(center: center, radius: radius);
    for (var i = 0; i < count; i++) {
      canvas.drawArc(rect, i * step, sweep, false, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _RadarWavesPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.urgentPulse != urgentPulse;
  }
}
