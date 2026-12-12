import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/design_system/digimama_widgets.dart';
import '../../core/localization/app_localizations.dart';
import '../../core/notifications/antenatal_reminder_planner.dart';
import '../../core/notifications/local_reminder_service.dart';
import '../../core/theme/digimama_colors.dart';
import '../../core/theme/digimama_theme.dart';
import '../../core/theme/digimama_typography.dart';
import '../../shared/providers/app_providers.dart';
import '../../core/localization/tr.dart';

/// Faithfully migrated Profile & Mama Support screen with Language switching,
/// Offline Voice Pack management, Honest Sync status, Privacy Export/Delete,
/// and Private Practical Support Request form.
class ProfileSupportScreen extends ConsumerStatefulWidget {
  const ProfileSupportScreen({
    super.key,
    required this.onSelectTab,
    required this.onOpenVoicePacks,
    required this.onOpenNotebook,
  });

  final ValueChanged<DigiMamaNavTab> onSelectTab;
  final VoidCallback onOpenVoicePacks;
  final VoidCallback onOpenNotebook;

  @override
  ConsumerState<ProfileSupportScreen> createState() =>
      _ProfileSupportScreenState();
}

class _ProfileSupportScreenState extends ConsumerState<ProfileSupportScreen> {
  String _selectedNeed = tr('Transport support');
  late final TextEditingController _phoneController;
  bool _submitted = false;
  String? _error;
  String? _syncStatusMessage;

  @override
  void initState() {
    super.initState();
    final phone = ref.read(userProfileProvider).phone;
    _phoneController = TextEditingController(
      text: phone.isEmpty ? '+256 700 123 456' : phone,
    );
  }

  @override
  void dispose() {
    _phoneController.dispose();
    super.dispose();
  }

  Future<void> _submitSupport() async {
    final cleaned = _phoneController.text.trim();
    if (cleaned.length < 7) {
      setState(() {
        _error =
            tr('Please enter a valid phone number so a care navigator can reach you.');
      });
      return;
    }
    setState(() => _error = null);
    await ref
        .read(syncServiceProvider)
        .enqueueMutation(
          entityType: 'support_request',
          entityId: 'req-${DateTime.now().millisecondsSinceEpoch}',
          action: 'create',
          payload: {'need': _selectedNeed, 'phone_saved_locally': true},
        );
    await ref.read(secureVaultProvider).writeSecret('support_phone', cleaned);
    if (mounted) setState(() => _submitted = true);
  }

  Future<void> _checkSync() async {
    final res = await ref.read(syncServiceProvider).attemptSync();
    if (mounted) setState(() => _syncStatusMessage = res.message);
  }

  Future<void> _showExportSheet() async {
    final jsonText = await ref.read(databaseProvider).exportAllLocalDataJson();
    if (!mounted) return;
    showDigiMamaSheet(
      context: context,
      builder: (ctx) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(tr('PRIVACY & DATA EXPORT'), style: DigiMamaTypography.overline()),
          const SizedBox(height: 4),
          Text(
            tr('Your local health records'),
            style: DigiMamaTypography.cardTitle(),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: DigiMamaColors.canvas,
              borderRadius: BorderRadius.circular(14),
            ),
            child: SelectableText(
              jsonText,
              style: const TextStyle(fontFamily: 'monospace', fontSize: 11),
            ),
          ),
          const SizedBox(height: 14),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(tr('Close')),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(userProfileProvider);
    final language = ref.watch(appLanguageProvider);
    final strings = ref.watch(appStringsProvider);
    final metrics = ref.watch(pregnancyMetricsProvider);
    final memories = ref.watch(ashaMemoriesProvider);

    final navLabels = {
      DigiMamaNavTab.home: strings.navHome,
      DigiMamaNavTab.learn: strings.navLearn,
      DigiMamaNavTab.care: strings.navCare,
      DigiMamaNavTab.journey: strings.navJourney,
      DigiMamaNavTab.profile: strings.navProfile,
    };

    return Scaffold(
      backgroundColor: DigiMamaColors.canvas,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                children: [
                  // Mint Gradient Profile Summary Card
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      gradient: DigiMamaColors.profileCardGradient,
                      borderRadius: BorderRadius.circular(
                        DigiMamaRadii.insightCard,
                      ),
                      boxShadow: DigiMamaShadows.softCard,
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 58,
                          height: 58,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.85),
                              width: 2,
                            ),
                          ),
                          child: ClipOval(
                            child: Image.asset(
                              'assets/images/avatar-sarah.jpg',
                              fit: BoxFit.cover,
                              semanticLabel: profile.preferredName,
                            ),
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                profile.preferredName,
                                style: DigiMamaTypography.cardTitle(
                                  color: Colors.white,
                                ),
                              ),
                              Text(
                                '${strings.weekLabel(metrics.completedWeeks)} · ${profile.location}',
                                style: DigiMamaTypography.caption(
                                  color: Colors.white.withValues(alpha: 0.92),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 16),

                  // Asha's Notebook Card (Editable Memory Transparency)
                  InkWell(
                    onTap: widget.onOpenNotebook,
                    borderRadius: BorderRadius.circular(
                      DigiMamaRadii.bentoCard,
                    ),
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(
                          DigiMamaRadii.bentoCard,
                        ),
                        boxShadow: DigiMamaShadows.softCard,
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 44,
                            height: 44,
                            decoration: const BoxDecoration(
                              color: DigiMamaColors.lightMint,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.book_outlined,
                              color: DigiMamaColors.primaryTeal,
                              size: 22,
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  tr('Asha\'s Notebook'),
                                  style: DigiMamaTypography.bodyMedium()
                                      .copyWith(fontWeight: FontWeight.w600),
                                ),
                                Text(
                                  tr('{memoriesLength} saved notes · Tap to edit', {'memoriesLength': memories.length}),
                                  style: DigiMamaTypography.caption(
                                    color: DigiMamaColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const Icon(
                            Icons.chevron_right_rounded,
                            color: DigiMamaColors.textSecondary,
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 14),

                  // Language & Voice Pack Controls
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(
                        DigiMamaRadii.bentoCard,
                      ),
                      boxShadow: DigiMamaShadows.softCard,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          strings.languageSection,
                          style: DigiMamaTypography.overline(),
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: AppLanguage.values.map((lang) {
                            final selected = lang == language;
                            return ChoiceChip(
                              label: Text(lang.nativeName),
                              selected: selected,
                              onSelected: (_) => ref
                                  .read(userProfileProvider.notifier)
                                  .setLanguage(lang),
                              selectedColor: DigiMamaColors.charcoal,
                              backgroundColor: DigiMamaColors.canvas,
                              labelStyle: DigiMamaTypography.caption(
                                color: selected
                                    ? Colors.white
                                    : DigiMamaColors.textPrimary,
                              ).copyWith(fontWeight: FontWeight.w600),
                              shape: const StadiumBorder(),
                              side: BorderSide.none,
                              showCheckmark: false,
                            );
                          }).toList(),
                        ),
                        const SizedBox(height: 12),
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton.icon(
                            onPressed: widget.onOpenVoicePacks,
                            icon: const Icon(Icons.record_voice_over_outlined),
                            label: Text(strings.voicePacksBtn),
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size(48, 48),
                              shape: const StadiumBorder(),
                              foregroundColor: DigiMamaColors.primaryTeal,
                              side: const BorderSide(
                                color: DigiMamaColors.primaryTeal,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 18),

                  // Mama Support Section (concise)
                  Text(
                    strings.mamaSupportTitle,
                    style: DigiMamaTypography.sectionTitle(),
                  ),
                  const SizedBox(height: 12),

                  // Quick Pastel Support Cards
                  Row(
                    children: [
                      Expanded(
                        child: _PastelSupportCard(
                          color: DigiMamaColors.coralCard,
                          icon: Icons.phone_outlined,
                          title: strings.chwCardTitle,
                          onTap: () => setState(() {
                            _selectedNeed = strings.chwCardTitle;
                            _submitted = false;
                          }),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _PastelSupportCard(
                          color: DigiMamaColors.butterCard,
                          icon: Icons.location_on_outlined,
                          title: strings.transportCardTitle,
                          onTap: () => setState(() {
                            _selectedNeed = strings.transportCardTitle;
                            _submitted = false;
                          }),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 14),

                  // Private Support Request Form Card
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(
                        DigiMamaRadii.bentoCard,
                      ),
                      boxShadow: DigiMamaShadows.softCard,
                    ),
                    child: !_submitted
                        ? Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Expanded(
                                    child: Text(
                                      strings.requestPrivateHelp,
                                      style: DigiMamaTypography.subtitle()
                                          .copyWith(
                                            fontWeight: FontWeight.w600,
                                          ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  const Icon(
                                    Icons.verified_user_outlined,
                                    size: 18,
                                    color: DigiMamaColors.primaryTeal,
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              TextField(
                                controller: _phoneController,
                                keyboardType: TextInputType.phone,
                                decoration: const InputDecoration(
                                  hintText: '+256 700 123 456',
                                  prefixIcon: Icon(Icons.phone_outlined),
                                ),
                              ),
                              if (_error != null) ...[
                                const SizedBox(height: 6),
                                Text(
                                  _error!,
                                  style: DigiMamaTypography.caption(
                                    color: DigiMamaColors.warningText,
                                  ),
                                ),
                              ],
                              const SizedBox(height: 12),
                              ElevatedButton(
                                onPressed: _submitSupport,
                                child: Text(strings.saveRequestBtn),
                              ),
                            ],
                          )
                        : Column(
                            children: [
                              Container(
                                width: 46,
                                height: 46,
                                decoration: const BoxDecoration(
                                  color: DigiMamaColors.lightMint,
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.check_rounded,
                                  color: DigiMamaColors.primaryTeal,
                                ),
                              ),
                              const SizedBox(height: 10),
                              Text(
                                tr('Saved privately for follow-up'),
                                style: DigiMamaTypography.subtitle().copyWith(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                tr('Your request for {selectedNeed} is stored safely offline and queued to send when a DigiMama Care Server is connected.', {'selectedNeed': _selectedNeed}),
                                textAlign: TextAlign.center,
                                style: DigiMamaTypography.caption(),
                              ),
                              TextButton(
                                onPressed: () =>
                                    setState(() => _submitted = false),
                                child: Text(tr('Submit another request')),
                              ),
                            ],
                          ),
                  ),

                  const SizedBox(height: 14),

                  // Antenatal reminders
                  const _RemindersCard(),

                  const SizedBox(height: 18),

                  // Offline Sync & Privacy Controls
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(
                        DigiMamaRadii.bentoCard,
                      ),
                      boxShadow: DigiMamaShadows.softCard,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              tr('HYBRID SYNC & PRIVACY'),
                              style: DigiMamaTypography.overline(),
                            ),
                            _HybridStatusChip(
                              isOnline:
                                  ref.watch(isOnlineProvider).valueOrNull ??
                                  false,
                              cloudReady:
                                  ref
                                      .watch(syncServiceProvider)
                                      .isCloudConfigured ||
                                  ref
                                      .watch(onlineAshaClientProvider)
                                      .isConfigured,
                            ),
                          ],
                        ),
                        if (_syncStatusMessage != null) ...[
                          const SizedBox(height: 8),
                          Text(
                            _syncStatusMessage!,
                            style: DigiMamaTypography.caption(
                              color: DigiMamaColors.deepTeal,
                            ),
                          ),
                        ],
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton(
                                onPressed: _checkSync,
                                style: OutlinedButton.styleFrom(
                                  minimumSize: const Size(48, 46),
                                  shape: const StadiumBorder(),
                                ),
                                child: Text(tr('Check Sync')),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: OutlinedButton(
                                onPressed: _showExportSheet,
                                style: OutlinedButton.styleFrom(
                                  minimumSize: const Size(48, 46),
                                  shape: const StadiumBorder(),
                                ),
                                child: Text(tr('Export Data')),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        TextButton(
                          onPressed: () async {
                            await ref
                                .read(userProfileProvider.notifier)
                                .resetAllData();
                            if (!context.mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(tr('Local health records cleared.')),
                              ),
                            );
                          },
                          style: TextButton.styleFrom(
                            foregroundColor: DigiMamaColors.urgentTitle,
                          ),
                          child: Text(tr('Delete Local Records')),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 14),

                  DigiMamaUrgentBanner(
                    title: strings.urgentTitle,
                    body: strings.urgentBody,
                  ),
                ],
              ),
            ),
            DigiMamaFloatingBottomNav(
              activeTab: DigiMamaNavTab.profile,
              onSelect: widget.onSelectTab,
              labels: navLabels,
            ),
          ],
        ),
      ),
    );
  }
}

class _PastelSupportCard extends StatelessWidget {
  const _PastelSupportCard({
    required this.color,
    required this.icon,
    required this.title,
    required this.onTap,
  });

  final Color color;
  final IconData icon;
  final String title;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: title,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(DigiMamaRadii.milestoneCard),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(DigiMamaRadii.milestoneCard),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.65),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, size: 18, color: DigiMamaColors.charcoal),
              ),
              const SizedBox(height: 10),
              Text(
                title,
                style: DigiMamaTypography.body(
                  color: DigiMamaColors.textPrimary,
                ).copyWith(fontWeight: FontWeight.w600, height: 1.25),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Toggle for antenatal reminders and a preview button.
class _RemindersCard extends ConsumerWidget {
  const _RemindersCard();

  Future<void> _setEnabled(WidgetRef ref, bool enabled) async {
    if (enabled) {
      await ref.read(reminderServiceProvider).requestPermission();
    }
    final notifier = ref.read(userProfileProvider.notifier);
    final profile = ref.read(userProfileProvider);
    await notifier.updateProfile(
      profile.copyWith(voiceRemindersEnabled: enabled),
    );
  }

  void _preview(WidgetRef ref) {
    final upcoming = ref.read(antenatalRemindersProvider);
    final now = DateTime.now();
    final sample = upcoming
        .where((p) => p.scheduledAt.isAfter(now))
        .firstOrNull;
    ref.read(manualReminderProvider.notifier).state = ScheduledReminderPlan(
      id: AntenatalReminderPlanner.stableId('preview-${now.toIso8601String()}'),
      title: sample?.title ?? tr('Iron & folic acid'),
      body:
          sample?.body ??
          tr('Time for today\'s iron-folic acid tablet. Take it with water or juice, not tea.'),
      scheduledAt: now,
      channelId: sample?.channelId ?? 'digimama_daily',
      category: sample?.category ?? ReminderCategory.medication,
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final enabled = ref.watch(remindersEnabledProvider);
    final upcoming = ref.watch(antenatalRemindersProvider);
    final now = DateTime.now();
    final next = upcoming.where((p) => p.scheduledAt.isAfter(now)).firstOrNull;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(DigiMamaRadii.bentoCard),
        boxShadow: DigiMamaShadows.softCard,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(tr('REMINDERS'), style: DigiMamaTypography.overline()),
                    const SizedBox(height: 4),
                    Text(
                      tr('Antenatal reminders'),
                      style: DigiMamaTypography.bodyMedium(
                        color: DigiMamaColors.textHeading,
                      ).copyWith(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      tr('Iron tablets, water, baby movements, visits and tips for your pregnancy week.'),
                      style: DigiMamaTypography.caption(),
                    ),
                  ],
                ),
              ),
              Switch(
                value: enabled,
                onChanged: (v) => _setEnabled(ref, v),
                activeColor: Colors.white,
                activeTrackColor: DigiMamaColors.primaryTeal,
              ),
            ],
          ),
          if (enabled) ...[
            const SizedBox(height: 10),
            if (next != null)
              Text(
                'Next: ${next.title} · '
                '${MaterialLocalizations.of(context).formatTimeOfDay(TimeOfDay.fromDateTime(next.scheduledAt))}',
                style: DigiMamaTypography.caption(
                  color: DigiMamaColors.textBody,
                ).copyWith(fontWeight: FontWeight.w600),
              ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () => _preview(ref),
                icon: const Icon(Icons.notifications_active_outlined),
                label: Text(tr('Preview a reminder')),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(48, 48),
                  shape: const StadiumBorder(),
                  foregroundColor: DigiMamaColors.primaryTeal,
                  side: const BorderSide(color: DigiMamaColors.primaryTeal),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _HybridStatusChip extends StatelessWidget {
  const _HybridStatusChip({required this.isOnline, required this.cloudReady});

  final bool isOnline;
  final bool cloudReady;

  @override
  Widget build(BuildContext context) {
    final label = !isOnline
        ? 'Offline'
        : cloudReady
        ? 'Online · Hybrid'
        : 'Online · Local';
    final dotColor = isOnline
        ? DigiMamaColors.onlineGreen
        : DigiMamaColors.textSecondary;
    final bgColor = isOnline ? DigiMamaColors.lightMint : DigiMamaColors.canvas;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(99),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(color: dotColor, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: DigiMamaTypography.caption(
              color: DigiMamaColors.textHeading,
            ).copyWith(fontWeight: FontWeight.w600, fontSize: 11),
          ),
        ],
      ),
    );
  }
}
