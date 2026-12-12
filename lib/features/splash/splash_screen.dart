import 'dart:async';
import 'package:flutter/material.dart';
import '../../core/theme/digimama_colors.dart';
import '../../core/theme/digimama_typography.dart';
import '../../core/localization/tr.dart';

/// Unified DigiMama splash screen featuring the Mother-and-Baby Embrace logo
/// on a soft mint background matching Android's native launch window seamlessly.
class SplashScreen extends StatefulWidget {
  const SplashScreen({
    super.key,
    required this.onComplete,
    this.duration = const Duration(milliseconds: 1400),
  });

  final VoidCallback onComplete;
  final Duration duration;

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _animCtrl;
  late final Animation<double> _scaleAnim;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _animCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 520),
    )..forward();
    _scaleAnim = Tween<double>(begin: 0.92, end: 1.0).animate(
      CurvedAnimation(parent: _animCtrl, curve: Curves.easeOutCubic),
    );
    _timer = Timer(widget.duration, () {
      if (mounted) widget.onComplete();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _animCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: DigiMamaColors.lightMint,
      body: SafeArea(
        child: SizedBox(
          width: double.infinity,
          child: FadeTransition(
            opacity: _animCtrl,
            child: ScaleTransition(
              scale: _scaleAnim,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Spacer(flex: 2),
                  Image.asset(
                    'assets/images/Mother-and-Baby-Embrace-Logo.png',
                    width: 210,
                    height: 210,
                    fit: BoxFit.contain,
                    semanticLabel: tr('DigiMama Mother and Baby Embrace Logo'),
                  ),
                  const SizedBox(height: 22),
                  Text(
                    tr('DigiMama'),
                    style: DigiMamaTypography.heroTitle(
                      color: DigiMamaColors.deepTeal,
                    ).copyWith(fontSize: 32, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    tr('Your motherhood journey, together.'),
                    textAlign: TextAlign.center,
                    style: DigiMamaTypography.bodyMedium(
                      color: DigiMamaColors.deepTeal.withValues(alpha: 0.78),
                    ),
                  ),
                  const Spacer(flex: 2),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
