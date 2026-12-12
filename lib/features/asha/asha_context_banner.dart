import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/digimama_colors.dart';
import '../../core/theme/digimama_theme.dart';
import '../../core/theme/digimama_typography.dart';
import '../../shared/providers/app_providers.dart';
import 'asha_controller.dart';
import 'asha_engine.dart';
import '../../core/localization/tr.dart';

/// Compact contextual Asha companion card that appears across features so
/// Asha feels present throughout the app, not confined to one chat tab.
class AshaContextBanner extends ConsumerWidget {
  const AshaContextBanner({
    super.key,
    required this.screenContext,
    required this.onOpenAsha,
  });

  final String screenContext;
  final VoidCallback onOpenAsha;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(userProfileProvider);
    final language = ref.watch(appLanguageProvider);
    final metrics = ref.watch(pregnancyMetricsProvider);
    final message = AshaCompanionEngine.contextualGreeting(
      screenContext: screenContext,
      profile: profile,
      language: language,
      pregnancyWeek: metrics.completedWeeks,
    );

    final pose = switch (screenContext) {
      'journey' => AshaMood.showingReminder,
      'baby_growth' => AshaMood.pointToProgress,
      'nutrition' => AshaMood.encouraging,
      'care' => AshaMood.reassuring,
      _ => AshaMood.waveHello,
    };

    return Semantics(
      button: true,
      label: tr('Ask Asha: {message}', {'message': message}),
      child: InkWell(
        onTap: onOpenAsha,
        borderRadius: BorderRadius.circular(DigiMamaRadii.milestoneCard),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: DigiMamaColors.butterTint,
            borderRadius: BorderRadius.circular(DigiMamaRadii.milestoneCard),
            border: Border.all(
              color: DigiMamaColors.butterCard,
              width: 1,
            ),
          ),
          child: Row(
            children: [
              Image.asset(
                pose.assetPath,
                width: 78,
                height: 78,
                fit: BoxFit.contain,
                semanticLabel: tr('Asha avatar'),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      tr('ASHA CHECK-IN'),
                      style: DigiMamaTypography.overline(
                        color: DigiMamaColors.butterHeadingAccent,
                      ).copyWith(fontSize: 10.5),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      message,
                      style: DigiMamaTypography.caption(
                        color: DigiMamaColors.textPrimary,
                      ).copyWith(fontWeight: FontWeight.w500),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                width: 36,
                height: 36,
                decoration: const BoxDecoration(
                  color: DigiMamaColors.charcoal,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.north_east_rounded,
                  color: Colors.white,
                  size: 16,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
