import 'dart:math' as math;
import 'package:flame/components.dart';
import 'package:flutter/material.dart';
import 'package:spideyhood/game/story/harbor_game.dart';

/// Small comic speech bubble floating right above Spidey's head.
/// Guides the player with "Use Skill 1!" after Story 2.1 until Skill 1 is cast.
class SpideySpeechBubble extends PositionComponent with HasGameReference<HarborGame> {
  double _timer = 0.0;

  SpideySpeechBubble({int priority = 35}) {
    this.priority = priority;
    anchor = Anchor.bottomCenter;
  }

  static final Paint _bgPaint = Paint()
    ..color = Colors.white
    ..style = PaintingStyle.fill;

  static final Paint _shadowPaint = Paint()
    ..color = Colors.black.withValues(alpha: 0.35)
    ..style = PaintingStyle.fill;

  static final Paint _borderPaint = Paint()
    ..color = const Color(0xFF0F172A)
    ..style = PaintingStyle.stroke
    ..strokeWidth = 2.0;

  static final Paint _seamPaint = Paint()
    ..color = Colors.white
    ..strokeWidth = 2.5
    ..style = PaintingStyle.stroke;

  static final TextPainter _textPainter = TextPainter(
    text: const TextSpan(
      text: 'Use Skill 1!',
      style: TextStyle(
        color: Color(0xFF0F172A),
        fontSize: 10.0,
        fontWeight: FontWeight.w900,
        fontFamily: 'monospace',
        letterSpacing: 0.5,
      ),
    ),
    textDirection: TextDirection.ltr,
  )..layout();

  @override
  void update(double dt) {
    super.update(dt);
    if (!game.isMovementLockedAwaitingSkill1) return;

    _timer += dt;
    final bob = math.sin(_timer * 4.5) * 2.0;
    // Follow Spidey smoothly floating comfortably higher above his head
    position.setValues(
      game.player.position.x,
      game.player.position.y - game.player.size.y - 50.0 + bob,
    );
  }

  @override
  void render(Canvas canvas) {
    if (!game.isMovementLockedAwaitingSkill1 || !game.player.isVisible) return;
    super.render(canvas);

    const bubbleW = 86.0;
    const bubbleH = 22.0;
    const bubbleR = 6.0;
    const tailH = 6.0;

    // Center of speech bubble box
    const boxRect = Rect.fromLTWH(-bubbleW * 0.5, -bubbleH - tailH, bubbleW, bubbleH);
    final boxRRect = RRect.fromRectAndRadius(boxRect, const Radius.circular(bubbleR));

    // Speech pointer tail towards Spidey's head
    final tailPath = Path()
      ..moveTo(-5.0, -tailH)
      ..lineTo(0.0, 0.0)
      ..lineTo(5.0, -tailH)
      ..close();

    // Combined bubble path (box + tail)
    final bubblePath = Path()
      ..addRRect(boxRRect)
      ..addPath(tailPath, Offset.zero);

    // 1. Drop shadow
    canvas.save();
    canvas.translate(2.0, 2.0);
    canvas.drawPath(bubblePath, _shadowPaint);
    canvas.restore();

    // 2. White comic fill
    canvas.drawPath(bubblePath, _bgPaint);

    // 3. Dark comic border
    canvas.drawPath(bubblePath, _borderPaint);

    // 4. White cover-up for internal line between box and tail
    canvas.drawLine(
      const Offset(-4.0, -tailH),
      const Offset(4.0, -tailH),
      _seamPaint,
    );

    // 5. Speech text centered inside the bubble
    final textX = -(_textPainter.width * 0.5);
    final textY = -tailH - (bubbleH * 0.5) - (_textPainter.height * 0.5);
    _textPainter.paint(canvas, Offset(textX, textY));
  }
}
