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

  /// Renders an enhanced, high-impact cybernetic boss buff / rage aura.
  /// Features multi-tier crimson and molten-gold ground rune circles,
  /// surging vertical flame beacon, rising fiery embers, and body backlight surge.
  static void renderBossBuff({
    required Canvas canvas,
    required Offset groundCenter,
    required double bodyHeight,
    required double bodyWidth,
    required double timer,
    Color primaryColor = const Color(0xFFEF4444),
    Color accentColor = const Color(0xFFF59E0B),
  }) {
    canvas.save();
    canvas.translate(groundCenter.dx, groundCenter.dy);

    final pulse = math.sin(timer * 5.5) * 0.15 + 0.85;
    final rx = bodyWidth * 0.90;
    final ry = bodyWidth * 0.30;
    final pillarHeight = bodyHeight * 1.30;

    // =========================================================================
    // 1. BODY BACKLIGHT AURA SURGE (Behind Boss)
    // =========================================================================
    final bodyCenter = Offset(0, -bodyHeight * 0.52);

    // Outer crimson pulse halo
    final bodyAuraGlow = Paint()
      ..color = primaryColor.withValues(alpha: 0.38 * pulse)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 14.0);
    final auraRect = Rect.fromCenter(
      center: bodyCenter,
      width: bodyWidth * 1.70 * pulse,
      height: bodyHeight * 1.22 * pulse,
    );
    canvas.drawOval(auraRect, bodyAuraGlow);

    // Inner molten amber energy core
    final innerAuraGlow = Paint()
      ..color = accentColor.withValues(alpha: 0.40 * pulse)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8.0);
    final innerAuraRect = Rect.fromCenter(
      center: bodyCenter,
      width: bodyWidth * 1.30,
      height: bodyHeight * 1.05,
    );
    canvas.drawOval(innerAuraRect, innerAuraGlow);

    // Crackling lightning ribbons around boss body
    final sparkStroke = Paint()
      ..color = Colors.white.withValues(alpha: 0.85)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..strokeCap = StrokeCap.round;
    for (int i = 0; i < 4; i++) {
      final a = timer * 6.0 + i * (math.pi * 0.5);
      final p1 = Offset(
        bodyCenter.dx + math.cos(a) * (bodyWidth * 0.65),
        bodyCenter.dy + math.sin(a * 1.5) * (bodyHeight * 0.40),
      );
      final p2 = Offset(
        p1.dx + math.sin(timer * 8.0 + i) * 10.0,
        p1.dy - 12.0,
      );
      canvas.drawLine(p1, p2, sparkStroke);
    }

    // =========================================================================
    // 2. CONCENTRIC CYBERNETIC GROUND RUNES (At Boss Feet)
    // =========================================================================
    final groundRect = Rect.fromCenter(center: Offset.zero, width: rx * 2.2, height: ry * 2.2);
    _groundGlow.color = primaryColor.withValues(alpha: 0.45 * pulse);
    canvas.drawOval(groundRect, _groundGlow);

    // Outer rotating rune ring with tech brackets (Amber/Gold)
    final rotOuter = timer * 1.1;
    final outerRect = Rect.fromCenter(center: Offset.zero, width: rx * 2.0, height: ry * 2.0);
    _arcPaint
      ..color = accentColor.withValues(alpha: 0.90)
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.square;

    for (int i = 0; i < 4; i++) {
      final startAngle = rotOuter + i * (math.pi * 0.5) + 0.12;
      const sweepAngle = math.pi * 0.32;
      canvas.drawArc(outerRect, startAngle, sweepAngle, false, _arcPaint);
    }

    // Outer perimeter tech notches
    _solidStroke
      ..color = accentColor.withValues(alpha: 0.75 * pulse)
      ..strokeWidth = 1.6;
    for (int i = 0; i < 8; i++) {
      final angle = rotOuter + i * (math.pi / 4.0);
      final px = math.cos(angle) * (rx * 1.08);
      final py = math.sin(angle) * (ry * 1.08);
      final px2 = math.cos(angle) * (rx * 1.22);
      final py2 = math.sin(angle) * (ry * 1.22);
      canvas.drawLine(Offset(px, py), Offset(px2, py2), _solidStroke);
    }

    // Middle counter-rotating circuit ring (Crimson)
    final rotMid = -timer * 1.4;
    final midRect = Rect.fromCenter(center: Offset.zero, width: rx * 1.45, height: ry * 1.45);
    _arcPaint
      ..color = primaryColor.withValues(alpha: 0.95)
      ..strokeWidth = 2.0;
    for (int i = 0; i < 3; i++) {
      final startAngle = rotMid + i * (math.pi * 2.0 / 3.0) + 0.15;
      const sweepAngle = math.pi * 0.42;
      canvas.drawArc(midRect, startAngle, sweepAngle, false, _arcPaint);
    }

    // Inner bright incandescent core ring (White/Amber)
    final innerRect = Rect.fromCenter(center: Offset.zero, width: rx * 0.85, height: ry * 0.85);
    final coreGlow = Paint()
      ..color = accentColor.withValues(alpha: 0.90 * pulse)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4.0
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5.0);
    canvas.drawOval(innerRect, coreGlow);

    _solidStroke
      ..color = Colors.white
      ..strokeWidth = 2.0;
    canvas.drawOval(innerRect, _solidStroke);

    // =========================================================================
    // 3. ASCENDING VERTICAL LIGHT PILLAR / RAGE STREAM
    // =========================================================================
    final flamePath = Path();
    final halfBaseW = rx * 0.38;
    final flameH = pillarHeight * pulse;

    final wave1 = math.sin(timer * 8.0) * 4.0;
    final wave2 = math.cos(timer * 7.5) * 3.5;

    flamePath.moveTo(-halfBaseW, 0);
    flamePath.cubicTo(
      -halfBaseW * 0.7 + wave1,
      -flameH * 0.35,
      -halfBaseW * 0.35 + wave2,
      -flameH * 0.75,
      0 + wave1 * 0.5,
      -flameH,
    );
    flamePath.cubicTo(
      halfBaseW * 0.35 + wave2,
      -flameH * 0.75,
      halfBaseW * 0.7 + wave1,
      -flameH * 0.35,
      halfBaseW,
      0,
    );
    flamePath.close();

    _flameGlow.color = primaryColor.withValues(alpha: 0.45 * pulse);
    canvas.drawPath(flamePath, _flameGlow);

    final flameShader = LinearGradient(
      begin: Alignment.bottomCenter,
      end: Alignment.topCenter,
      colors: [
        Colors.white.withValues(alpha: 0.95),
        accentColor.withValues(alpha: 0.85),
        primaryColor.withValues(alpha: 0.65),
        Colors.transparent,
      ],
      stops: const [0.0, 0.20, 0.65, 1.0],
    ).createShader(Rect.fromLTWH(-halfBaseW * 1.5, -flameH, halfBaseW * 3.0, flameH));

    _flameCore.shader = flameShader;
    canvas.drawPath(flamePath, _flameCore);

    // =========================================================================
    // 4. RISING FIERY EMBERS & ELECTRICAL SPARK MOTES
    // =========================================================================
    const int particleCount = 14;
    for (int i = 0; i < particleCount; i++) {
      final progress = ((timer * 0.8) + (i / particleCount)) % 1.0;
      final py = -progress * (pillarHeight * 1.15);

      final lateralFactor = math.sin(progress * math.pi);
      final streamSide = (i % 2 == 0 ? 1 : -1);
      final px = streamSide * (math.sin(progress * math.pi * 2.5 + i * 1.2) * (rx * 0.50) + (rx * 0.20 * lateralFactor));

      final pAlpha = (math.sin(progress * math.pi) * 0.95).clamp(0.0, 1.0);
      final pRadius = (1.6 + (1.0 - progress) * 1.4).clamp(0.8, 3.0);

      _particleGlow.color = (i % 2 == 0 ? accentColor : primaryColor).withValues(alpha: 0.85 * pAlpha);
      canvas.drawCircle(Offset(px, py), pRadius * 2.2, _particleGlow);

      _particleCore.color = Colors.white.withValues(alpha: pAlpha);
      canvas.drawCircle(Offset(px, py), pRadius, _particleCore);
    }

    canvas.restore();
  }
}
