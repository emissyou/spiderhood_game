import 'dart:math' as math;
import 'package:flutter/material.dart';

/// Renders a sci-fi holographic energy shield with an animated hexagonal honeycomb lattice,
/// rotating base projector rings, and vertical energy scanlines (Reference: Image 1).
class HexShieldRenderer {
  // Cached paint objects to avoid allocations per frame
  static final Paint _glowHaloPaint = Paint()..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12.0);
  static final Paint _baseRingGlow = Paint()
    ..style = PaintingStyle.stroke
    ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8.0);
  static final Paint _baseRingCore = Paint()..style = PaintingStyle.stroke;
  static final Paint _arcPaint = Paint()..style = PaintingStyle.stroke;
  static final Paint _hexFillPaint = Paint()..style = PaintingStyle.fill;
  static final Paint _hexStrokePaint = Paint()..style = PaintingStyle.stroke;
  static final Paint _scanlinePaint = Paint()..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6.0);

  /// Renders a 3D isometric sci-fi hexagonal dome shield resting on the ground/platform.
  ///
  /// [baseCenter] is the center point of the ground ellipse.
  /// [width] is the full horizontal width of the dome base.
  /// [height] is the vertical height from ground to the top of the dome.
  /// [animTime] is the running elapsed seconds for continuous animations.
  /// [primaryColor] is the neon hue (defaults to electric cyan `0xFF00E5FF`).
  static void renderDome({
    required Canvas canvas,
    required Offset baseCenter,
    required double width,
    required double height,
    required double animTime,
    Color primaryColor = const Color(0xFF00E5FF),
  }) {
    canvas.save();
    canvas.translate(baseCenter.dx, baseCenter.dy);

    final pulse = math.sin(animTime * 3.5) * 0.12 + 0.88;
    final rx = width * 0.52;
    final ry = width * 0.20; // Elliptical ground perspective

    // =========================================================================
    // 1. PROJECTOR BASE RINGS ON GROUND (Concentric glowing circular base)
    // =========================================================================
    final baseRect = Rect.fromCenter(center: Offset.zero, width: rx * 2.0, height: ry * 2.0);

    // 1a. Ambient floor glow halo
    _glowHaloPaint.color = primaryColor.withValues(alpha: 0.35 * pulse);
    canvas.drawOval(baseRect.inflate(6.0), _glowHaloPaint);

    // 1b. Inner solid glowing base ring
    _baseRingGlow
      ..color = primaryColor.withValues(alpha: 0.70 * pulse)
      ..strokeWidth = 6.0;
    canvas.drawOval(baseRect, _baseRingGlow);

    _baseRingCore
      ..color = Colors.white.withValues(alpha: 0.90)
      ..strokeWidth = 2.2;
    canvas.drawOval(baseRect, _baseRingCore);

    // 1c. Concentric outer segmented rotating arcs (Broken tech ring from Image 1)
    final outerRect = Rect.fromCenter(center: Offset.zero, width: rx * 2.28, height: ry * 2.28);
    _arcPaint
      ..color = primaryColor.withValues(alpha: 0.85)
      ..strokeWidth = 2.6
      ..strokeCap = StrokeCap.round;

    final baseRotation1 = animTime * 0.9;
    for (int i = 0; i < 4; i++) {
      final startAngle = baseRotation1 + i * (math.pi * 0.5) + 0.15;
      const sweepAngle = math.pi * 0.35;
      canvas.drawArc(outerRect, startAngle, sweepAngle, false, _arcPaint);
    }

    // Outer thin tick ring
    final tickRect = Rect.fromCenter(center: Offset.zero, width: rx * 2.50, height: ry * 2.50);
    final baseRotation2 = -animTime * 0.6;
    _arcPaint
      ..color = primaryColor.withValues(alpha: 0.45)
      ..strokeWidth = 1.4;
    for (int i = 0; i < 6; i++) {
      final startAngle = baseRotation2 + i * (math.pi / 3.0) + 0.1;
      const sweepAngle = math.pi / 6.0;
      canvas.drawArc(tickRect, startAngle, sweepAngle, false, _arcPaint);
    }

    // =========================================================================
    // 2. DOME SILHOUETTE & AMBIENT ENERGY GRADIENT
    // =========================================================================
    final domePath = Path()
      ..moveTo(-rx, 0)
      // Left dome curve up to apex
      ..cubicTo(-rx * 0.95, -height * 0.65, -rx * 0.45, -height, 0, -height)
      // Right dome curve down to ground
      ..cubicTo(rx * 0.45, -height, rx * 0.95, -height * 0.65, rx, 0)
      // Bottom front rim curve
      ..arcTo(baseRect, 0, math.pi, true)
      ..close();

    // 2a. Soft interior forcefield glow
    final domeGrad = RadialGradient(
      center: const Alignment(0, -0.2),
      radius: 0.9,
      colors: [
        primaryColor.withValues(alpha: 0.18 * pulse),
        primaryColor.withValues(alpha: 0.32 * pulse),
        primaryColor.withValues(alpha: 0.08 * pulse),
      ],
      stops: const [0.0, 0.65, 1.0],
    ).createShader(Rect.fromLTWH(-rx, -height, rx * 2, height + ry));
    final domeFill = Paint()..shader = domeGrad;
    canvas.drawPath(domePath, domeFill);

    // 2b. Outer rim bloom stroke
    final rimPaint = Paint()
      ..color = primaryColor.withValues(alpha: 0.75 * pulse)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3.5);
    canvas.drawPath(domePath, rimPaint);

    final rimCore = Paint()
      ..color = Colors.white.withValues(alpha: 0.85)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    canvas.drawPath(domePath, rimCore);

    // =========================================================================
    // 3. HEXAGONAL HONEYCOMB LATTICE (Geodesic Dome Grid)
    // =========================================================================
    // Generate curved hexagonal cells mapped over the dome surface
    final scanlineY = -height * (0.5 + 0.42 * math.sin(animTime * 2.2));

    // Rows from ground to dome cap
    const int numRows = 5;
    for (int r = 0; r < numRows; r++) {
      final v = (r + 0.5) / numRows; // 0.1 .. 0.9 from ground to top
      final rowY = -height * math.sin(v * math.pi * 0.5);
      final rowWidthFactor = math.cos(v * math.pi * 0.5);

      final rowRx = rx * (rowWidthFactor * 0.92);
      final numCols = (6 * rowWidthFactor).round().clamp(3, 7);

      for (int c = 0; c < numCols; c++) {
        final u = (c + 0.5) / numCols;
        final latAngle = (u - 0.5) * math.pi * 0.85; // Curvature across dome width
        final cellX = math.sin(latAngle) * rowRx;
        final cellY = rowY + math.cos(latAngle) * (ry * 0.4 * (1.0 - v * 0.6));

        // Hexagon cell radii with 3D spherical compression toward edges
        final hexRadiusX = (width * 0.075) * math.cos(latAngle).clamp(0.45, 1.0);
        final hexRadiusY = (height * 0.09) * (0.85 + 0.15 * math.sin(v * math.pi));

        // Shimmer and scanline proximity
        final distToScan = (cellY - scanlineY).abs();
        final scanGlow = (1.0 - (distToScan / 26.0)).clamp(0.0, 1.0);
        final cellShimmer = math.sin(animTime * 4.0 + r * 1.5 + c * 2.1) * 0.15 + 0.85;

        // Path for regular 6-sided hexagon
        final hexPath = Path();
        for (int i = 0; i < 6; i++) {
          final angle = i * (math.pi / 3.0) + (math.pi / 6.0);
          final px = cellX + hexRadiusX * math.cos(angle);
          final py = cellY + hexRadiusY * math.sin(angle);
          if (i == 0) {
            hexPath.moveTo(px, py);
          } else {
            hexPath.lineTo(px, py);
          }
        }
        hexPath.close();

        // 3a. Hexagon cell translucent fill
        final fillAlpha = (0.12 * cellShimmer + 0.35 * scanGlow).clamp(0.08, 0.65);
        _hexFillPaint.color = Color.lerp(
          primaryColor.withValues(alpha: fillAlpha),
          Colors.white.withValues(alpha: fillAlpha * 0.8),
          scanGlow * 0.6,
        )!;
        canvas.drawPath(hexPath, _hexFillPaint);

        // 3b. Hexagon glowing neon outline
        final strokeAlpha = (0.65 * cellShimmer + 0.35 * scanGlow).clamp(0.50, 1.0);
        _hexStrokePaint
          ..color = Color.lerp(
            primaryColor.withValues(alpha: strokeAlpha),
            Colors.white,
            scanGlow * 0.7,
          )!
          ..strokeWidth = 1.3 + scanGlow * 1.0;
        canvas.drawPath(hexPath, _hexStrokePaint);
      }
    }

    // =========================================================================
    // 4. VERTICAL HOLOGRAPHIC SCANLINE WAVE (Energy Sweep)
    // =========================================================================
    final scanWidth = rx * math.cos((-scanlineY / height).clamp(0.0, 1.0) * math.pi * 0.5) * 1.8;
    final scanRect = Rect.fromCenter(
      center: Offset(0, scanlineY),
      width: scanWidth,
      height: 10.0,
    );

    _scanlinePaint.color = Colors.white.withValues(alpha: 0.35);
    canvas.drawOval(scanRect, _scanlinePaint);

    final scanCore = Paint()
      ..color = primaryColor.withValues(alpha: 0.80)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8;
    canvas.drawOval(scanRect, scanCore);

    // Apex energy node sparkle at the top of the dome
    final apexCenter = Offset(0, -height);
    final apexGlow = Paint()
      ..color = primaryColor.withValues(alpha: 0.75 * pulse)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5.0);
    canvas.drawCircle(apexCenter, 6.0 * pulse, apexGlow);
    canvas.drawCircle(apexCenter, 2.5, Paint()..color = Colors.white);

    canvas.restore();
  }

  /// Renders a full spherical/elliptical hexagonal forcefield bubble around a floating or moving entity (e.g. Spidey).
  static void renderBubble({
    required Canvas canvas,
    required Offset center,
    required double width,
    required double height,
    required double animTime,
    Color primaryColor = const Color(0xFF00E5FF),
  }) {
    canvas.save();
    canvas.translate(center.dx, center.dy);

    final pulse = math.sin(animTime * 4.0) * 0.12 + 0.88;
    final rx = width * 0.5;
    final ry = height * 0.5;
    final bubbleRect = Rect.fromCenter(center: Offset.zero, width: width, height: height);

    // 1. Ambient outer glow halo
    _glowHaloPaint.color = primaryColor.withValues(alpha: 0.38 * pulse);
    canvas.drawOval(bubbleRect.inflate(6.0), _glowHaloPaint);

    // 2. Translucent forcefield body
    final fillGrad = RadialGradient(
      colors: [
        primaryColor.withValues(alpha: 0.10 * pulse),
        primaryColor.withValues(alpha: 0.28 * pulse),
        primaryColor.withValues(alpha: 0.06 * pulse),
      ],
      stops: const [0.0, 0.7, 1.0],
    ).createShader(bubbleRect);
    canvas.drawOval(bubbleRect, Paint()..shader = fillGrad);

    // 3. Dual glowing rims
    final borderPaint = Paint()
      ..color = primaryColor.withValues(alpha: 0.85 * pulse)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;
    canvas.drawOval(bubbleRect, borderPaint);

    final innerRim = Paint()
      ..color = Colors.white.withValues(alpha: 0.70)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;
    canvas.drawOval(bubbleRect.deflate(2.0), innerRim);

    // 4. Hexagonal Lattice mapped on bubble
    const int rows = 4;
    for (int r = 0; r < rows; r++) {
      final v = (r + 0.5) / rows;
      final angleY = (v - 0.5) * math.pi * 0.75;
      final rowY = math.sin(angleY) * ry;
      final rowRx = rx * math.cos(angleY);

      const int cols = 5;
      for (int c = 0; c < cols; c++) {
        final u = (c + 0.5) / cols;
        final angleX = (u - 0.5) * math.pi * 0.85;
        final cellX = math.sin(angleX) * rowRx;
        final cellY = rowY + math.cos(angleX) * (ry * 0.15);

        final hx = (width * 0.08) * math.cos(angleX).clamp(0.4, 1.0);
        final hy = (height * 0.10);

        final cellShimmer = math.sin(animTime * 4.5 + r * 1.8 + c * 2.2) * 0.18 + 0.82;

        final hexPath = Path();
        for (int i = 0; i < 6; i++) {
          final a = i * (math.pi / 3.0) + (math.pi / 6.0);
          final px = cellX + hx * math.cos(a);
          final py = cellY + hy * math.sin(a);
          if (i == 0) {
            hexPath.moveTo(px, py);
          } else {
            hexPath.lineTo(px, py);
          }
        }
        hexPath.close();

        _hexFillPaint.color = primaryColor.withValues(alpha: 0.10 * cellShimmer);
        canvas.drawPath(hexPath, _hexFillPaint);

        _hexStrokePaint
          ..color = primaryColor.withValues(alpha: 0.65 * cellShimmer)
          ..strokeWidth = 1.2;
        canvas.drawPath(hexPath, _hexStrokePaint);
      }
    }

    // 5. Orbiting energy sparks & tech rings
    final orbitRect = Rect.fromCenter(center: Offset.zero, width: width * 1.15, height: height * 0.55);
    final orbitAngle = animTime * 2.0;
    _arcPaint
      ..color = primaryColor.withValues(alpha: 0.85)
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(orbitRect, orbitAngle, math.pi * 0.5, false, _arcPaint);
    canvas.drawArc(orbitRect, orbitAngle + math.pi, math.pi * 0.5, false, _arcPaint);

    canvas.restore();
  }
}
