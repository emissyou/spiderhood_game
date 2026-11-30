import 'dart:math' as math;
import 'package:flame/components.dart';
import 'package:flutter/material.dart';
import 'package:spideyhood/game/story/underground_harbor_game.dart';

/// Full-world coordinate ruler and grid overlay for Underground Harbor Facility (Part 4).
/// Renders vertical lines with X coordinate numbers every 50px/100px and horizontal lines
/// with Y coordinate numbers across the entire 2172 x 724 facility world space.
/// Also shows highlighted floor levels, ladder lines, and player live coordinates.
class UndergroundCoordinateGrid extends Component with HasGameReference<UndergroundHarborGame> {
  bool isVisible;

  UndergroundCoordinateGrid({this.isVisible = false, int priority = 30}) {
    this.priority = priority;
  }

  static final Paint _majorGridPaint = Paint()
    ..color = const Color(0x6600E5FF) // Bright cyan major line
    ..strokeWidth = 1.0
    ..style = PaintingStyle.stroke;

  static final Paint _minorGridPaint = Paint()
    ..color = const Color(0x2200E5FF) // Subtle cyan minor line
    ..strokeWidth = 0.6
    ..style = PaintingStyle.stroke;

  // Floor Highlight Paints
  static final Paint _floor1Paint = Paint()
    ..color = const Color(0xFFFFD600) // Neon Yellow for Floor 1 Ground (Y = 632)
    ..strokeWidth = 2.4
    ..style = PaintingStyle.stroke;

  static final Paint _floor2Paint = Paint()
    ..color = const Color(0xFFF59E0B) // Amber for Floor 2 Catwalks
    ..strokeWidth = 2.0
    ..style = PaintingStyle.stroke;

  static final Paint _floor3Paint = Paint()
    ..color = const Color(0xFF38BDF8) // Cyan for Floor 3 Catwalks
    ..strokeWidth = 2.0
    ..style = PaintingStyle.stroke;

  static final Paint _ladderPaint = Paint()
    ..color = const Color(0xFFEC4899) // Pink / Magenta for Ladders
    ..strokeWidth = 2.2
    ..style = PaintingStyle.stroke;

  static final Paint _tagBgPaint = Paint()
    ..color = const Color(0xDD0A0F1D) // Dark translucent badge background
    ..style = PaintingStyle.fill;

  static final Paint _tagBorderCyan = Paint()
    ..color = const Color(0xFF00E5FF)
    ..strokeWidth = 1.0
    ..style = PaintingStyle.stroke;

  static final Paint _tagBorderYellow = Paint()
    ..color = const Color(0xFFFFD600)
    ..strokeWidth = 1.0
    ..style = PaintingStyle.stroke;

  static final Paint _tagBorderAmber = Paint()
    ..color = const Color(0xFFF59E0B)
    ..strokeWidth = 1.0
    ..style = PaintingStyle.stroke;

  static final Paint _tagBorderPink = Paint()
    ..color = const Color(0xFFEC4899)
    ..strokeWidth = 1.0
    ..style = PaintingStyle.stroke;

  static final Paint _playerCrosshairPaint = Paint()
    ..color = const Color(0xFFEF4444)
    ..strokeWidth = 1.2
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
    double fontSize = 8.5,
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
    if (!isVisible) return;

    final visibleRect = game.camera.visibleWorldRect;
    final minX = math.max(0.0, visibleRect.left - 40.0);
    final maxX = math.min(UndergroundHarborGame.mapWidth, visibleRect.right + 40.0);
    final minY = math.max(0.0, visibleRect.top - 40.0);
    final maxY = math.min(UndergroundHarborGame.mapHeight, visibleRect.bottom + 40.0);

    // =========================================================================
    // 1. VERTICAL GRID LINES & X COORDINATE LABELS (0 to 2172)
    // =========================================================================
    final startGridX = (minX / 50.0).floor() * 50;
    final endGridX = (maxX / 50.0).ceil() * 50;

    for (int x = startGridX; x <= endGridX; x += 50) {
      if (x < 0 || x > UndergroundHarborGame.mapWidth) continue;

      final isMajor = (x % 100 == 0);
      final linePaint = isMajor ? _majorGridPaint : _minorGridPaint;

      // Vertical line across visible map height
      canvas.drawLine(
        Offset(x.toDouble(), minY),
        Offset(x.toDouble(), maxY),
        linePaint,
      );

      // Minor tick label
      if (!isMajor) {
        _drawBadge(
          canvas,
          cx: x.toDouble(),
          cy: math.min(maxY - 14.0, 642.0),
          text: '$x',
          textColor: const Color(0xFF67E8F9),
          borderPaint: _minorGridPaint,
          fontSize: 7.5,
          padH: 2.0,
          padV: 1.0,
        );
        continue;
      }

      // Major labels (every 100px): repeated at 3 elevations corresponding to the 3 floors
      final labelYLevels = [190.0, 360.0, 520.0, 642.0];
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
      if (y < 0 || y > UndergroundHarborGame.mapHeight) continue;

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
    // 3. KEY FLOOR ELEVATION HIGHLIGHT LINES
    // =========================================================================

    // --- FLOOR 1 GROUND (Y = 672) ---
    const f1Y = UndergroundHarborGame.floor1Y;
    if (f1Y >= minY && f1Y <= maxY) {
      canvas.drawLine(Offset(minX, f1Y), Offset(maxX, f1Y), _floor1Paint);
      final labelX = (minX + 180.0).clamp(minX + 80.0, maxX - 80.0);
      _drawBadge(
        canvas,
        cx: labelX,
        cy: f1Y - 12.0,
        text: 'FLOOR 1 (GROUND): Y = ${f1Y.toStringAsFixed(1)}',
        textColor: const Color(0xFFFFD600),
        borderPaint: _tagBorderYellow,
        fontSize: 9.0,
      );
    }

    // --- FLOOR 2 ELEVATIONS (Y = 458, 511) ---
    const f2LeftY = UndergroundHarborGame.floor2LeftY;
    if (f2LeftY >= minY && f2LeftY <= maxY) {
      canvas.drawLine(Offset(minX, f2LeftY), Offset(maxX, f2LeftY), _floor2Paint);
      _drawBadge(
        canvas,
        cx: (minX + 140.0).clamp(minX + 70.0, maxX - 70.0),
        cy: f2LeftY - 10.0,
        text: 'FLOOR 2 CATWALK: Y = ${f2LeftY.toStringAsFixed(1)}',
        textColor: const Color(0xFFF59E0B),
        borderPaint: _tagBorderAmber,
        fontSize: 8.5,
      );
    }

    const f2BasinY = UndergroundHarborGame.floor2BasinY;
    if (f2BasinY >= minY && f2BasinY <= maxY) {
      canvas.drawLine(Offset(minX, f2BasinY), Offset(maxX, f2BasinY), _floor2Paint);
      _drawBadge(
        canvas,
        cx: (minX + 280.0).clamp(minX + 70.0, maxX - 70.0),
        cy: f2BasinY - 10.0,
        text: 'FLOOR 2 BASIN: Y = ${f2BasinY.toStringAsFixed(1)}',
        textColor: const Color(0xFFF59E0B),
        borderPaint: _tagBorderAmber,
        fontSize: 8.5,
      );
    }

    // --- FLOOR 3 ELEVATIONS (Y = 281, 309, 339, 212) ---
    const f3Start = UndergroundHarborGame.floor3LeftY;
    if (f3Start >= minY && f3Start <= maxY) {
      canvas.drawLine(Offset(minX, f3Start), Offset(maxX, f3Start), _floor3Paint);
      _drawBadge(
        canvas,
        cx: (minX + 160.0).clamp(minX + 80.0, maxX - 80.0),
        cy: f3Start - 10.0,
        text: 'FLOOR 3 START: Y = ${f3Start.toStringAsFixed(1)}',
        textColor: const Color(0xFF38BDF8),
        borderPaint: _tagBorderCyan,
        fontSize: 8.5,
      );
    }

    // =========================================================================
    // 4. LADDER LOCATIONS
    // =========================================================================
    for (int i = 0; i < game.ladders.length; i++) {
      final ladder = game.ladders[i];
      final lx = ladder.position.x;
      if (lx >= minX && lx <= maxX) {
        // Draw ladder vertical guide lines
        canvas.drawLine(Offset(lx, ladder.topFloorY), Offset(lx, ladder.bottomFloorY), _ladderPaint);
        canvas.drawLine(
          Offset(lx + ladder.size.x, ladder.topFloorY),
          Offset(lx + ladder.size.x, ladder.bottomFloorY),
          _ladderPaint,
        );

        _drawBadge(
          canvas,
          cx: lx + (ladder.size.x * 0.5),
          cy: ((ladder.topFloorY + ladder.bottomFloorY) * 0.5),
          text: 'LADDER ${i + 1}\nX: ${lx.toInt()}',
          textColor: const Color(0xFFF472B6),
          borderPaint: _tagBorderPink,
          fontSize: 8.0,
        );
      }
    }

    // =========================================================================
    // 5. LIVE SPIDEY POSITION TRACKER
    // =========================================================================
    final p = game.player;
    final px = p.position.x;
    final py = p.position.y;

    if (px >= minX && px <= maxX && py >= minY && py <= maxY) {
      // Small crosshair at player feet
      canvas.drawLine(Offset(px - 14, py), Offset(px + 14, py), _playerCrosshairPaint);
      canvas.drawLine(Offset(px, py - 14), Offset(px, py + 14), _playerCrosshairPaint);

      // Coordinate badge above player
      _drawBadge(
        canvas,
        cx: px,
        cy: py - 52.0,
        text: 'SPIDEY (X: ${px.toStringAsFixed(1)}, Y: ${py.toStringAsFixed(1)})',
        textColor: const Color(0xFFEF4444),
        borderPaint: _playerCrosshairPaint,
        fontSize: 9.0,
      );
    }
  }
}
