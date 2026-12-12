import 'dart:ui';
import 'package:flutter/material.dart';
import '../theme/digimama_colors.dart';
import '../theme/digimama_theme.dart';
import '../theme/digimama_typography.dart';

/// Soft radial fade mask matching `.fetus-mask` and `.mimi-mask` from CSS.
class RadialFadeMask extends StatelessWidget {
  const RadialFadeMask({
    super.key,
    required this.child,
    this.stops = const [0.0, 0.60, 0.78, 0.96],
  });

  final Widget child;
  final List<double> stops;

  @override
  Widget build(BuildContext context) {
    return ShaderMask(
      shaderCallback: (bounds) => RadialGradient(
        center: Alignment.center,
        radius: 0.56,
        colors: const [
          Colors.black,
          Colors.black,
          Color(0xA6000000),
          Colors.transparent,
        ],
        stops: stops,
      ).createShader(bounds),
      blendMode: BlendMode.dstIn,
      child: child,
    );
  }
}

/// Circular elevated icon button (46–56dp) with WCAG-compliant touch target.
class DigiMamaCircleIconButton extends StatelessWidget {
  const DigiMamaCircleIconButton({
    super.key,
    required this.icon,
    required this.onTap,
    required this.semanticLabel,
    this.size = 50,
    this.backgroundColor = DigiMamaColors.surfaceWhite,
    this.foregroundColor = DigiMamaColors.textPrimary,
    this.border,
    this.showBadge = false,
    this.shadows = DigiMamaShadows.softCard,
  });

  final Widget icon;
  final VoidCallback onTap;
  final String semanticLabel;
  final double size;
  final Color backgroundColor;
  final Color foregroundColor;
  final Border? border;
  final bool showBadge;
  final List<BoxShadow> shadows;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: semanticLabel,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          customBorder: const CircleBorder(),
          child: Container(
            width: size < 48 ? 48 : size,
            height: size < 48 ? 48 : size,
            decoration: BoxDecoration(
              color: backgroundColor,
              shape: BoxShape.circle,
              border: border,
              boxShadow: shadows,
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                IconTheme(
                  data: IconThemeData(color: foregroundColor, size: 22),
                  child: icon,
                ),
                if (showBadge)
                  Positioned(
                    top: 12,
                    right: 13,
                    child: Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: DigiMamaColors.notificationDot,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 1.5),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Tilted frosted glass stat card matching the two floating cards on the Home screen.
class DigiMamaFrostedStatCard extends StatelessWidget {
  const DigiMamaFrostedStatCard({
    super.key,
    required this.value,
    required this.labelLine1,
    required this.labelLine2,
    required this.badgeColor,
    required this.badgeIcon,
    required this.angleRadians,
    required this.onTap,
    required this.semanticLabel,
  });

  final String value;
  final String labelLine1;
  final String labelLine2;
  final Color badgeColor;
  final Widget badgeIcon;
  final double angleRadians;
  final VoidCallback onTap;
  final String semanticLabel;

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.of(context).disableAnimations;
    return Semantics(
      button: true,
      label: semanticLabel,
      child: Transform.rotate(
        angle: reduceMotion ? 0 : angleRadians,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(DigiMamaRadii.frostedCard),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
            child: Material(
              color: Colors.white.withValues(alpha: 0.74),
              child: InkWell(
                onTap: onTap,
                borderRadius: BorderRadius.circular(DigiMamaRadii.frostedCard),
                child: Container(
                  width: 134,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(
                      DigiMamaRadii.frostedCard,
                    ),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.92),
                      width: 1.2,
                    ),
                    boxShadow: DigiMamaShadows.frostedCard,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Flexible(
                            child: Text(
                              value,
                              style: DigiMamaTypography.statNumber(),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          Container(
                            width: 34,
                            height: 34,
                            decoration: BoxDecoration(
                              color: badgeColor,
                              shape: BoxShape.circle,
                            ),
                            alignment: Alignment.center,
                            child: badgeIcon,
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '$labelLine1\n$labelLine2',
                        style: DigiMamaTypography.caption(
                          color: DigiMamaColors.textSecondary,
                        ).copyWith(height: 1.28),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Floating pill bottom navigation supporting the 5 primary destinations:
/// Home, Learn, Care, Journey, Profile.
enum DigiMamaNavTab { home, learn, care, journey, profile }

class DigiMamaFloatingBottomNav extends StatelessWidget {
  const DigiMamaFloatingBottomNav({
    super.key,
    required this.activeTab,
    required this.onSelect,
    required this.labels,
    this.embeddedOnMint = false,
  });

  final DigiMamaNavTab activeTab;
  final ValueChanged<DigiMamaNavTab> onSelect;
  final Map<DigiMamaNavTab, String> labels;
  final bool embeddedOnMint;

  @override
  Widget build(BuildContext context) {
    final items = <(DigiMamaNavTab, IconData, IconData)>[
      (DigiMamaNavTab.home, Icons.home_outlined, Icons.home_rounded),
      (DigiMamaNavTab.learn, Icons.groups_outlined, Icons.groups_rounded),
      (
        DigiMamaNavTab.care,
        Icons.local_hospital_outlined,
        Icons.local_hospital_rounded,
      ),
      (DigiMamaNavTab.journey, Icons.map_outlined, Icons.map_rounded),
      (
        DigiMamaNavTab.profile,
        Icons.person_outline_rounded,
        Icons.person_rounded,
      ),
    ];

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
        child: Container(
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              // Deep teal family so the bar blends with the mint theme.
              colors: [Color(0xFF0C7480), Color(0xFF0A5560)],
            ),
            borderRadius: BorderRadius.circular(32),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.14),
              width: 1,
            ),
            boxShadow: const [
              BoxShadow(
                color: Color(0x400A5560),
                blurRadius: 24,
                offset: Offset(0, 10),
              ),
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
            child: Row(
              children: items.map((entry) {
                final tab = entry.$1;
                final outlinedIcon = entry.$2;
                final filledIcon = entry.$3;
                final isActive = activeTab == tab;
                final label = labels[tab] ?? tab.name;

                return Expanded(
                  child: Semantics(
                    button: true,
                    selected: isActive,
                    label: label,
                    excludeSemantics: true,
                    child: Material(
                      color: Colors.transparent,
                      child: InkWell(
                        onTap: () => onSelect(tab),
                        splashColor: Colors.white24,
                        highlightColor: Colors.transparent,
                        borderRadius: BorderRadius.circular(24),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              AnimatedContainer(
                                duration:
                                    MediaQuery.of(context).disableAnimations
                                    ? Duration.zero
                                    : const Duration(milliseconds: 180),
                                curve: Curves.easeOut,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: isActive
                                      ? DigiMamaColors.mintTop.withValues(
                                          alpha: 0.32,
                                        )
                                      : Colors.transparent,
                                  borderRadius: BorderRadius.circular(99),
                                ),
                                child: Icon(
                                  isActive ? filledIcon : outlinedIcon,
                                  size: 23,
                                  color: isActive
                                      ? Colors.white
                                      : const Color(0xFFC4E8E1),
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                label,
                                style:
                                    DigiMamaTypography.caption(
                                      color: isActive
                                          ? Colors.white
                                          : const Color(0xFFC4E8E1),
                                    ).copyWith(
                                      fontSize: 10.5,
                                      letterSpacing: 0.1,
                                      fontWeight: isActive
                                          ? FontWeight.w600
                                          : FontWeight.w500,
                                    ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
        ),
      ),
    );
  }
}

/// Accessible urgent care safety banner (uses icon + text, never color alone).
class DigiMamaUrgentBanner extends StatelessWidget {
  const DigiMamaUrgentBanner({
    super.key,
    required this.title,
    required this.body,
  });

  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: DigiMamaColors.urgentBg,
          borderRadius: BorderRadius.circular(DigiMamaRadii.frostedCard),
          border: Border.all(color: DigiMamaColors.urgentBorder),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(
              padding: EdgeInsets.only(top: 2),
              child: Icon(
                Icons.warning_amber_rounded,
                color: DigiMamaColors.urgentTitle,
                size: 20,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: DigiMamaTypography.caption(
                      color: DigiMamaColors.urgentTitle,
                    ).copyWith(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    body,
                    style: DigiMamaTypography.caption(
                      color: DigiMamaColors.urgentBody,
                    ).copyWith(fontSize: 12, height: 1.45),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Reusable rounded modal bottom sheet matching `SheetModal` in `App.tsx`.
Future<T?> showDigiMamaSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) {
      return Padding(
        padding: EdgeInsets.only(
          left: 12,
          right: 12,
          bottom: MediaQuery.of(ctx).viewInsets.bottom + 12,
        ),
        child: Container(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(ctx).size.height * 0.84,
          ),
          decoration: BoxDecoration(
            color: DigiMamaColors.surfaceWhite,
            borderRadius: BorderRadius.circular(DigiMamaRadii.modalSheet),
            boxShadow: const [
              BoxShadow(
                color: Color(0x47000000),
                blurRadius: 50,
                offset: Offset(0, 20),
              ),
            ],
          ),
          child: SafeArea(
            top: false,
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      margin: const EdgeInsets.only(bottom: 16),
                      decoration: BoxDecoration(
                        color: DigiMamaColors.inputBorder,
                        borderRadius: BorderRadius.circular(99),
                      ),
                    ),
                  ),
                  builder(ctx),
                ],
              ),
            ),
          ),
        ),
      );
    },
  );
}
