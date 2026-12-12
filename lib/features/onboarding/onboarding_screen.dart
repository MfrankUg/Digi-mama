import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/design_system/digimama_widgets.dart';
import '../../core/localization/app_localizations.dart';
import '../../core/theme/digimama_colors.dart';
import '../../core/theme/digimama_theme.dart';
import '../../core/theme/digimama_typography.dart';
import '../../shared/models/maternal_models.dart';
import '../../shared/providers/app_providers.dart';
import '../asha/asha_controller.dart';
import '../asha/asha_mascot.dart';
import '../../core/localization/tr.dart';

/// Tolan-inspired, character-first conversational onboarding where Asha
/// stays present across every step and asks one warm question at a time.
class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key, required this.onFinished});

  final VoidCallback onFinished;

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  late int _step;
  late TextEditingController _nameController;
  late final AshaController _ashaController;
  MaternalStage _stage = MaternalStage.pregnant;
  bool _voiceEnabled = true;
  bool _spokenGuidance = true;
  bool _voiceReminders = false;
  String? _nameError;

  @override
  void initState() {
    super.initState();
    final profile = ref.read(userProfileProvider);
    _step = profile.onboardingStep.clamp(0, 6);
    _ashaController = AshaController(defaultMood: AshaMood.welcome)
      ..waveHello();
    _nameController = TextEditingController(
      text: profile.preferredName == 'Sarah' ? '' : profile.preferredName,
    );
    _stage = profile.stage;
    _voiceEnabled = profile.voiceEnabled;
    _spokenGuidance = profile.spokenGuidanceEnabled;
    _voiceReminders = profile.voiceRemindersEnabled;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _ashaController.dispose();
    super.dispose();
  }

  void _triggerPoseForStep(int step) {
    switch (step) {
      case 0:
        _ashaController.waveHello();
      case 1:
        _ashaController.askQuestion();
      case 2:
        _ashaController.pointToProgress();
      case 3:
        _ashaController.encourage();
      case 4:
        _ashaController.happyJump();
      case 5:
        _ashaController.showReminder();
      default:
        _ashaController.celebrateMilestone();
    }
  }

  Future<void> _saveProgress(int nextStep) async {
    if (_step == 3 && nextStep > 3 && _nameController.text.trim().isEmpty) {
      setState(() {
        _nameError = tr('Please enter your name, or tap Skip above');
      });
      _ashaController.askQuestion();
      return;
    }
    if (_nameError != null) {
      setState(() => _nameError = null);
    }
    final current = ref.read(userProfileProvider);
    final name = _nameController.text.trim().isEmpty
        ? current.preferredName
        : _nameController.text.trim();
    await ref
        .read(userProfileProvider.notifier)
        .updateProfile(
          current.copyWith(
            preferredName: name,
            stage: _stage,
            // How far along she is is chosen later on the home screen.
            clearDueDate: true,
            voiceEnabled: _voiceEnabled,
            spokenGuidanceEnabled: _spokenGuidance,
            voiceRemindersEnabled: _voiceReminders,
            onboardingStep: nextStep,
          ),
        );
    if (mounted) {
      setState(() => _step = nextStep);
      _triggerPoseForStep(nextStep);
    }
  }

  Future<void> _finishOnboarding() async {
    await _saveProgress(7);
    final profile = ref.read(userProfileProvider);
    final stageSummary = _stage.label;
    await ref
        .read(ashaMemoriesProvider.notifier)
        .addMemory(
          category: 'stage',
          content: '${profile.preferredName}: $stageSummary',
        );
    await ref.read(userProfileProvider.notifier).completeOnboarding();
    widget.onFinished();
  }

  Future<void> _allowCheckIns() async {
    setState(() => _voiceReminders = true);
    await ref.read(reminderServiceProvider).requestPermission();
    await _saveProgress(6);
  }

  @override
  Widget build(BuildContext context) {
    final strings = ref.watch(appStringsProvider);
    final language = ref.watch(appLanguageProvider);
    final progress = (_step + 1) / 7;

    return Scaffold(
      backgroundColor: DigiMamaColors.canvas,
      body: SafeArea(
        child: Column(
          children: [
            // Clean minimal top bar
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 16, 4),
              child: Row(
                children: [
                  SizedBox(
                    width: 48,
                    height: 48,
                    child: _step > 0
                        ? DigiMamaCircleIconButton(
                            icon: const Icon(
                              Icons.chevron_left_rounded,
                              size: 22,
                            ),
                            onTap: () {
                              final prev = (_step - 1).clamp(0, 6);
                              setState(() => _step = prev);
                              _triggerPoseForStep(prev);
                            },
                            semanticLabel: tr('Back'),
                            size: 46,
                          )
                        : null,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(99),
                      child: LinearProgressIndicator(
                        value: progress,
                        minHeight: 5,
                        backgroundColor: DigiMamaColors.divider,
                        valueColor: const AlwaysStoppedAnimation<Color>(
                          DigiMamaColors.mintTop,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  TextButton(
                    onPressed: _finishOnboarding,
                    style: TextButton.styleFrom(
                      minimumSize: const Size(52, 48),
                      foregroundColor: DigiMamaColors.textSecondary,
                    ),
                    child: Text(
                      strings.skipForNow,
                      style: DigiMamaTypography.caption(
                        color: DigiMamaColors.textSecondary,
                      ).copyWith(fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
            ),

            // Conversational Asha Stage with smooth slide + fade motion
            Expanded(
              child: AnimatedSwitcher(
                duration: MediaQuery.of(context).disableAnimations
                    ? Duration.zero
                    : const Duration(milliseconds: 300),
                switchInCurve: Curves.easeOutCubic,
                switchOutCurve: Curves.easeInCubic,
                transitionBuilder: (child, animation) {
                  final slide = Tween<Offset>(
                    begin: const Offset(0.06, 0),
                    end: Offset.zero,
                  ).animate(animation);
                  return FadeTransition(
                    opacity: animation,
                    child: SlideTransition(position: slide, child: child),
                  );
                },
                child: Center(
                  key: ValueKey(_step),
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 12,
                    ),
                    child: switch (_step) {
                      0 => _buildWelcomeStep(strings),
                      1 => _buildLanguageStep(strings, language),
                      2 => _buildStageStep(strings),
                      3 => _buildPersonalizationStep(strings),
                      4 => _buildReadingAndMatchStep(strings),
                      5 => _buildNotificationAskStep(strings),
                      _ => _buildCompletionStep(strings),
                    },
                  ),
                ),
              ),
            ),

            // Bottom CTA
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 6, 24, 22),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    width: double.infinity,
                    height: 56,
                    child: ElevatedButton(
                      onPressed: _step == 5
                          ? _allowCheckIns
                          : _step < 6
                          ? () => _saveProgress(_step + 1)
                          : _finishOnboarding,
                      child: Text(
                        _step == 0
                            ? strings.getStarted
                            : _step == 5
                            ? tr('Allow gentle check-ins')
                            : _step == 6
                            ? strings.openDashboard
                            : strings.continueLabel,
                        style: DigiMamaTypography.bodyMedium(
                          color: Colors.white,
                        ).copyWith(fontWeight: FontWeight.w600),
                      ),
                    ),
                  ),
                  if (_step == 5) ...[
                    const SizedBox(height: 6),
                    TextButton(
                      onPressed: () {
                        setState(() => _voiceReminders = false);
                        _saveProgress(6);
                      },
                      child: Text(
                        tr('Not right now'),
                        style: DigiMamaTypography.caption(
                          color: DigiMamaColors.textSecondary,
                        ).copyWith(fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                  if (_step == 0) ...[
                    const SizedBox(height: 6),
                    TextButton(
                      onPressed: _finishOnboarding,
                      child: Text(
                        tr('Continue as existing user'),
                        style: DigiMamaTypography.caption(
                          color: DigiMamaColors.primaryTeal,
                        ).copyWith(fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _ashaSpeechHeader(String question, {double mascotSize = 188}) {
    return Column(
      children: [
        AshaMascot(controller: _ashaController, size: mascotSize),
        const SizedBox(height: 10),
        Text(
          question,
          textAlign: TextAlign.center,
          style: DigiMamaTypography.cardTitle().copyWith(fontSize: 20),
        ),
      ],
    );
  }

  Widget _buildWelcomeStep(AppStrings strings) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        AshaMascot(controller: _ashaController, size: 256),
        const SizedBox(height: 18),
        Text(
          tr('Hi there, I am Asha'),
          textAlign: TextAlign.center,
          style: DigiMamaTypography.heroTitle().copyWith(fontSize: 28),
        ),
        const SizedBox(height: 10),
        Text(
          tr('Welcome to DigiMama, your warm companion for pregnancy and motherhood.'),
          textAlign: TextAlign.center,
          style: DigiMamaTypography.body(color: DigiMamaColors.textSecondary),
        ),
      ],
    );
  }

  Widget _buildLanguageStep(AppStrings strings, AppLanguage selected) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _ashaSpeechHeader(strings.chooseLanguage),
        const SizedBox(height: 20),
        ...AppLanguage.values.map((lang) {
          final isSelected = selected == lang;
          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: InkWell(
              onTap: () {
                ref.read(userProfileProvider.notifier).setLanguage(lang);
                _ashaController.happyJump();
              },
              borderRadius: BorderRadius.circular(DigiMamaRadii.milestoneCard),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 14,
                ),
                decoration: BoxDecoration(
                  color: isSelected
                      ? DigiMamaColors.lightMint
                      : DigiMamaColors.surfaceWhite,
                  borderRadius: BorderRadius.circular(
                    DigiMamaRadii.milestoneCard,
                  ),
                  border: Border.all(
                    color: isSelected
                        ? DigiMamaColors.primaryTeal
                        : DigiMamaColors.borderSubtle,
                    width: isSelected ? 2 : 1,
                  ),
                  boxShadow: DigiMamaShadows.softCard,
                ),
                child: Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: isSelected
                            ? DigiMamaColors.primaryTeal
                            : DigiMamaColors.canvas,
                        shape: BoxShape.circle,
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        lang.code.toUpperCase(),
                        style: DigiMamaTypography.caption(
                          color: isSelected
                              ? Colors.white
                              : DigiMamaColors.textPrimary,
                        ).copyWith(fontWeight: FontWeight.w700),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Text(
                        lang.nativeName,
                        style: DigiMamaTypography.cardTitle().copyWith(
                          fontSize: 16,
                        ),
                      ),
                    ),
                    if (isSelected)
                      const Icon(
                        Icons.check_circle_rounded,
                        color: DigiMamaColors.primaryTeal,
                      ),
                  ],
                ),
              ),
            ),
          );
        }),
      ],
    );
  }

  Widget _buildStageStep(AppStrings strings) {
    final stages = <(MaternalStage, String, Color, IconData)>[
      (
        MaternalStage.pregnant,
        strings.stagePregnant,
        DigiMamaColors.mintPill,
        Icons.pregnant_woman_rounded,
      ),
      (
        MaternalStage.postpartum,
        strings.stagePostpartum,
        DigiMamaColors.coralCard,
        Icons.spa_rounded,
      ),
      (
        MaternalStage.caringForBaby,
        strings.stageBabyCare,
        DigiMamaColors.skyCard,
        Icons.child_care_rounded,
      ),
      (
        MaternalStage.information,
        strings.stageHealthInfo,
        DigiMamaColors.butterCard,
        Icons.menu_book_rounded,
      ),
    ];

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _ashaSpeechHeader(strings.yourStageTitle, mascotSize: 176),
        const SizedBox(height: 18),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: 1.12,
          children: stages.map((item) {
            final selected = _stage == item.$1;
            return InkWell(
              onTap: () {
                setState(() => _stage = item.$1);
                _ashaController.encourage();
              },
              borderRadius: BorderRadius.circular(DigiMamaRadii.bentoCard),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: selected ? item.$3 : Colors.white,
                  borderRadius: BorderRadius.circular(DigiMamaRadii.bentoCard),
                  border: Border.all(
                    color: selected
                        ? DigiMamaColors.charcoal
                        : DigiMamaColors.borderSubtle,
                    width: selected ? 2 : 1,
                  ),
                  boxShadow: DigiMamaShadows.softCard,
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: selected
                            ? Colors.white.withValues(alpha: 0.75)
                            : item.$3.withValues(alpha: 0.45),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(item.$4, color: DigiMamaColors.charcoal),
                    ),
                    Text(
                      item.$2,
                      style: DigiMamaTypography.bentoTitle(),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildPersonalizationStep(AppStrings strings) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _ashaSpeechHeader(strings.personalizeTitle, mascotSize: 176),
        const SizedBox(height: 18),
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(DigiMamaRadii.bentoCard),
            boxShadow: DigiMamaShadows.softCard,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(
                controller: _nameController,
                textCapitalization: TextCapitalization.words,
                onChanged: (_) {
                  if (_nameError != null) {
                    setState(() => _nameError = null);
                  }
                },
                decoration: InputDecoration(
                  hintText: strings.preferredNameHint,
                  prefixIcon: const Icon(Icons.person_outline_rounded),
                  errorText: _nameError,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  /// Clean, card-free Reading + Meet Asha moment with large animated Asha and concise copy.
  Widget _buildReadingAndMatchStep(AppStrings strings) {
    final name = _nameController.text.trim().isEmpty
        ? ref.watch(userProfileProvider).preferredName
        : _nameController.text.trim();
    final archetype = switch (_stage) {
      MaternalStage.pregnant => tr('Calm Nurturer'),
      MaternalStage.postpartum => tr('Resilient Healer'),
      MaternalStage.caringForBaby => tr('Attentive Protector'),
      MaternalStage.information => tr('Thoughtful Planner'),
    };

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        AshaMascot(controller: _ashaController, size: 224),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          decoration: BoxDecoration(
            color: DigiMamaColors.lightMint,
            borderRadius: BorderRadius.circular(DigiMamaRadii.pill),
          ),
          child: Text(
            tr('98% Match with Asha'),
            style: DigiMamaTypography.caption(
              color: DigiMamaColors.primaryTeal,
            ).copyWith(fontWeight: FontWeight.w600),
          ),
        ),
        const SizedBox(height: 14),
        Text(
          tr('{name}, you are a {archetype}', {'name': name, 'archetype': archetype}),
          textAlign: TextAlign.center,
          style: DigiMamaTypography.heroTitle().copyWith(fontSize: 25),
        ),
        const SizedBox(height: 8),
        Text(
          tr('Asha is right beside you for every calm milestone.'),
          textAlign: TextAlign.center,
          style: DigiMamaTypography.body(color: DigiMamaColors.textSecondary),
        ),
      ],
    );
  }

  /// Gentle notification preview step with larger Asha and clean dash-free copy.
  Widget _buildNotificationAskStep(AppStrings strings) {
    final name = _nameController.text.trim().isEmpty
        ? ref.watch(userProfileProvider).preferredName
        : _nameController.text.trim();

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        AshaMascot(controller: _ashaController, size: 184),
        const SizedBox(height: 10),
        Text(
          tr('Asha wants to check in gently'),
          textAlign: TextAlign.center,
          style: DigiMamaTypography.cardTitle().copyWith(fontSize: 20),
        ),
        const SizedBox(height: 6),
        Text(
          tr('Only calm, helpful reminders. Never guilt or spam.'),
          textAlign: TextAlign.center,
          style: DigiMamaTypography.caption(
            color: DigiMamaColors.textSecondary,
          ),
        ),
        const SizedBox(height: 18),

        // Realistic Sample Notification Preview Card
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(DigiMamaRadii.bentoCard),
            boxShadow: DigiMamaShadows.softCard,
            border: Border.all(color: DigiMamaColors.borderSubtle),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Image.asset(AshaMood.waveHello.assetPath, width: 44, height: 44),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          tr('Asha'),
                          style: DigiMamaTypography.bodyMedium().copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          tr('8:00 AM'),
                          style: DigiMamaTypography.caption(
                            color: DigiMamaColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      tr('Morning {name}! Drink clean water and rest when you need to.', {'name': name}),
                      style: DigiMamaTypography.body(
                        color: DigiMamaColors.charcoal,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 14),

        // Compact voice preference
        Container(
          padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 8),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(DigiMamaRadii.milestoneCard),
            boxShadow: DigiMamaShadows.softCard,
          ),
          child: Material(
            // Own Material so the switch's ripple shows on the white card.
            type: MaterialType.transparency,
            child: SwitchListTile(
              value: _voiceEnabled,
              onChanged: (v) {
                setState(() {
                  _voiceEnabled = v;
                  _spokenGuidance = v;
                  _voiceReminders = true;
                });
              },
              activeColor: DigiMamaColors.primaryTeal,
              title: Text(
                strings.voiceChatLabel,
                style: DigiMamaTypography.bodyMedium(),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCompletionStep(AppStrings strings) {
    final name = _nameController.text.trim().isEmpty
        ? ref.watch(userProfileProvider).preferredName
        : _nameController.text.trim();
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        AshaMascot(controller: _ashaController, size: 256),
        const SizedBox(height: 14),
        Text(
          strings.readyTitle(name),
          textAlign: TextAlign.center,
          style: DigiMamaTypography.heroTitle(),
        ),
        const SizedBox(height: 8),
        Text(
          strings.corePrinciple,
          textAlign: TextAlign.center,
          style: DigiMamaTypography.body(color: DigiMamaColors.textSecondary),
        ),
      ],
    );
  }
}
