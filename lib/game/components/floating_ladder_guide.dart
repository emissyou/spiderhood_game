import 'dart:math' as math;
import 'package:flame/components.dart';
import 'package:flutter/material.dart';

/// Floating animated guide positioned above a ladder.
/// Appears when all enemies on that floor are defeated to guide the player down.
class FloatingLadderGuide extends PositionComponent with HasGameReference {
  String label;
  bool isGuideActive;
  final bool showDownArrow;
  final bool clampToScreen;

  double _timer = 0.0;

  static final Paint _glowPaint = Paint()
    ..color = const Color(0xFFFACC15).withValues(alpha: 0.45)
    ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10.0);

  static final Paint _arrowPaint = Paint()
    ..color = const Color(0xFFFACC15)
    ..style = PaintingStyle.fill;

  static final Paint _arrowBorder = Paint()
    ..color = const Color(0xFF0F172A)
    ..style = PaintingStyle.stroke
    ..strokeWidth = 2.0;

  static final Paint _badgeBg = Paint()..color = const Color(0xFF0F172A).withValues(alpha: 0.90);
  static final Paint _badgeBorder = Paint()
    ..color = const Color(0xFFFACC15)
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.5;

  FloatingLadderGuide({
    required Vector2 position,
    this.label = 'USE LADDER ⬇',
    this.isGuideActive = false,
    this.showDownArrow = true,
    this.clampToScreen = false,
  }) : super(
          position: position,
          size: Vector2(120, 50),
          anchor: Anchor.bottomCenter,
          priority: 50,
        );

  void show([String? newLabel]) {
    if (newLabel != null) label = newLabel;
    isGuideActive = true;
  }

  void hide() {
    isGuideActive = false;
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (!isGuideActive) return;
    _timer += dt;
  }

  @override
  void render(Canvas canvas) {
    if (!isGuideActive) return;

    final bob = math.sin(_timer * 4.5) * 4.0 - 4.0;
    final badgeCenterY = showDownArrow ? -34.0 : -18.0;

    canvas.save();
    canvas.translate(0, bob);

    // 1. Text Badge (Compact for mobile displays)
    final textSpan = TextSpan(
      text: label,
      style: const TextStyle(
        color: Color(0xFFFACC15),
        fontSize: 8.5,
        fontWeight: FontWeight.w900,
        letterSpacing: 0.5,
      ),
    );
    final textPainter = TextPainter(
      text: textSpan,
      textDirection: TextDirection.ltr,
    )..layout();

    final badgeW = textPainter.width + 12.0;
    final badgeH = textPainter.height + 6.0;
    final badgeRect = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset(0, badgeCenterY), width: badgeW, height: badgeH),
      const Radius.circular(4),
    );

    canvas.drawRRect(badgeRect.inflate(3.0), _glowPaint);
    canvas.drawRRect(badgeRect, _badgeBg);
    canvas.drawRRect(badgeRect, _badgeBorder);

    textPainter.paint(
      canvas,
      Offset(-textPainter.width * 0.5, badgeCenterY - textPainter.height * 0.5),
    );

    // 2. Animated Downward Neon Arrow pointing directly into the ladder opening
    // (Only drawn if showDownArrow is true)
    if (showDownArrow) {
      final arrowPath = Path();
      arrowPath.moveTo(0, 0); // tip pointing EXACTLY at ladder target
      arrowPath.lineTo(-9, -12);
      arrowPath.lineTo(-4, -12);
      arrowPath.lineTo(-4, -20);
      arrowPath.lineTo(4, -20);
      arrowPath.lineTo(4, -12);
      arrowPath.lineTo(9, -12);
      arrowPath.close();

      canvas.drawPath(arrowPath, _glowPaint);
      canvas.drawPath(arrowPath, _arrowPaint);
      canvas.drawPath(arrowPath, _arrowBorder);
    }

    canvas.restore();
  }
}
