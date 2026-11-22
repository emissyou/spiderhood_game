import 'package:flame/collisions.dart';
import 'package:flame/components.dart';
import 'package:flutter/material.dart';

/// Interactive ladder in the Underground Harbor connecting vertical floors.
class Ladder extends PositionComponent with CollisionCallbacks {
  final double topFloorY;
  final double bottomFloorY;

  static final Paint _sideRailPaint = Paint()
    ..color = const Color(0xFFF43F5E).withValues(alpha: 0.35)
    ..style = PaintingStyle.stroke
    ..strokeWidth = 2.0;

  static final Paint _rungPaint = Paint()
    ..color = const Color(0xFFFB7185).withValues(alpha: 0.25)
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.5;

  Ladder({
    required Vector2 position,
    required Vector2 size,
    required this.topFloorY,
    required this.bottomFloorY,
  }) : super(
          position: position,
          size: size,
          anchor: Anchor.topLeft,
        );

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    add(RectangleHitbox());
  }

  @override
  void render(Canvas canvas) {
    super.render(canvas);

    // Subtle guide rails matching the map's pink ladder graphics
    canvas.drawLine(Offset(2, 0), Offset(2, size.y), _sideRailPaint);
    canvas.drawLine(Offset(size.x - 2, 0), Offset(size.x - 2, size.y), _sideRailPaint);

    final rungSpacing = 16.0;
    for (double y = rungSpacing; y < size.y; y += rungSpacing) {
      canvas.drawLine(Offset(4, y), Offset(size.x - 4, y), _rungPaint);
    }
  }
}
