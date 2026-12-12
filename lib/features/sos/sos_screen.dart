import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/calling/call_launcher.dart';
import '../../core/theme/digimama_colors.dart';
import '../../core/theme/digimama_theme.dart';
import '../../core/theme/digimama_typography.dart';
import '../../shared/models/maternal_models.dart';
import '../../shared/providers/app_providers.dart';
import '../../core/localization/tr.dart';

/// Light, on-theme SOS emergency screen with glowing emergency trigger,
/// loved-one emergency contact inputs, and one-tap calling.
class SosScreen extends ConsumerStatefulWidget {
  const SosScreen({super.key, required this.onBack});

  final VoidCallback onBack;

  @override
  ConsumerState<SosScreen> createState() => _SosScreenState();
}

class _SosScreenState extends ConsumerState<SosScreen>
    with SingleTickerProviderStateMixin {

  static List<String> get _relationships => <String>[
    tr('Partner'),
    tr('Mother'),
    tr('Sister'),
    tr('Midwife'),
    tr('Friend'),
  ];

  late final AnimationController _pulseCtrl;
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  String _selectedRelationship = tr('Partner');
  String? _editingContactId;
  bool _showContactForm = false;
  String? _formError;

  @override
  void initState() {
    super.initState();
    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _pulseCtrl.dispose();
    _nameController.dispose();
    _phoneController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _callContact(EmergencyContact contact) async {
    final outcome = await CallLauncher.dial(contact.phone);
    if (outcome == CallLaunchResult.invalid) return;
    final launched = outcome == CallLaunchResult.opened;

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: const Color(0xFF1F2429),
        content: Text(
          launched
              ? tr('Opening dialer for {contactName} ({contactPhone})', {'contactName': contact.name, 'contactPhone': contact.phone})
              : tr('Ready to call {contactName}: {contactPhone} (copied)', {'contactName': contact.name, 'contactPhone': contact.phone}),
          style: const TextStyle(color: Colors.white),
        ),
      ),
    );
  }

  Future<void> _saveEmergencyContact() async {
    final name = _nameController.text.trim();
    final phone = _phoneController.text.trim();
    final digits = CallLauncher.sanitize(phone).replaceAll('+', '');

    if (name.isEmpty) {
      setState(() => _formError = tr('Please enter your loved one\'s name.'));
      return;
    }
    if (digits.length < 7) {
      setState(() => _formError = tr('Please enter a valid phone number.'));
      return;
    }

    await ref
        .read(emergencyContactsProvider.notifier)
        .saveContact(
          existingId: _editingContactId,
          name: name,
          relationship: _selectedRelationship,
          phone: phone,
        );

    if (!mounted) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _formError = null;
      _editingContactId = null;
      _showContactForm = false;
      _nameController.clear();
      _phoneController.clear();
      _selectedRelationship = tr('Partner');
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: Color(0xFF1F2429),
        content: Text(
          tr('Emergency contact saved. Tap it anytime to call.'),
          style: TextStyle(color: Colors.white),
        ),
      ),
    );
  }

  void _startEditing(EmergencyContact contact) {
    setState(() {
      _editingContactId = contact.id;
      _nameController.text = contact.name;
      _phoneController.text = contact.phone;
      _selectedRelationship = _relationships.contains(contact.relationship)
          ? contact.relationship
          : tr('Partner');
      _formError = null;
      _showContactForm = true;
    });
  }

  void _handleEmergencyTap(List<EmergencyContact> contacts) {
    if (contacts.isNotEmpty) {
      _callContact(contacts.first);
      return;
    }
    setState(() {
      _showContactForm = true;
      _formError = tr('Save a loved one\'s number below for one-tap SOS calling.');
    });
    if (_scrollController.hasClients) {
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOut,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final contacts = ref.watch(emergencyContactsProvider);
    final reduceMotion = MediaQuery.of(context).disableAnimations;
    final showForm = _showContactForm || contacts.isEmpty;

    return Scaffold(
      backgroundColor: DigiMamaColors.canvas,
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              DigiMamaColors.insightsGradientTop,
              DigiMamaColors.insightsGradientMid,
              DigiMamaColors.canvas,
            ],
            stops: [0.0, 0.35, 0.7],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              // Top Navigation Bar
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Semantics(
                      button: true,
                      label: tr('Back'),
                      child: InkWell(
                        onTap: widget.onBack,
                        customBorder: const CircleBorder(),
                        child: Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            color: DigiMamaColors.surfaceWhite,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: DigiMamaColors.borderSubtle,
                            ),
                          ),
                          child: const Icon(
                            Icons.chevron_left_rounded,
                            color: DigiMamaColors.textHeading,
                            size: 26,
                          ),
                        ),
                      ),
                    ),
                    if (contacts.isNotEmpty)
                      TextButton.icon(
                        onPressed: () {
                          setState(() {
                            _showContactForm = !_showContactForm;
                            _editingContactId = null;
                            _formError = null;
                            if (_showContactForm) {
                              _nameController.clear();
                              _phoneController.clear();
                            }
                          });
                        },
                        style: TextButton.styleFrom(
                          foregroundColor: DigiMamaColors.primaryTeal,
                        ),
                        icon: Icon(
                          _showContactForm
                              ? Icons.close_rounded
                              : Icons.person_add_alt_1_rounded,
                          size: 18,
                        ),
                        label: Text(
                          _showContactForm ? tr('Cancel') : tr('Add Contact'),
                          style: DigiMamaTypography.caption(
                            color: DigiMamaColors.primaryTeal,
                          ).copyWith(fontWeight: FontWeight.w600),
                        ),
                      ),
                  ],
                ),
              ),

              Expanded(
                child: SingleChildScrollView(
                  controller: _scrollController,
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Hero SOS Heading
                      Text(
                        tr('SOS'),
                        textAlign: TextAlign.center,
                        style:
                            DigiMamaTypography.heroTitle(
                              color: DigiMamaColors.urgentTitle,
                            ).copyWith(
                              fontSize: 54,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1.5,
                              height: 1.0,
                            ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        tr('EXPERT HELP. ANYTIME.'),
                        textAlign: TextAlign.center,
                        style:
                            DigiMamaTypography.overline(
                              color: DigiMamaColors.textSecondary,
                            ).copyWith(
                              fontSize: 12.5,
                              letterSpacing: 3.2,
                              fontWeight: FontWeight.w500,
                            ),
                      ),

                      const SizedBox(height: 18),

                      // Concentric Glowing Red Emergency Button
                      Center(
                        child: AnimatedBuilder(
                          animation: _pulseCtrl,
                          builder: (context, child) {
                            final pulse = reduceMotion ? 0.5 : _pulseCtrl.value;
                            final outerScale = 1.0 + (pulse * 0.045);
                            return Transform.scale(
                              scale: outerScale,
                              child: child,
                            );
                          },
                          child: Semantics(
                            button: true,
                            label: contacts.isNotEmpty
                                ? tr('Tap for emergency call to {firstName}', {'firstName': contacts.first.name})
                                : tr('Tap for emergency'),
                            child: GestureDetector(
                              onTap: () => _handleEmergencyTap(contacts),
                              child: Container(
                                width: 248,
                                height: 248,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  gradient: RadialGradient(
                                    colors: [
                                      const Color(
                                        0xFFDC2626,
                                      ).withValues(alpha: 0.34),
                                      const Color(
                                        0xFF991B1B,
                                      ).withValues(alpha: 0.14),
                                      Colors.transparent,
                                    ],
                                    stops: const [0.45, 0.78, 1.0],
                                  ),
                                ),
                                alignment: Alignment.center,
                                child: Container(
                                  width: 204,
                                  height: 204,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: const Color(
                                        0xFFEF4444,
                                      ).withValues(alpha: 0.25),
                                      width: 1.5,
                                    ),
                                  ),
                                  alignment: Alignment.center,
                                  child: Container(
                                    width: 156,
                                    height: 156,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      gradient: const RadialGradient(
                                        colors: [
                                          Color(0xFFEF2323),
                                          Color(0xFFCC1414),
                                        ],
                                      ),
                                      boxShadow: [
                                        BoxShadow(
                                          color: const Color(
                                            0xFFEF4444,
                                          ).withValues(alpha: 0.52),
                                          blurRadius: 34,
                                          spreadRadius: 4,
                                        ),
                                      ],
                                    ),
                                    alignment: Alignment.center,
                                    padding: const EdgeInsets.all(14),
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(
                                          tr('TAP FOR'),
                                          style:
                                              DigiMamaTypography.overline(
                                                color: Colors.white.withValues(
                                                  alpha: 0.9,
                                                ),
                                              ).copyWith(
                                                fontSize: 11,
                                                letterSpacing: 1.4,
                                                fontWeight: FontWeight.w600,
                                              ),
                                        ),
                                        const SizedBox(height: 3),
                                        Text(
                                          tr('EMERGENCY'),
                                          textAlign: TextAlign.center,
                                          style:
                                              DigiMamaTypography.cardTitle(
                                                color: Colors.white,
                                              ).copyWith(
                                                fontSize: 18,
                                                fontWeight: FontWeight.w800,
                                                letterSpacing: 0.6,
                                              ),
                                        ),
                                        if (contacts.isNotEmpty) ...[
                                          const SizedBox(height: 6),
                                          Text(
                                            contacts.first.name,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style:
                                                DigiMamaTypography.caption(
                                                  color: Colors.white
                                                      .withValues(alpha: 0.92),
                                                ).copyWith(
                                                  fontSize: 11,
                                                  fontWeight: FontWeight.w600,
                                                ),
                                          ),
                                        ],
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),

                      const SizedBox(height: 14),

                      // Saved Loved-One Contacts (Tap to Call)
                      if (contacts.isNotEmpty) ...[
                        Text(
                          tr('SAVED EMERGENCY CONTACTS · TAP TO CALL'),
                          style: DigiMamaTypography.overline(
                            color: DigiMamaColors.textSecondary,
                          ).copyWith(letterSpacing: 1.2),
                        ),
                        const SizedBox(height: 10),
                        ...contacts.map(
                          (contact) => Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: Semantics(
                              button: true,
                              label: tr('Call {name} at {phone}', {'name': contact.name, 'phone': contact.phone}),
                              child: InkWell(
                                onTap: () => _callContact(contact),
                                borderRadius: BorderRadius.circular(
                                  DigiMamaRadii.milestoneCard,
                                ),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 12,
                                  ),
                                  decoration: BoxDecoration(
                                    color: DigiMamaColors.surfaceWhite,
                                    borderRadius: BorderRadius.circular(
                                      DigiMamaRadii.milestoneCard,
                                    ),
                                    border: Border.all(
                                      color: DigiMamaColors.urgentBorder,
                                    ),
                                    boxShadow: const [
                                      BoxShadow(
                                        color: Color(0x0F000000),
                                        blurRadius: 12,
                                        offset: Offset(0, 4),
                                      ),
                                    ],
                                  ),
                                  child: Row(
                                    children: [
                                      Container(
                                        width: 44,
                                        height: 44,
                                        decoration: const BoxDecoration(
                                          color: Color(0xFFDC2626),
                                          shape: BoxShape.circle,
                                        ),
                                        child: const Icon(
                                          Icons.call_rounded,
                                          color: Colors.white,
                                          size: 21,
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Row(
                                              children: [
                                                Flexible(
                                                  child: Text(
                                                    contact.name,
                                                    style:
                                                        DigiMamaTypography.bodyMedium(
                                                          color: DigiMamaColors
                                                              .textHeading,
                                                        ).copyWith(
                                                          fontWeight:
                                                              FontWeight.w700,
                                                        ),
                                                    maxLines: 1,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                  ),
                                                ),
                                                const SizedBox(width: 8),
                                                Container(
                                                  padding:
                                                      const EdgeInsets.symmetric(
                                                        horizontal: 8,
                                                        vertical: 2,
                                                      ),
                                                  decoration: BoxDecoration(
                                                    color: DigiMamaColors
                                                        .lightMint,
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                          99,
                                                        ),
                                                  ),
                                                  child: Text(
                                                    contact.relationship,
                                                    style:
                                                        DigiMamaTypography.caption(
                                                          color: DigiMamaColors
                                                              .primaryTeal,
                                                        ).copyWith(
                                                          fontSize: 10.5,
                                                        ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                            const SizedBox(height: 2),
                                            Text(
                                              contact.phone,
                                              style:
                                                  DigiMamaTypography.caption(
                                                    color: DigiMamaColors
                                                        .urgentTitle,
                                                  ).copyWith(
                                                    fontSize: 13,
                                                    fontWeight: FontWeight.w600,
                                                  ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      IconButton(
                                        onPressed: () => _startEditing(contact),
                                        icon: const Icon(
                                          Icons.edit_outlined,
                                          color: DigiMamaColors.textSubtle,
                                          size: 19,
                                        ),
                                        tooltip: tr('Edit contact'),
                                      ),
                                      IconButton(
                                        onPressed: () => ref
                                            .read(
                                              emergencyContactsProvider
                                                  .notifier,
                                            )
                                            .deleteContact(contact.id),
                                        icon: const Icon(
                                          Icons.delete_outline_rounded,
                                          color: DigiMamaColors.textSubtle,
                                          size: 19,
                                        ),
                                        tooltip: tr('Remove contact'),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],

                      // Inputs to Save Loved One's Emergency Contact
                      if (showForm) ...[
                        const SizedBox(height: 6),
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: DigiMamaColors.surfaceWhite,
                            borderRadius: BorderRadius.circular(
                              DigiMamaRadii.bentoCard,
                            ),
                            border: Border.all(
                              color: DigiMamaColors.borderSubtle,
                            ),
                            boxShadow: const [
                              BoxShadow(
                                color: Color(0x0F000000),
                                blurRadius: 16,
                                offset: Offset(0, 6),
                              ),
                            ],
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text(
                                _editingContactId == null
                                    ? tr('SAVE LOVED ONE CONTACT')
                                    : tr('EDIT EMERGENCY CONTACT'),
                                style: DigiMamaTypography.overline(
                                  color: DigiMamaColors.urgentTitle,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                tr('Add a close loved one so you can tap and call them right away.'),
                                style: DigiMamaTypography.caption(
                                  color: DigiMamaColors.textSecondary,
                                ),
                              ),
                              const SizedBox(height: 12),
                              TextField(
                                controller: _nameController,
                                textCapitalization: TextCapitalization.words,
                                style: const TextStyle(
                                  color: DigiMamaColors.textPrimary,
                                ),
                                decoration: InputDecoration(
                                  hintText: tr('Loved one\'s name (e.g. Grace)'),
                                  hintStyle: TextStyle(
                                    color: DigiMamaColors.textPlaceholder,
                                  ),
                                  fillColor: DigiMamaColors.surfaceSoft,
                                  prefixIcon: const Icon(
                                    Icons.person_outline_rounded,
                                    color: DigiMamaColors.textSubtle,
                                  ),
                                  enabledBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(
                                      DigiMamaRadii.input,
                                    ),
                                    borderSide: BorderSide(
                                      color: DigiMamaColors.inputBorder,
                                    ),
                                  ),
                                  focusedBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(
                                      DigiMamaRadii.input,
                                    ),
                                    borderSide: const BorderSide(
                                      color: DigiMamaColors.primaryTeal,
                                      width: 1.8,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 10),
                              Wrap(
                                spacing: 8,
                                runSpacing: 6,
                                children: _relationships.map((rel) {
                                  final selected = _selectedRelationship == rel;
                                  return ChoiceChip(
                                    label: Text(rel),
                                    selected: selected,
                                    onSelected: (_) => setState(
                                      () => _selectedRelationship = rel,
                                    ),
                                    selectedColor: DigiMamaColors.primaryTeal,
                                    backgroundColor: DigiMamaColors.lightMint,
                                    labelStyle: DigiMamaTypography.caption(
                                      color: selected
                                          ? Colors.white
                                          : DigiMamaColors.textBody,
                                    ).copyWith(fontWeight: FontWeight.w600),
                                    shape: const StadiumBorder(),
                                    side: BorderSide.none,
                                    showCheckmark: false,
                                  );
                                }).toList(),
                              ),
                              const SizedBox(height: 10),
                              TextField(
                                controller: _phoneController,
                                keyboardType: TextInputType.phone,
                                style: const TextStyle(
                                  color: DigiMamaColors.textPrimary,
                                ),
                                decoration: InputDecoration(
                                  hintText:
                                      tr('Phone number (e.g. +256 700 123 456)'),
                                  hintStyle: TextStyle(
                                    color: DigiMamaColors.textPlaceholder,
                                  ),
                                  fillColor: DigiMamaColors.surfaceSoft,
                                  prefixIcon: const Icon(
                                    Icons.phone_outlined,
                                    color: DigiMamaColors.textSubtle,
                                  ),
                                  enabledBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(
                                      DigiMamaRadii.input,
                                    ),
                                    borderSide: BorderSide(
                                      color: DigiMamaColors.inputBorder,
                                    ),
                                  ),
                                  focusedBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(
                                      DigiMamaRadii.input,
                                    ),
                                    borderSide: const BorderSide(
                                      color: DigiMamaColors.primaryTeal,
                                      width: 1.8,
                                    ),
                                  ),
                                ),
                              ),
                              if (_formError != null) ...[
                                const SizedBox(height: 8),
                                Text(
                                  _formError!,
                                  style: DigiMamaTypography.caption(
                                    color: DigiMamaColors.urgentTitle,
                                  ),
                                ),
                              ],
                              const SizedBox(height: 12),
                              SizedBox(
                                height: 50,
                                child: ElevatedButton.icon(
                                  onPressed: _saveEmergencyContact,
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: DigiMamaColors.primaryTeal,
                                    foregroundColor: Colors.white,
                                  ),
                                  icon: const Icon(
                                    Icons.save_rounded,
                                    size: 18,
                                  ),
                                  label: Text(
                                    _editingContactId == null
                                        ? tr('Save Emergency Contact')
                                        : tr('Update Contact'),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],

                      const SizedBox(height: 22),

                      // Bottom 3-Column Feature Strip matching reference
                      Row(
                        children: [
                          Expanded(
                            child: _SosFeatureBadge(
                              icon: Icons.verified_user_outlined,
                              label: tr('24/7\nPROTECTION'),
                            ),
                          ),
                          Expanded(
                            child: _SosFeatureBadge(
                              icon: Icons.call_rounded,
                              label: tr('TAP TO\nCALL'),
                            ),
                          ),
                          Expanded(
                            child: _SosFeatureBadge(
                              icon: Icons.lock_outline_rounded,
                              label: tr('PRIVATE &\nSECURE'),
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
        ),
      ),
    );
  }
}

class _SosFeatureBadge extends StatelessWidget {
  const _SosFeatureBadge({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, color: DigiMamaColors.primaryTeal, size: 24),
        const SizedBox(height: 8),
        Text(
          label,
          textAlign: TextAlign.center,
          style: DigiMamaTypography.overline(
            color: DigiMamaColors.textSecondary,
          ).copyWith(fontSize: 10, letterSpacing: 1.0, height: 1.35),
        ),
      ],
    );
  }
}
