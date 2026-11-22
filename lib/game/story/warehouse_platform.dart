import 'package:flame/collisions.dart';
import 'package:flame/components.dart';
import 'package:flutter/material.dart';

/// Elevated industrial platform inside the Abandoned Warehouse and Manhattan Harbor.
/// Supports visible debug overlay rendering matching the user's yellow platform markup
/// for both platforms (top horizontal walking surfaces) and walls (vertical container sides).
class WarehousePlatform extends PositionComponent with CollisionCallbacks {
  bool isVisible;
  final bool isSolidWall;
  final bool isElevated;
  final String? label;
  final double? endY;
  final double standingOffsetY;

  bool get isRamp => endY != null && endY != position.y;

  double getYAt(double worldX) {
    if (endY == null || endY == position.y || size.x == 0) {
      return position.y;
    }
    final t = ((worldX - position.x) / size.x).clamp(0.0, 1.0);
    return position.y + (endY! - position.y) * t;
  }

  WarehousePlatform({
    required Vector2 position,
    required Vector2 size,
    this.isVisible = false,
    this.isSolidWall = false,
    this.isElevated = false,
    this.label,
    this.endY,
    this.standingOffsetY = 0.0,
    int? priority,
  }) : super(
          position: position,
          size: size,
          anchor: Anchor.topLeft,
          priority: priority ?? 25,
        );

  static final Paint _surfaceGlowPaint = Paint()
    ..color = const Color(0xFFFFEB3B).withValues(alpha: 0.6)
    ..strokeWidth = 7.0
    ..style = PaintingStyle.stroke;

  static final Paint _surfaceLinePaint = Paint()
    ..color = const Color(0xFFFFEA00)
    ..strokeWidth = 4.0
    ..style = PaintingStyle.stroke;

  static final Paint _wallGlowPaint = Paint()
    ..color = const Color(0xFFFF9100).withValues(alpha: 0.5)
    ..strokeWidth = 6.0
    ..style = PaintingStyle.stroke;

  static final Paint _wallLinePaint = Paint()
    ..color = const Color(0xFFFF9100)
    ..strokeWidth = 3.5
    ..style = PaintingStyle.stroke;

  static final Paint _fillPaint = Paint()
    ..color = const Color(0xFFFFD600).withValues(alpha: 0.20)
    ..style = PaintingStyle.fill;

  static final Paint _borderPaint = Paint()
    ..color = const Color(0xFFFFAB00).withValues(alpha: 0.75)
    ..strokeWidth = 2.0
    ..style = PaintingStyle.stroke;

  static final Map<String, TextPainter> _cachedTextPainters = {};

  TextPainter _getTextPainter(String text, Color color, {double fontSize = 10.0}) {
    final key = '$text-${color.toARGB32()}-$fontSize';
    return _cachedTextPainters.putIfAbsent(
      key,
      () => TextPainter(
        text: TextSpan(
          text: text,
          style: TextStyle(
            color: color,
            fontSize: fontSize,
            fontWeight: FontWeight.bold,
            letterSpacing: 0.5,
            shadows: const [
              Shadow(color: Colors.black, blurRadius: 4, offset: Offset(1, 1)),
              Shadow(color: Colors.black, blurRadius: 4, offset: Offset(-1, -1)),
            ],
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout(),
    );
  }

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    add(RectangleHitbox(collisionType: CollisionType.passive));
  }

  static final Paint _tagBgPaint = Paint()
    ..color = const Color(0xEE0B132B)
    ..style = PaintingStyle.fill;

  static final Paint _tagBorderYellow = Paint()
    ..color = const Color(0xFFFFD600)
    ..strokeWidth = 1.0
    ..style = PaintingStyle.stroke;

  static final Paint _tagBorderOrange = Paint()
    ..color = const Color(0xFFFF9100)
    ..strokeWidth = 1.0
    ..style = PaintingStyle.stroke;

  static final Paint _cornerPaint = Paint()
    ..color = const Color(0xFFFFD600)
    ..strokeWidth = 2.0
    ..style = PaintingStyle.stroke;

  void _paintBadge(
    Canvas canvas, {
    required double cx,
    required double cy,
    required String text,
    required Color textColor,
    required Paint borderPaint,
    double fontSize = 9.0,
  }) {
    final tp = _getTextPainter(text, textColor, fontSize: fontSize);
    final w = tp.width + 6.0;
    final h = tp.height + 4.0;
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
    if (!isVisible) return;

    final rect = Rect.fromLTWH(0, 0, size.x, size.y);

    // 1. Semi-transparent volume box fill
    canvas.drawRect(rect, _fillPaint);
    canvas.drawRect(rect, _borderPaint);

    // 2. Glowing neon yellow line along the top walking surface (PLATFORM or SLOPED RAMP)
    final endDy = isRamp ? (endY! - position.y) : 0.0;
    canvas.drawLine(
      const Offset(0, 0),
      Offset(size.x, endDy),
      _surfaceGlowPaint,
    );
    canvas.drawLine(
      const Offset(0, 0),
      Offset(size.x, endDy),
      _surfaceLinePaint,
    );

    // 3. Glowing neon orange lines along the left and right sides (WALLS)
    final isElevatedContainer = size.y > 20.0 && size.x < 2000.0;
    if (isElevatedContainer) {
      // Left vertical wall
      canvas.drawLine(
        const Offset(0, 0),
        Offset(0, size.y),
        _wallGlowPaint,
      );
      canvas.drawLine(
        const Offset(0, 0),
        Offset(0, size.y),
        _wallLinePaint,
      );

      // Right vertical wall
      canvas.drawLine(
        Offset(size.x, 0),
        Offset(size.x, size.y),
        _wallGlowPaint,
      );
      canvas.drawLine(
        Offset(size.x, 0),
        Offset(size.x, size.y),
        _wallLinePaint,
      );

      // Bottom edge
      canvas.drawLine(
        Offset(0, size.y),
        Offset(size.x, size.y),
        _borderPaint,
      );

      // Corner bracket marks (length 6px)
      const cLen = 6.0;
      // Top-Left
      canvas.drawLine(const Offset(0, 0), const Offset(cLen, 0), _cornerPaint);
      canvas.drawLine(const Offset(0, 0), const Offset(0, cLen), _cornerPaint);
      // Top-Right
      canvas.drawLine(Offset(size.x, 0), Offset(size.x - cLen, 0), _cornerPaint);
      canvas.drawLine(Offset(size.x, 0), Offset(size.x, cLen), _cornerPaint);
      // Bottom-Left
      canvas.drawLine(Offset(0, size.y), Offset(cLen, size.y), _cornerPaint);
      canvas.drawLine(Offset(0, size.y), Offset(0, size.y - cLen), _cornerPaint);
      // Bottom-Right
      canvas.drawLine(Offset(size.x, size.y), Offset(size.x - cLen, size.y), _cornerPaint);
      canvas.drawLine(Offset(size.x, size.y), Offset(size.x, size.y - cLen), _cornerPaint);
    }

    // 4. Debug coordinate labels for platform and walls
    final startX = position.x.round();
    final endX = (position.x + size.x).round();
    final topY = position.y.round();
    final botY = (position.y + size.y).round();
    final w = size.x.round();
    final h = size.y.round();

    final isElevatedPlat = isElevated || size.x < 2000.0;
    if (isElevatedPlat) {
      // Top Surface Tag: exact Start X -> End X, Top Y, Width
      _paintBadge(
        canvas,
        cx: size.x * 0.5,
        cy: -10.0,
        text: label != null
            ? '$label [Y:$topY | X:$startX..$endX]'
            : 'TOP Y: $topY | X: $startX..$endX (W: $w)',
        textColor: const Color(0xFFFFD600),
        borderPaint: _tagBorderYellow,
        fontSize: 8.5,
      );

      // Center Name Tag
      if (label != null && size.y >= 26.0) {
        _paintBadge(
          canvas,
          cx: size.x * 0.5,
          cy: size.y * 0.5,
          text: '$label [W:$w, H:$h]',
          textColor: Colors.white,
          borderPaint: _tagBorderOrange,
          fontSize: 8.0,
        );
      }

      // Left Wall X coordinate
      if (size.y >= 28.0) {
        _paintBadge(
          canvas,
          cx: 16.0,
          cy: size.y * 0.5,
          text: 'X: $startX',
          textColor: const Color(0xFFFF9100),
          borderPaint: _tagBorderOrange,
          fontSize: 8.0,
        );
      }

      // Right Wall X coordinate
      if (size.y >= 28.0 && size.x >= 70.0) {
        _paintBadge(
          canvas,
          cx: size.x - 16.0,
          cy: size.y * 0.5,
          text: 'X: $endX',
          textColor: const Color(0xFFFF9100),
          borderPaint: _tagBorderOrange,
          fontSize: 8.0,
        );
      }

      // Bottom Edge Tag
      if (size.y >= 40.0) {
        _paintBadge(
          canvas,
          cx: size.x * 0.5,
          cy: size.y + 10.0,
          text: 'BOT Y: $botY (H: $h)',
          textColor: const Color(0xFFFFAB00),
          borderPaint: _tagBorderOrange,
          fontSize: 8.0,
        );
      }
    } else if (size.x >= 2000.0) {
      // Ground / waterfront floor labels (repeat every 350px across floor)
      for (double lx = 150.0; lx < size.x; lx += 350.0) {
        _paintBadge(
          canvas,
          cx: lx,
          cy: 16.0,
          text: label ?? 'FLOOR 1 (GROUND) Y: $topY (X: 0..$w)',
          textColor: const Color(0xFFFFD600),
          borderPaint: _tagBorderYellow,
          fontSize: 9.5,
        );
      }
    }
  }
}
