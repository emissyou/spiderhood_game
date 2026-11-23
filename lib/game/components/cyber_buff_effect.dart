import 'dart:math' as math;
import 'package:flutter/material.dart';

/// Renders a sci-fi cybernetic buff aura effect (Reference: Image 3).
///
/// Features:
/// 1. Concentric ground-projected technological cyber rings with rotating segments,
///    corner brackets, and rune tick dashes.
/// 2. Ascending vertical energy beacon / pillar of ethereal blue flame rising from the core.
/// 3. Rising stream of glowing spark particles / motes floating upward.
class CyberBuffEffect {
  static final Paint _groundGlow = Paint()..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10.0);
  static final Paint _arcPaint = Paint()..style = PaintingStyle.stroke;
  static final Paint _solidStroke = Paint()..style = PaintingStyle.stroke;
  static final Paint _flameGlow = Paint()..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8.0);
  static final Paint _flameCore = Paint()..style = PaintingStyle.fill;
  static final Paint _particleGlow = Paint()..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3.0);
  static final Paint _particleCore = Paint()..style = PaintingStyle.fill;

  /// Renders the complete cyber buff aura on the ground and upward.
  ///
  /// [groundCenter] is the center point on the floor/platform.
  /// [radius] is the radius of the outer technological ground circle.
  /// [pillarHeight] is the vertical height of the rising light beam.
  /// [timer] is the elapsed time for smooth animations.
  /// [themeColor] is the primary glow color (defaults to neon cyan-blue `0xFF38BDF8`).
  static void render({
    required Canvas canvas,
    required Offset groundCenter,
    double radius = 22.0,
    double pillarHeight = 52.0,
    required double timer,
    Color themeColor = const Color(0xFF38BDF8),
  }) {
    canvas.save();
    canvas.translate(groundCenter.dx, groundCenter.dy);

    final pulse = math.sin(timer * 5.0) * 0.15 + 0.85;
    final rx = radius;
    final ry = radius * 0.38; // Elliptical 3D floor perspective

    // =========================================================================
    // 1. CONCENTRIC CYBERNETIC GROUND RUNES (Reference: Image 3 Base)
    // =========================================================================

    // 1a. Base Ambient Floor Bloom
    _groundGlow.color = themeColor.withValues(alpha: 0.38 * pulse);
    canvas.drawOval(Rect.fromCenter(center: Offset.zero, width: rx * 2.2, height: ry * 2.2), _groundGlow);

    // 1b. Outer segmented rune ring with ticks
    final rotOuter = timer * 0.85;
    final outerRect = Rect.fromCenter(center: Offset.zero, width: rx * 2.0, height: ry * 2.0);
    _arcPaint
      ..color = themeColor.withValues(alpha: 0.80)
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.square;

    // 4 broken outer arc segments
    for (int i = 0; i < 4; i++) {
      final startAngle = rotOuter + i * (math.pi * 0.5) + 0.12;
      const sweepAngle = math.pi * 0.32;
      canvas.drawArc(outerRect, startAngle, sweepAngle, false, _arcPaint);
    }

    // Outer perimeter tech corner ticks / brackets
    _solidStroke
      ..color = themeColor.withValues(alpha: 0.65 * pulse)
      ..strokeWidth = 1.2;
    for (int i = 0; i < 8; i++) {
      final angle = rotOuter + i * (math.pi / 4.0);
      final px = math.cos(angle) * (rx * 1.08);
      final py = math.sin(angle) * (ry * 1.08);
      final px2 = math.cos(angle) * (rx * 1.18);
      final py2 = math.sin(angle) * (ry * 1.18);
      canvas.drawLine(Offset(px, py), Offset(px2, py2), _solidStroke);
    }

    // 1c. Middle circuit ring rotating counter-clockwise
    final rotMid = -timer * 1.2;
    final midRect = Rect.fromCenter(center: Offset.zero, width: rx * 1.45, height: ry * 1.45);
    _arcPaint
      ..color = Colors.white.withValues(alpha: 0.85)
      ..strokeWidth = 1.8;
    for (int i = 0; i < 3; i++) {
      final startAngle = rotMid + i * (math.pi * 2.0 / 3.0) + 0.15;
      const sweepAngle = math.pi * 0.40;
      canvas.drawArc(midRect, startAngle, sweepAngle, false, _arcPaint);
    }

    // 1d. Inner bright radiant core ring
    final innerRect = Rect.fromCenter(center: Offset.zero, width: rx * 0.85, height: ry * 0.85);
    final coreGlow = Paint()
      ..color = themeColor.withValues(alpha: 0.80 * pulse)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.5
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4.0);
    canvas.drawOval(innerRect, coreGlow);

    _solidStroke
      ..color = Colors.white
      ..strokeWidth = 1.6;
    canvas.drawOval(innerRect, _solidStroke);

    // =========================================================================
    // 2. ASCENDING VERTICAL LIGHT PILLAR / FLAME STREAM (Image 3 Center)
    // =========================================================================
    final flamePath = Path();
    final halfBaseW = rx * 0.35;
    final flameH = pillarHeight * pulse;

    // Organic sine oscillation for waving flame / energy stream
    final wave1 = math.sin(timer * 7.0) * 3.0;
    final wave2 = math.cos(timer * 6.5) * 2.5;

    flamePath.moveTo(-halfBaseW, 0);
    // Left rising curve tapering upward
    flamePath.cubicTo(
      -halfBaseW * 0.7 + wave1,
      -flameH * 0.35,
      -halfBaseW * 0.35 + wave2,
      -flameH * 0.75,
      0 + wave1 * 0.5,
      -flameH,
    );
    // Right falling curve
    flamePath.cubicTo(
      halfBaseW * 0.35 + wave2,
      -flameH * 0.75,
      halfBaseW * 0.7 + wave1,
      -flameH * 0.35,
      halfBaseW,
      0,
    );
    flamePath.close();

    // Soft outer blue beacon aura
    _flameGlow.color = themeColor.withValues(alpha: 0.45 * pulse);
    canvas.drawPath(flamePath, _flameGlow);

    // Brilliant luminous core gradient (white at ground to translucent cyan fading at top)
    final flameShader = LinearGradient(
      begin: Alignment.bottomCenter,
      end: Alignment.topCenter,
      colors: [
        Colors.white.withValues(alpha: 0.90),
        themeColor.withValues(alpha: 0.80),
        themeColor.withValues(alpha: 0.35),
        Colors.transparent,
      ],
      stops: const [0.0, 0.25, 0.70, 1.0],
    ).createShader(Rect.fromLTWH(-halfBaseW * 1.5, -flameH, halfBaseW * 3.0, flameH));

    _flameCore.shader = flameShader;
    canvas.drawPath(flamePath, _flameCore);

    // =========================================================================
    // 3. RISING STREAM OF SPARK MOTES (Ascending Energy Dust)
    // =========================================================================
    const int particleCount = 10;
    for (int i = 0; i < particleCount; i++) {
      // Periodic progress 0.0 -> 1.0
      final progress = ((timer * 0.7) + (i / particleCount)) % 1.0;
      final py = -progress * (pillarHeight * 1.15);

      // Curved lateral drifting path (magnetic field stream lines)
      final lateralFactor = math.sin(progress * math.pi);
      final streamSide = (i % 2 == 0 ? 1 : -1);
      final px = streamSide * (math.sin(progress * math.pi * 2.5 + i * 1.2) * (rx * 0.45) + (rx * 0.18 * lateralFactor));

      final pAlpha = (math.sin(progress * math.pi) * 0.95).clamp(0.0, 1.0);
      final pRadius = (1.4 + (1.0 - progress) * 1.2).clamp(0.8, 2.6);

      _particleGlow.color = themeColor.withValues(alpha: 0.75 * pAlpha);
      canvas.drawCircle(Offset(px, py), pRadius * 2.0, _particleGlow);

      _particleCore.color = Colors.white.withValues(alpha: pAlpha);
      canvas.drawCircle(Offset(px, py), pRadius, _particleCore);
    }

    canvas.restore();
  }
}
