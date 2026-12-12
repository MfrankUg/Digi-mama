import 'dart:async';

import 'package:flutter/material.dart';
import '../../features/asha/asha_controller.dart';
import '../../features/asha/asha_mascot.dart';
import '../theme/digimama_typography.dart';
import '../localization/tr.dart';

/// Floating Asha & SOS action buttons rendered across every post-onboarding
/// screen. Asha floats on top as the living animated cartoon (same motion as
/// the Home screen), with the SOS button beneath her.
class FloatingAshaSosCluster extends StatefulWidget {
  const FloatingAshaSosCluster({
    super.key,
    required this.showAsha,
    required this.showSos,
    required this.bottomOffset,
    required this.onTapAsha,
    required this.onTapSos,
  });

  final bool showAsha;
  final bool showSos;
  final double bottomOffset;
  final VoidCallback onTapAsha;
  final VoidCallback onTapSos;

  @override
  State<FloatingAshaSosCluster> createState() => _FloatingAshaSosClusterState();
}

class _FloatingAshaSosClusterState extends State<FloatingAshaSosCluster> {
  static const double _ashaSize = 88;

  late final AshaController _ashaController;
  Timer? _poseTimer;
  int _poseStep = 0;

  @override
  void initState() {
    super.initState();
    _ashaController = AshaController(defaultMood: AshaMood.waveHello)
      ..waveHello();
    // Alternate wave / happy jump, matching the Home screen Asha.
    _poseTimer = Timer.periodic(const Duration(milliseconds: 3000), (_) {
      if (!mounted || !widget.showAsha) return;
      _poseStep = (_poseStep + 1) % 2;
      if (_poseStep == 0) {
        _ashaController.happyJump();
      } else {
        _ashaController.waveHello();
      }
    });
  }

  @override
  void dispose() {
    _poseTimer?.cancel();
    _ashaController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.showAsha && !widget.showSos) return const SizedBox.shrink();

    return Positioned.fill(
      child: SafeArea(
        child: Align(
          alignment: Alignment.bottomRight,
          child: Padding(
            padding: EdgeInsets.only(right: 12, bottom: widget.bottomOffset),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                if (widget.showAsha)
                  Semantics(
                    button: true,
                    label: tr('Open Asha companion'),
                    excludeSemantics: true,
                    child: AshaMascot(
                      controller: _ashaController,
                      size: _ashaSize,
                      onTap: widget.onTapAsha,
                    ),
                  ),
                if (widget.showSos && widget.showAsha)
                  const SizedBox(height: 4),
                if (widget.showSos) _SosFab(onTap: widget.onTapSos),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SosFab extends StatelessWidget {
  const _SosFab({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: tr('SOS Emergency'),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          customBorder: const CircleBorder(),
          child: Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFFEF4444), Color(0xFFB91C1C)],
              ),
              border: Border.all(color: Colors.white, width: 2),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x52DC2626),
                  blurRadius: 16,
                  offset: Offset(0, 6),
                ),
              ],
            ),
            alignment: Alignment.center,
            child: Text(
              tr('SOS'),
              style: DigiMamaTypography.caption(color: Colors.white).copyWith(
                fontSize: 13,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.6,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
