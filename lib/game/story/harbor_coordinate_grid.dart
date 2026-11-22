import 'dart:math' as math;
import 'package:flame/components.dart';
import 'package:flutter/material.dart';
import 'package:spideyhood/game/story/harbor_game.dart';

/// Full-world coordinate ruler and grid overlay for Manhattan Harbor (Part 3).
/// Renders vertical lines with X coordinate numbers every 50px/100px and horizontal lines
/// with Y coordinate numbers across the entire 2172 x 724 world space.
class HarborCoordinateGrid extends Component with HasGameReference<HarborGame> {
  HarborCoordinateGrid({int priority = 20}) {
    this.priority = priority;
  }

  static final Paint _majorGridPaint = Paint()
    ..color = const Color(0x6600E5FF) // Semi-transparent bright cyan
    ..strokeWidth = 1.2
    ..style = PaintingStyle.stroke;

  static final Paint _minorGridPaint = Paint()
    ..color = const Color(0x2800E5FF) // Very subtle cyan
    ..strokeWidth = 0.8
    ..style = PaintingStyle.stroke;

  static final Paint _groundPaint = Paint()
    ..color = const Color(0xFFFFD600) // Neon Yellow for Dock Floor Y = 580
    ..strokeWidth = 2.5
    ..style = PaintingStyle.stroke;

  static final Paint _layer1Paint = Paint()
    ..color = const Color(0xFFFF9100) // Neon Orange for Layer 1 Y = 518
    ..strokeWidth = 2.0
    ..style = PaintingStyle.stroke;

  static final Paint _layer2Paint = Paint()
    ..color = const Color(0xFF00E676) // Bright Green for Layer 2 Y = 471
    ..strokeWidth = 2.0
    ..style = PaintingStyle.stroke;

  static final Paint _tagBgPaint = Paint()
    ..color = const Color(0xDD0A0F1D) // Dark translucent background for badges
    ..style = PaintingStyle.fill;

  static final Paint _tagBorderCyan = Paint()
    ..color = const Color(0xFF00E5FF)
    ..strokeWidth = 1.0
    ..style = PaintingStyle.stroke;

  static final Paint _tagBorderYellow = Paint()
    ..color = const Color(0xFFFFD600)
    ..strokeWidth = 1.0
    ..style = PaintingStyle.stroke;

  static final Paint _tagBorderOrange = Paint()
    ..color = const Color(0xFFFF9100)
    ..strokeWidth = 1.0
    ..style = PaintingStyle.stroke;

  static final Paint _tagBorderGreen = Paint()
    ..color = const Color(0xFF00E676)
    ..strokeWidth = 1.0
    ..style = PaintingStyle.stroke;

  static final Map<String, TextPainter> _textCache = {};

  TextPainter _getText(String text, Color color, {double fontSize = 9.0, bool bold = true}) {
    final key = '$text-${color.toARGB32()}-$fontSize-$bold';
    return _textCache.putIfAbsent(
      key,
      () => TextPainter(
        text: TextSpan(
          text: text,
          style: TextStyle(
            color: color,
            fontSize: fontSize,
            fontWeight: bold ? FontWeight.w900 : FontWeight.bold,
            fontFamily: 'monospace',
            letterSpacing: 0.2,
            shadows: const [
              Shadow(color: Colors.black, blurRadius: 2, offset: Offset(1, 1)),
            ],
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout(),
    );
  }

  void _drawBadge(
    Canvas canvas, {
    required double cx,
    required double cy,
    required String text,
    required Color textColor,
    required Paint borderPaint,
    double fontSize = 9.0,
    double padH = 4.0,
    double padV = 2.0,
  }) {
    final tp = _getText(text, textColor, fontSize: fontSize);
    final w = tp.width + (padH * 2);
    final h = tp.height + (padV * 2);
    final rrect = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset(cx, cy), width: w, height: h),
      const Radius.circular(3.0),
    );
    canvas.drawRRect(rrect, _tagBgPaint);
    canvas.drawRRect(rrect, borderPaint);
    tp.paint(canvas, Offset(cx - (tp.width * 0.5), cy - (tp.height * 0.5)));
  }

  @override
  void render(Canvas canvas) {
    super.render(canvas);

    final visibleRect = game.camera.visibleWorldRect;
    final minX = math.max(0.0, visibleRect.left - 40.0);
    final maxX = math.min(HarborGame.mapWidth, visibleRect.right + 40.0);
    final minY = math.max(0.0, visibleRect.top - 40.0);
    final maxY = math.min(HarborGame.mapHeight, visibleRect.bottom + 40.0);

    // =========================================================================
    // 1. VERTICAL GRID LINES & X COORDINATE LABELS (0 to 2172)
    // =========================================================================
    final startGridX = (minX / 50.0).floor() * 50;
    final endGridX = (maxX / 50.0).ceil() * 50;

    for (int x = startGridX; x <= endGridX; x += 50) {
      if (x < 0 || x > HarborGame.mapWidth) continue;

      final isMajor = (x % 100 == 0);
      final linePaint = isMajor ? _majorGridPaint : _minorGridPaint;

      // Vertical line across visible map height
      canvas.drawLine(
        Offset(x.toDouble(), minY),
        Offset(x.toDouble(), maxY),
        linePaint,
      );

      // Minor tick marks every 50px
      if (!isMajor) {
        // Subtle tick label near dock level
        _drawBadge(
          canvas,
          cx: x.toDouble(),
          cy: 595.0,
          text: '$x',
          textColor: const Color(0xFF67E8F9),
          borderPaint: _minorGridPaint,
          fontSize: 7.5,
          padH: 2.0,
          padV: 1.0,
        );
        continue;
      }

      // Major labels (every 100px): repeated at multiple elevations so they stay visible
      // in any camera view (roofs, dock floor, water, top crane area)
      final labelYLevels = [120.0, 360.0, 440.0, 560.0, 680.0];
      for (final yLevel in labelYLevels) {
        if (yLevel >= minY + 15.0 && yLevel <= maxY - 15.0) {
          _drawBadge(
            canvas,
            cx: x.toDouble(),
            cy: yLevel,
            text: 'X: $x',
            textColor: const Color(0xFF00E5FF),
            borderPaint: _tagBorderCyan,
            fontSize: 8.5,
          );
        }
      }
    }

    // =========================================================================
    // 2. HORIZONTAL GRID LINES & Y COORDINATE LABELS (0 to 724)
    // =========================================================================
    final startGridY = (minY / 50.0).floor() * 50;
    final endGridY = (maxY / 50.0).ceil() * 50;

    for (int y = startGridY; y <= endGridY; y += 50) {
      if (y < 0 || y > HarborGame.mapHeight) continue;

      // Skip the exact key platform heights which get prominent colored lines below
      if ((y - 471).abs() < 10 || (y - 518).abs() < 10 || (y - 580).abs() < 10) {
        continue;
      }

      canvas.drawLine(
        Offset(minX, y.toDouble()),
        Offset(maxX, y.toDouble()),
        _minorGridPaint,
      );

      // Label at left and right of camera view
      final labelX1 = math.max(minX + 35.0, (minX / 100.0).ceil() * 100.0);
      _drawBadge(
        canvas,
        cx: labelX1,
        cy: y.toDouble(),
        text: 'Y: $y',
        textColor: const Color(0xFF94A3B8),
        borderPaint: _minorGridPaint,
        fontSize: 8.0,
      );
    }

    // =========================================================================
    // 3. KEY HARBOR PLATFORM ELEVATION LINES (Y = 471, Y = 518, Y = 580)
    // =========================================================================

    // --- LEVEL 1: DOCK GROUND FLOOR (Y = 580.0) ---
    const dockY = HarborGame.dockGroundLevel; // 580.0
    if (dockY >= minY && dockY <= maxY) {
      canvas.drawLine(Offset(minX, dockY), Offset(maxX, dockY), _groundPaint);

      // Repeat labels across visible area
      final startLabelX = (minX / 300.0).floor() * 300.0 + 150.0;
      for (double lx = startLabelX; lx <= maxX; lx += 300.0) {
        if (lx >= minX + 50.0 && lx <= maxX - 50.0) {
          _drawBadge(
            canvas,
            cx: lx,
            cy: dockY - 12.0,
            text: '▼ DOCK FLOOR: Y = 580 ▼',
            textColor: const Color(0xFFFFD600),
            borderPaint: _tagBorderYellow,
            fontSize: 9.0,
          );
        }
      }
    }

    // --- LEVEL 2: CONTAINER LAYER 1 SURFACE (Y = 518.0) ---
    const layer1Y = 518.0;
    if (layer1Y >= minY && layer1Y <= maxY) {
      canvas.drawLine(Offset(minX, layer1Y), Offset(maxX, layer1Y), _layer1Paint);

      final startLabelX = (minX / 300.0).floor() * 300.0 + 200.0;
      for (double lx = startLabelX; lx <= maxX; lx += 300.0) {
        if (lx >= minX + 50.0 && lx <= maxX - 50.0) {
          _drawBadge(
            canvas,
            cx: lx,
            cy: layer1Y - 12.0,
            text: '▼ LAYER 1 ROOF: Y = 518 ▼',
            textColor: const Color(0xFFFF9100),
            borderPaint: _tagBorderOrange,
            fontSize: 9.0,
          );
        }
      }
    }

    // --- LEVEL 3: CONTAINER LAYER 2 HIGHEST SURFACE (Y = 471.0) ---
    const layer2Y = 471.0;
    if (layer2Y >= minY && layer2Y <= maxY) {
      canvas.drawLine(Offset(minX, layer2Y), Offset(maxX, layer2Y), _layer2Paint);

      final startLabelX = (minX / 300.0).floor() * 300.0 + 100.0;
      for (double lx = startLabelX; lx <= maxX; lx += 300.0) {
        if (lx >= minX + 50.0 && lx <= maxX - 50.0) {
          _drawBadge(
            canvas,
            cx: lx,
            cy: layer2Y - 12.0,
            text: '★ HIGHEST PLATFORM LAYER 2: Y = 471 ★',
            textColor: const Color(0xFF00E676),
            borderPaint: _tagBorderGreen,
            fontSize: 9.0,
          );
        }
      }
    }
  }
}
