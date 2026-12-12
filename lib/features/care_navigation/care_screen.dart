import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../core/calling/call_launcher.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/design_system/digimama_widgets.dart';
import '../../core/theme/digimama_colors.dart';
import '../../core/theme/digimama_theme.dart';
import '../../core/theme/digimama_typography.dart';
import '../../shared/data/digimama_content.dart';
import '../../shared/models/maternal_models.dart';
import '../../shared/providers/app_providers.dart';
import '../../core/localization/tr.dart';

/// Faithfully migrated Doctors / Care Navigation directory with offline search,
/// filters, verified provider profiles, and honest local appointment request queueing.
class CareScreen extends ConsumerStatefulWidget {
  const CareScreen({super.key, required this.onSelectTab});

  final ValueChanged<DigiMamaNavTab> onSelectTab;

  @override
  ConsumerState<CareScreen> createState() => _CareScreenState();
}

class _CareScreenState extends ConsumerState<CareScreen> {
  String _query = '';
  String _activeFilter = 'All';
  static const _filters = ['All', 'Doctor', 'Midwife', 'Clinic', 'Hospital'];

  /// Opens the phone dialer with the provider's number (same bridge as SOS).
  /// Where calling isn't possible (e.g. web), the number is copied instead.
  Future<void> _callProvider(CareProviderProfile provider) async {
    final result = await CallLauncher.dial(provider.phone);
    if (!mounted || result == CallLaunchResult.opened) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          result == CallLaunchResult.copied
              ? tr('Could not open the dialer here. Number copied: {providerPhone}', {'providerPhone': provider.phone})
              : tr('No phone number for {providerName}', {'providerName': provider.name}),
        ),
      ),
    );
  }

  void _openProviderSheet(CareProviderProfile provider) {
    showDigiMamaSheet(
      context: context,
      builder: (ctx) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: Image.asset(
                  provider.imageAsset,
                  width: 74,
                  height: 74,
                  fit: BoxFit.cover,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: DigiMamaColors.lightMint,
                        borderRadius: BorderRadius.circular(99),
                      ),
                      child: Text(
                        tr('Verified directory entry'),
                        style: DigiMamaTypography.caption(
                          color: DigiMamaColors.primaryTeal,
                        ).copyWith(fontSize: 10.5, fontWeight: FontWeight.w600),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(provider.name, style: DigiMamaTypography.cardTitle()),
                    Text(
                      provider.specialty,
                      style: DigiMamaTypography.caption(
                        color: DigiMamaColors.primaryTeal,
                      ).copyWith(fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(provider.bio, style: DigiMamaTypography.body()),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: DigiMamaColors.canvas,
              borderRadius: BorderRadius.circular(DigiMamaRadii.innerCard),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  provider.facility,
                  style: DigiMamaTypography.bodyMedium().copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(provider.location, style: DigiMamaTypography.caption()),
                const SizedBox(height: 4),
                Text(
                  provider.consultationModes.join(' · '),
                  style: DigiMamaTypography.caption(
                    color: DigiMamaColors.primaryTeal,
                  ).copyWith(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 4),
                Text(
                  'Contact: ${provider.phone}',
                  style: DigiMamaTypography.caption(),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.of(ctx).pop();
                    _openBookingSheet(provider);
                  },
                  child: Text(tr('Book appointment')),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () => _callProvider(provider),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: DigiMamaColors.lightMint,
                    foregroundColor: DigiMamaColors.primaryTeal,
                  ),
                  icon: const Icon(Icons.call_rounded, size: 18),
                  label: Text(tr('Call')),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  static const _times = [(8, 30), (10, 0), (11, 30), (14, 0), (15, 30)];

  /// Visit reasons, with the most likely one for the mother's stage first.
  List<String> _reasonsFor(MaternalStage stage) {
    final all = [
      tr('Antenatal check'),
      tr('Postnatal check'),
      tr('Baby check-up'),
      tr('Vaccination'),
      tr('General consultation'),
    ];
    final first = switch (stage) {
      MaternalStage.pregnant => tr('Antenatal check'),
      MaternalStage.postpartum => tr('Postnatal check'),
      MaternalStage.caringForBaby => tr('Baby check-up'),
      MaternalStage.information => tr('General consultation'),
    };
    return [first, ...all.where((r) => r != first)];
  }

  void _openBookingSheet(CareProviderProfile provider) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final days = [for (var i = 1; i <= 7; i++) today.add(Duration(days: i))];
    final reasons = _reasonsFor(ref.read(userProfileProvider).stage);
    var day = days.first;
    var time = _times[1];
    var reason = reasons.first;
    var booked = false;

    showDigiMamaSheet(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          final at = DateTime(day.year, day.month, day.day, time.$1, time.$2);
          final whenLabel = DateFormat('EEE d MMM · h:mm a').format(at);

          if (booked) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 56,
                    height: 56,
                    decoration: const BoxDecoration(
                      color: DigiMamaColors.lightMint,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.event_available_rounded,
                      color: DigiMamaColors.primaryTeal,
                      size: 28,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  tr('Appointment saved'),
                  textAlign: TextAlign.center,
                  style: DigiMamaTypography.cardTitle(),
                ),
                const SizedBox(height: 6),
                Text(
                  tr('{reason} with {providerName}\n{whenLabel} · {providerFacility}', {'reason': reason, 'providerName': provider.name, 'whenLabel': whenLabel, 'providerFacility': provider.facility}),
                  textAlign: TextAlign.center,
                  style: DigiMamaTypography.bodyMedium(),
                ),
                const SizedBox(height: 8),
                Text(
                  tr('Asha will remind you the evening before and 2 hours before. Call the clinic to confirm your time.'),
                  textAlign: TextAlign.center,
                  style: DigiMamaTypography.caption(),
                ),
                const SizedBox(height: 16),
                ElevatedButton.icon(
                  onPressed: () => _callProvider(provider),
                  icon: const Icon(Icons.call_rounded, size: 18),
                  label: Text(tr('Call to confirm')),
                ),
                TextButton(
                  onPressed: () {
                    Navigator.of(ctx).pop();
                    widget.onSelectTab(DigiMamaNavTab.journey);
                  },
                  child: Text(tr('See it in Journey')),
                ),
              ],
            );
          }

          Widget chip(String label, bool active, VoidCallback onTap) {
            return ChoiceChip(
              label: Text(label),
              selected: active,
              onSelected: (_) => setModalState(onTap),
              showCheckmark: false,
              selectedColor: DigiMamaColors.primaryTeal,
              backgroundColor: DigiMamaColors.canvas,
              side: BorderSide.none,
              shape: const StadiumBorder(),
              labelStyle: DigiMamaTypography.caption(
                color: active ? Colors.white : DigiMamaColors.textHeading,
              ).copyWith(fontWeight: FontWeight.w600),
            );
          }

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(tr('BOOK APPOINTMENT'), style: DigiMamaTypography.overline()),
              const SizedBox(height: 4),
              Text(provider.name, style: DigiMamaTypography.cardTitle()),
              Text(provider.facility, style: DigiMamaTypography.caption()),
              const SizedBox(height: 16),

              Text(tr('Reason'), style: DigiMamaTypography.bodyMedium()),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final r in reasons)
                    chip(r, reason == r, () => reason = r),
                ],
              ),
              const SizedBox(height: 16),

              Text(tr('Day'), style: DigiMamaTypography.bodyMedium()),
              const SizedBox(height: 6),
              SizedBox(
                height: 64,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: days.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 8),
                  itemBuilder: (_, i) {
                    final d = days[i];
                    final active = d == day;
                    return Semantics(
                      button: true,
                      selected: active,
                      label: DateFormat('EEEE d MMMM').format(d),
                      excludeSemantics: true,
                      child: InkWell(
                        onTap: () => setModalState(() => day = d),
                        borderRadius: BorderRadius.circular(18),
                        child: Container(
                          width: 56,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: active
                                ? DigiMamaColors.primaryTeal
                                : DigiMamaColors.canvas,
                            borderRadius: BorderRadius.circular(18),
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                i == 0 ? tr('Tmrw') : DateFormat('EEE').format(d),
                                style: DigiMamaTypography.caption(
                                  color: active
                                      ? Colors.white
                                      : DigiMamaColors.textSecondary,
                                ).copyWith(fontSize: 11.5),
                              ),
                              Text(
                                '${d.day}',
                                style: DigiMamaTypography.cardTitle(
                                  color: active
                                      ? Colors.white
                                      : DigiMamaColors.textHeading,
                                ).copyWith(fontSize: 18),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 16),

              Text(tr('Time'), style: DigiMamaTypography.bodyMedium()),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final t in _times)
                    chip(
                      DateFormat(
                        'h:mm a',
                      ).format(DateTime(2000, 1, 1, t.$1, t.$2)),
                      time == t,
                      () => time = t,
                    ),
                ],
              ),
              const SizedBox(height: 20),

              ElevatedButton(
                onPressed: () async {
                  await ref
                      .read(appointmentsProvider.notifier)
                      .addAppointment(
                        title: tr('{reason} with {providerName}', {'reason': reason, 'providerName': provider.name}),
                        facility: provider.facility,
                        timingLabel: whenLabel,
                        scheduledAt: at,
                        detail:
                            tr('Booked in DigiMama. Call {providerPhone} to confirm with the clinic.', {'providerPhone': provider.phone}),
                      );
                  setModalState(() => booked = true);
                },
                child: Text(tr('Book for {whenLabel}', {'whenLabel': whenLabel})),
              ),
              const SizedBox(height: 6),
              TextButton.icon(
                onPressed: () => _callProvider(provider),
                icon: const Icon(Icons.call_rounded, size: 18),
                label: Text(tr('Or call {phone}', {'phone': provider.phone})),
              ),
            ],
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final strings = ref.watch(appStringsProvider);
    final filtered = DigiMamaContent.providers.where((p) {
      final matchesFilter = _activeFilter == 'All' || p.type == _activeFilter;
      final hay = '${p.name} ${p.specialty} ${p.facility} ${p.location}'
          .toLowerCase();
      return matchesFilter && hay.contains(_query.toLowerCase());
    }).toList();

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
                  Text(
                    strings.verifiedCare,
                    style: DigiMamaTypography.overline(),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    strings.findCareYouCanTrust,
                    style: DigiMamaTypography.pageTitle(),
                  ),
                  const SizedBox(height: 14),

                  // Search Pill
                  Container(
                    height: 50,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(DigiMamaRadii.pill),
                      boxShadow: DigiMamaShadows.softCard,
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.search_rounded,
                          size: 20,
                          color: DigiMamaColors.textSubtle,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextField(
                            onChanged: (val) => setState(() => _query = val),
                            decoration: InputDecoration(
                              hintText: strings.searchProvidersHint,
                              border: InputBorder.none,
                              enabledBorder: InputBorder.none,
                              focusedBorder: InputBorder.none,
                              filled: false,
                              contentPadding: EdgeInsets.zero,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Filter Pills
                  SizedBox(
                    height: 40,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: _filters.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 8),
                      itemBuilder: (_, idx) {
                        final f = _filters[idx];
                        final active = _activeFilter == f;
                        return ChoiceChip(
                          label: Text(f),
                          selected: active,
                          onSelected: (_) => setState(() => _activeFilter = f),
                          selectedColor: DigiMamaColors.charcoal,
                          backgroundColor: Colors.white,
                          labelStyle: DigiMamaTypography.caption(
                            color: active
                                ? Colors.white
                                : DigiMamaColors.textMuted,
                          ).copyWith(fontWeight: FontWeight.w600),
                          shape: const StadiumBorder(),
                          side: BorderSide.none,
                          showCheckmark: false,
                        );
                      },
                    ),
                  ),

                  const SizedBox(height: 14),

                  // Provider Cards
                  if (filtered.isEmpty)
                    Container(
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(
                          DigiMamaRadii.milestoneCard,
                        ),
                      ),
                      child: Column(
                        children: [
                          Text(
                            tr('No matching providers'),
                            style: DigiMamaTypography.bodyMedium().copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            tr('Try another filter or request a callback from Mama Support.'),
                            textAlign: TextAlign.center,
                            style: DigiMamaTypography.caption(),
                          ),
                        ],
                      ),
                    )
                  else
                    ...filtered.map(
                      (provider) => Container(
                        margin: const EdgeInsets.only(bottom: 14),
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(
                            DigiMamaRadii.bentoCard,
                          ),
                          boxShadow: DigiMamaShadows.softCard,
                        ),
                        child: Column(
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                InkWell(
                                  onTap: () => _openProviderSheet(provider),
                                  borderRadius: BorderRadius.circular(20),
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(20),
                                    child: Image.asset(
                                      provider.imageAsset,
                                      width: 82,
                                      height: 94,
                                      fit: BoxFit.cover,
                                      semanticLabel: provider.name,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: InkWell(
                                    onTap: () => _openProviderSheet(provider),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 10,
                                            vertical: 3,
                                          ),
                                          decoration: BoxDecoration(
                                            color: DigiMamaColors.lightMint,
                                            borderRadius: BorderRadius.circular(
                                              99,
                                            ),
                                          ),
                                          child: Text(
                                            tr('Verified offline directory'),
                                            style:
                                                DigiMamaTypography.caption(
                                                  color: DigiMamaColors
                                                      .primaryTeal,
                                                ).copyWith(
                                                  fontSize: 10.5,
                                                  fontWeight: FontWeight.w600,
                                                ),
                                          ),
                                        ),
                                        const SizedBox(height: 5),
                                        Text(
                                          provider.name,
                                          style: DigiMamaTypography.subtitle()
                                              .copyWith(
                                                fontWeight: FontWeight.w600,
                                              ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        Text(
                                          provider.specialty,
                                          style:
                                              DigiMamaTypography.caption(
                                                color:
                                                    DigiMamaColors.primaryTeal,
                                              ).copyWith(
                                                fontWeight: FontWeight.w500,
                                              ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        const SizedBox(height: 4),
                                        Row(
                                          children: [
                                            const Icon(
                                              Icons.location_on_outlined,
                                              size: 14,
                                              color: DigiMamaColors.textSubtle,
                                            ),
                                            const SizedBox(width: 4),
                                            Expanded(
                                              child: Text(
                                                provider.facility,
                                                style:
                                                    DigiMamaTypography.caption(
                                                      color: DigiMamaColors
                                                          .textSubtle,
                                                    ).copyWith(fontSize: 11.5),
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            const Divider(
                              height: 1,
                              color: DigiMamaColors.canvas,
                            ),
                            const SizedBox(height: 10),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Flexible(
                                  child: Text(
                                    provider.experience,
                                    style: DigiMamaTypography.caption(),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Flexible(
                                  child: Text(
                                    provider.availableLabel,
                                    style: DigiMamaTypography.caption(
                                      color: DigiMamaColors.textPrimary,
                                    ).copyWith(fontWeight: FontWeight.w600),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                Expanded(
                                  flex: 3,
                                  child: ElevatedButton.icon(
                                    onPressed: () =>
                                        _openBookingSheet(provider),
                                    icon: const Icon(
                                      Icons.calendar_month_rounded,
                                      size: 18,
                                    ),
                                    label: Text(tr('Book')),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  flex: 2,
                                  child: ElevatedButton.icon(
                                    onPressed: () => _callProvider(provider),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: DigiMamaColors.lightMint,
                                      foregroundColor:
                                          DigiMamaColors.primaryTeal,
                                    ),
                                    icon: const Icon(
                                      Icons.call_rounded,
                                      size: 18,
                                    ),
                                    label: Text(tr('Call')),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),

                  const SizedBox(height: 8),
                  DigiMamaUrgentBanner(
                    title: strings.urgentTitle,
                    body: strings.urgentBody,
                  ),
                ],
              ),
            ),
            DigiMamaFloatingBottomNav(
              activeTab: DigiMamaNavTab.care,
              onSelect: widget.onSelectTab,
              labels: navLabels,
            ),
          ],
        ),
      ),
    );
  }
}
