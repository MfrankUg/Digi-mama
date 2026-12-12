import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';

/// Four distinct atmospheric phases driven by the local clock.
enum SkyPeriod {
  morning('Morning'),
  afternoon('Afternoon'),
  sunset('Sunset'),
  night('Night');

  const SkyPeriod(this.label);
  final String label;

  /// Resolves the natural sky period for [time].
  static SkyPeriod fromDateTime(DateTime time) {
    final minutes = time.hour * 60 + time.minute;
    if (minutes >= 5 * 60 + 30 && minutes < 11 * 60 + 30) {
      return SkyPeriod.morning;
    }
    if (minutes >= 11 * 60 + 30 && minutes < 17 * 60) {
      return SkyPeriod.afternoon;
    }
    if (minutes >= 17 * 60 && minutes < 19 * 60 + 30) {
      return SkyPeriod.sunset;
    }
    return SkyPeriod.night;
  }
}

/// Full-bleed living sky & meadow environment for the Ask Asha screen.
///
/// Automatically transitions between Morning, Afternoon, Sunset, and Night
/// based on the current local time (or an optional [overridePeriod] for preview),
/// with multi-layer volumetric clouds drifting continuously in parallax,
/// sun/moon glow, twinkling night stars, fireflies, and swaying hills.
class AshaLivingSkyBackground extends StatefulWidget {
  const AshaLivingSkyBackground({super.key, this.overridePeriod});

  /// When null, follows [DateTime.now] and refreshes every minute.
  final SkyPeriod? overridePeriod;

  @override
  State<AshaLivingSkyBackground> createState() =>
      _AshaLivingSkyBackgroundState();
}

class _AshaLivingSkyBackgroundState extends State<AshaLivingSkyBackground>
    with SingleTickerProviderStateMixin {
  late final AnimationController _loopCtrl;
  Timer? _clockTimer;
  DateTime _now = DateTime.now();

  @override
  void initState() {
    super.initState();
    // 60-second seamless loop for continuous parallax cloud drift & sway.
    _loopCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 60),
    )..repeat();

    _clockTimer = Timer.periodic(const Duration(minutes: 1), (_) {
      if (mounted) setState(() => _now = DateTime.now());
    });
  }

  @override
  void dispose() {
    _clockTimer?.cancel();
    _loopCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.of(context).disableAnimations;
    final period = widget.overridePeriod ?? SkyPeriod.fromDateTime(_now);

    return AnimatedBuilder(
      animation: _loopCtrl,
      builder: (context, _) {
        return CustomPaint(
          painter: _LivingSkyMeadowPainter(
            progress: reduceMotion ? 0.0 : _loopCtrl.value,
            period: period,
            localTime: _now,
          ),
        );
      },
    );
  }
}

class _SkyPalette {
  const _SkyPalette({
    required this.skyColors,
    required this.skyStops,
    required this.cloudHighlight,
    required this.cloudBody,
    required this.cloudShadow,
    required this.cloudOpacity,
    required this.treeBack,
    required this.treeFront,
    required this.hillBack,
    required this.hillMid,
    required this.hillFrontColors,
    required this.celestialColor,
    required this.celestialGlow,
  });

  final List<Color> skyColors;
  final List<double> skyStops;
  final Color cloudHighlight;
  final Color cloudBody;
  final Color cloudShadow;
  final double cloudOpacity;
  final Color treeBack;
  final Color treeFront;
  final Color hillBack;
  final Color hillMid;
  final List<Color> hillFrontColors;
  final Color celestialColor;
  final Color celestialGlow;

  static _SkyPalette forPeriod(SkyPeriod period) => switch (period) {
    SkyPeriod.morning => const _SkyPalette(
      skyColors: [
        Color(0xFF4CA8E0),
        Color(0xFF8CD2F0),
        Color(0xFFFDE3C8),
        Color(0xFFFFD3B6),
      ],
      skyStops: [0.0, 0.36, 0.64, 0.78],
      cloudHighlight: Color(0xFFFFFBF2),
      cloudBody: Color(0xFFFFF3E4),
      cloudShadow: Color(0xFFE9C7B8),
      cloudOpacity: 0.90,
      treeBack: Color(0xFF5FA65A),
      treeFront: Color(0xFF72BC66),
      hillBack: Color(0xFF86C868),
      hillMid: Color(0xFF6FB958),
      hillFrontColors: [
        Color(0xFFA2E269),
        Color(0xFF68B649),
        Color(0xFF488F36),
      ],
      celestialColor: Color(0xFFFFF5C2),
      celestialGlow: Color(0xFFFFC978),
    ),
    SkyPeriod.afternoon => const _SkyPalette(
      skyColors: [
        Color(0xFF2FA8E8),
        Color(0xFF67C9F7),
        Color(0xFFB5ECFC),
        Color(0xFFDDF9F2),
      ],
      skyStops: [0.0, 0.35, 0.62, 0.78],
      cloudHighlight: Color(0xFFFFFFFF),
      cloudBody: Color(0xFFF5FAFF),
      cloudShadow: Color(0xFFBCD5EA),
      cloudOpacity: 0.92,
      treeBack: Color(0xFF5CA355),
      treeFront: Color(0xFF6FB762),
      hillBack: Color(0xFF83C65E),
      hillMid: Color(0xFF6FB952),
      hillFrontColors: [
        Color(0xFF9BE05E),
        Color(0xFF65B343),
        Color(0xFF478E35),
      ],
      celestialColor: Color(0xFFFFFCE0),
      celestialGlow: Color(0xFFFFE58F),
    ),
    SkyPeriod.sunset => const _SkyPalette(
      skyColors: [
        Color(0xFF2B2D6E),
        Color(0xFF7B4378),
        Color(0xFFD96B6B),
        Color(0xFFFFA95E),
      ],
      skyStops: [0.0, 0.30, 0.56, 0.76],
      cloudHighlight: Color(0xFFFFD59E),
      cloudBody: Color(0xFFF79C79),
      cloudShadow: Color(0xFF7A4469),
      cloudOpacity: 0.88,
      treeBack: Color(0xFF3E5E45),
      treeFront: Color(0xFF4E724B),
      hillBack: Color(0xFF5D7648),
      hillMid: Color(0xFF4A683B),
      hillFrontColors: [
        Color(0xFF6A8542),
        Color(0xFF436133),
        Color(0xFF2B4324),
      ],
      celestialColor: Color(0xFFFFE08A),
      celestialGlow: Color(0xFFFF7A45),
    ),
    SkyPeriod.night => const _SkyPalette(
      skyColors: [
        Color(0xFF071126),
        Color(0xFF0E2244),
        Color(0xFF193960),
        Color(0xFF224E6E),
      ],
      skyStops: [0.0, 0.34, 0.60, 0.78],
      cloudHighlight: Color(0xFF9EC0DC),
      cloudBody: Color(0xFF4A6D8E),
      cloudShadow: Color(0xFF1E3552),
      cloudOpacity: 0.58,
      treeBack: Color(0xFF163632),
      treeFront: Color(0xFF1E483E),
      hillBack: Color(0xFF1E453B),
      hillMid: Color(0xFF183A33),
      hillFrontColors: [
        Color(0xFF235244),
        Color(0xFF163B32),
        Color(0xFF0E2722),
      ],
      celestialColor: Color(0xFFF7F8E8),
      celestialGlow: Color(0xFF9AD0F5),
    ),
  };
}

class _CloudSpec {
  const _CloudSpec({
    required this.xStart,
    required this.yFactor,
    required this.scale,
    required this.speedCycles,
    required this.depthAlpha,
    required this.seed,
  });

  final double xStart; // 0..1 initial horizontal fraction
  final double yFactor; // vertical fraction of screen height
  final double scale; // relative cloud size
  final int speedCycles; // integer cycles per 60s loop for seamless wrap
  final double depthAlpha;
  final int seed;
}

class _LivingSkyMeadowPainter extends CustomPainter {
  _LivingSkyMeadowPainter({
    required this.progress,
    required this.period,
    required this.localTime,
  });

  final double progress; // 0..1 continuous loop
  final SkyPeriod period;
  final DateTime localTime;

  static const List<_CloudSpec> _clouds = [
    // Distant slow high-altitude clouds
    _CloudSpec(
      xStart: 0.10,
      yFactor: 0.13,
      scale: 0.68,
      speedCycles: 1,
      depthAlpha: 0.62,
      seed: 1,
    ),
    _CloudSpec(
      xStart: 0.62,
      yFactor: 0.16,
      scale: 0.74,
      speedCycles: 1,
      depthAlpha: 0.65,
      seed: 2,
    ),
    // Midground cumulus clouds
    _CloudSpec(
      xStart: 0.30,
      yFactor: 0.24,
      scale: 0.96,
      speedCycles: 2,
      depthAlpha: 0.85,
      seed: 3,
    ),
    _CloudSpec(
      xStart: 0.82,
      yFactor: 0.29,
      scale: 0.88,
      speedCycles: 2,
      depthAlpha: 0.82,
      seed: 4,
    ),
    // Foreground larger fluffy clouds
    _CloudSpec(
      xStart: 0.05,
      yFactor: 0.36,
      scale: 1.12,
      speedCycles: 3,
      depthAlpha: 0.94,
      seed: 5,
    ),
    _CloudSpec(
      xStart: 0.56,
      yFactor: 0.41,
      scale: 1.02,
      speedCycles: 3,
      depthAlpha: 0.90,
      seed: 6,
    ),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final palette = _SkyPalette.forPeriod(period);
    final phase = progress * 2 * math.pi;

    // 1. Sky Gradient
    final skyPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: palette.skyColors,
        stops: palette.skyStops,
      ).createShader(Rect.fromLTWH(0, 0, w, h));
    canvas.drawRect(Rect.fromLTWH(0, 0, w, h), skyPaint);

    // 2. Twinkling Stars (Night & faint early Sunset)
    if (period == SkyPeriod.night || period == SkyPeriod.sunset) {
      _drawStars(
        canvas,
        w,
        h,
        phase,
        alphaScale: period == SkyPeriod.night ? 1.0 : 0.28,
      );
    }

    // 3. Sun or Moon with atmospheric halo
    _drawCelestialBody(canvas, w, h, palette, phase);

    // 4. Layered Realistic Volumetric Clouds drifting continuously left->right
    for (final cloud in _clouds) {
      final wrapWidth = w + 280.0;
      final rawX =
          ((cloud.xStart + progress * cloud.speedCycles) % 1.0) * wrapWidth -
          140.0;
      final bobY = math.sin(phase * 2 + cloud.seed) * 3.5;
      _drawVolumetricCloud(
        canvas,
        center: Offset(rawX, h * cloud.yFactor + bobY),
        scale: cloud.scale * (w / 390.0).clamp(0.85, 1.35),
        palette: palette,
        alpha: palette.cloudOpacity * cloud.depthAlpha,
        seed: cloud.seed,
      );
    }

    // 5. Right-side swaying tree canopy
    final treeSway = math.sin(phase * 4) * 3.2;
    canvas.drawCircle(
      Offset(w * 1.02 + treeSway, h * 0.43),
      w * 0.23,
      Paint()..color = palette.treeBack,
    );
    canvas.drawCircle(
      Offset(w * 0.90 + treeSway * 1.15, h * 0.50),
      w * 0.14,
      Paint()..color = palette.treeFront,
    );

    // 6. Distant rolling hill
    final backHill = Path()
      ..moveTo(0, h * 0.62)
      ..quadraticBezierTo(w * 0.26, h * 0.54, w * 0.56, h * 0.62)
      ..quadraticBezierTo(w * 0.82, h * 0.68, w, h * 0.58)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(backHill, Paint()..color = palette.hillBack);

    // 7. Midground meadow hill
    final midHill = Path()
      ..moveTo(0, h * 0.69)
      ..quadraticBezierTo(w * 0.35, h * 0.63, w * 0.70, h * 0.70)
      ..quadraticBezierTo(w * 0.88, h * 0.73, w, h * 0.67)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(midHill, Paint()..color = palette.hillMid);

    // 8. Foreground lush meadow gradient
    final frontHill = Path()
      ..moveTo(0, h * 0.76)
      ..quadraticBezierTo(w * 0.48, h * 0.70, w, h * 0.78)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    final frontPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: palette.hillFrontColors,
      ).createShader(Rect.fromLTWH(0, h * 0.70, w, h * 0.30));
    canvas.drawPath(frontHill, frontPaint);

    // 9. Gentle glowing fireflies over the meadow at Night
    if (period == SkyPeriod.night) {
      _drawFireflies(canvas, w, h, phase);
    }
  }

  void _drawCelestialBody(
    Canvas canvas,
    double w,
    double h,
    _SkyPalette palette,
    double phase,
  ) {
    final pulse = 1.0 + 0.05 * math.sin(phase * 3);
    final Offset center = switch (period) {
      SkyPeriod.morning => Offset(w * 0.22, h * 0.26),
      SkyPeriod.afternoon => Offset(w * 0.76, h * 0.16),
      SkyPeriod.sunset => Offset(w * 0.24, h * 0.44),
      SkyPeriod.night => Offset(w * 0.78, h * 0.18),
    };

    final double radius = switch (period) {
      SkyPeriod.morning => 30.0,
      SkyPeriod.afternoon => 26.0,
      SkyPeriod.sunset => 38.0,
      SkyPeriod.night => 24.0,
    };

    // Soft atmospheric outer glow
    final glowRadius = radius * (period == SkyPeriod.sunset ? 4.4 : 3.4) * pulse;
    final glowPaint = Paint()
      ..shader = RadialGradient(
        colors: [
          palette.celestialGlow.withValues(
            alpha: period == SkyPeriod.night ? 0.35 : 0.55,
          ),
          palette.celestialGlow.withValues(alpha: 0.14),
          palette.celestialGlow.withValues(alpha: 0.0),
        ],
        stops: const [0.0, 0.45, 1.0],
      ).createShader(Rect.fromCircle(center: center, radius: glowRadius));
    canvas.drawCircle(center, glowRadius, glowPaint);

    if (period == SkyPeriod.night) {
      // Crescent moon
      canvas.saveLayer(
        Rect.fromCircle(center: center, radius: radius + 4),
        Paint(),
      );
      canvas.drawCircle(center, radius, Paint()..color = palette.celestialColor);
      canvas.drawCircle(
        center.translate(radius * 0.42, -radius * 0.18),
        radius * 0.88,
        Paint()..blendMode = BlendMode.clear,
      );
      canvas.restore();
    } else {
      // Sun disc
      canvas.drawCircle(
        center,
        radius,
        Paint()
          ..shader = RadialGradient(
            colors: [palette.celestialColor, palette.celestialGlow],
          ).createShader(Rect.fromCircle(center: center, radius: radius)),
      );
    }
  }

  void _drawStars(
    Canvas canvas,
    double w,
    double h,
    double phase, {
    required double alphaScale,
  }) {
    const starCoords = <List<double>>[
      [0.08, 0.07, 1.5],
      [0.18, 0.12, 1.1],
      [0.27, 0.06, 1.8],
      [0.36, 0.15, 1.2],
      [0.44, 0.09, 1.6],
      [0.53, 0.14, 1.1],
      [0.61, 0.07, 1.9],
      [0.69, 0.12, 1.3],
      [0.86, 0.08, 1.7],
      [0.92, 0.16, 1.2],
      [0.14, 0.24, 1.3],
      [0.32, 0.27, 1.1],
      [0.49, 0.22, 1.5],
      [0.66, 0.26, 1.2],
      [0.88, 0.29, 1.4],
      [0.22, 0.35, 1.0],
      [0.57, 0.33, 1.2],
      [0.74, 0.37, 1.1],
    ];

    for (var i = 0; i < starCoords.length; i++) {
      final s = starCoords[i];
      final twinkle = 0.45 + 0.55 * math.sin(phase * (6 + (i % 5)) + i * 1.7);
      final paint = Paint()
        ..color = Colors.white.withValues(
          alpha: (twinkle * alphaScale).clamp(0.0, 1.0),
        );
      canvas.drawCircle(Offset(w * s[0], h * s[1]), s[2], paint);
    }
  }

  void _drawVolumetricCloud(
    Canvas canvas, {
    required Offset center,
    required double scale,
    required _SkyPalette palette,
    required double alpha,
    required int seed,
  }) {
    final s = scale;
    // Asymmetric multi-puff cumulus silhouette for organic realism
    final puffs = <(Offset, double)>[
      (Offset(-46 * s, 8 * s), 22 * s),
      (Offset(-22 * s, -4 * s), 28 * s),
      (Offset(6 * s, -10 * s), 33 * s),
      (Offset(32 * s, -2 * s), 26 * s),
      (Offset(52 * s, 9 * s), 20 * s),
      if (seed.isEven) (Offset(-8 * s, 10 * s), 24 * s),
    ];

    // 1. Soft diffused underside shadow
    final shadowPaint = Paint()
      ..color = palette.cloudShadow.withValues(alpha: (alpha * 0.72).clamp(0, 1))
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, 7 * s);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: center.translate(0, 16 * s),
          width: 112 * s,
          height: 24 * s,
        ),
        Radius.circular(18 * s),
      ),
      shadowPaint,
    );

    // 2. Main volumetric cloud body
    final bodyPaint = Paint()
      ..color = palette.cloudBody.withValues(alpha: alpha.clamp(0, 1))
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, 3.5 * s);
    for (final (offset, r) in puffs) {
      canvas.drawCircle(center + offset, r, bodyPaint);
    }
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: center.translate(2 * s, 12 * s),
          width: 106 * s,
          height: 26 * s,
        ),
        Radius.circular(18 * s),
      ),
      bodyPaint,
    );

    // 3. Sunlit/moonlit top highlight rim
    final highlightPaint = Paint()
      ..color = palette.cloudHighlight.withValues(
        alpha: (alpha * 0.85).clamp(0, 1),
      )
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, 4.5 * s);
    for (final (offset, r) in puffs.take(4)) {
      canvas.drawCircle(
        center + offset.translate(-2 * s, -5 * s),
        r * 0.74,
        highlightPaint,
      );
    }
  }

  void _drawFireflies(Canvas canvas, double w, double h, double phase) {
    const spots = <List<double>>[
      [0.16, 0.72],
      [0.34, 0.66],
      [0.64, 0.69],
      [0.82, 0.75],
      [0.48, 0.80],
      [0.24, 0.84],
    ];
    for (var i = 0; i < spots.length; i++) {
      final dx = math.sin(phase * 3 + i * 2.1) * 14;
      final dy = math.cos(phase * 4 + i * 1.4) * 10;
      final glow = 0.35 + 0.65 * (0.5 + 0.5 * math.sin(phase * 8 + i * 1.9));
      final pos = Offset(w * spots[i][0] + dx, h * spots[i][1] + dy);
      canvas.drawCircle(
        pos,
        6.5,
        Paint()
          ..color = const Color(0xFFFFEE93).withValues(alpha: glow * 0.32)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
      );
      canvas.drawCircle(
        pos,
        2.0,
        Paint()..color = const Color(0xFFFFF8C9).withValues(alpha: glow),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _LivingSkyMeadowPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.period != period ||
        oldDelegate.localTime.minute != localTime.minute;
  }
}
