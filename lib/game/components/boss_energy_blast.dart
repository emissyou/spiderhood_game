import 'dart:math' as math;
import 'package:flame/collisions.dart';
import 'package:flame/components.dart';
import 'package:flutter/material.dart';

import 'package:spideyhood/game/actors/player/spidey.dart';
import 'package:spideyhood/game/services/audio_manager.dart';
import 'package:spideyhood/game/story/warehouse_platform.dart';

/// Long-distance energy projectile fired by the Enhanced Flying Boss (Reference: Image and attack_effect assets).
class BossEnergyBlast extends PositionComponent with CollisionCallbacks {
  final double direction; // +1.0 for right, -1.0 for left
  final double speed;
  final double maxDistance;
  final Vector2? targetPosition;
  final bool isHeavySkill;
  late final Vector2 _velocityUnit;
  double _distanceTraveled = 0.0;

  Sprite? _blastSprite;
  bool _hasHit = false;
  double _animTimer = 0.0;

  static final Paint _glowPaint = Paint()
    ..color = const Color(0xFFEF4444).withValues(alpha: 0.65)
    ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8.0);
  static final Paint _corePaint = Paint()..color = const Color(0xFFFDE047);

  BossEnergyBlast({
    required Vector2 position,
    this.direction = -1.0,
    this.targetPosition,
    this.speed = 480.0,
    this.maxDistance = 2500.0,
    this.isHeavySkill = false,
  }) : super(
          position: position,
          size: isHeavySkill ? Vector2(48, 28) : Vector2(40, 22),
          anchor: Anchor.center,
          priority: 22,
        ) {
    if (targetPosition != null) {
      final diff = targetPosition! - position;
      _velocityUnit = diff.length > 0 ? diff.normalized() : Vector2(direction, 0.0);
    } else {
      _velocityUnit = Vector2(direction, 0.0);
    }

    angle = math.atan2(_velocityUnit.y, _velocityUnit.x);
  }

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    add(RectangleHitbox());

    try {
      final assetPath = isHeavySkill
          ? 'story/enemy/boss/enchance_boss/skill_2/1.png'
          : 'story/enemy/boss/enchance_boss/attack_effect/1.png';
      _blastSprite = await Sprite.load(assetPath);
    } catch (_) {
      _blastSprite = null;
    }
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (_hasHit) return;

    _animTimer += dt;
    final moveStep = _velocityUnit * (speed * dt);
    position += moveStep;
    _distanceTraveled += moveStep.length;

    if (_distanceTraveled >= maxDistance) {
      removeFromParent();
    }
  }

  @override
  void onCollision(Set<Vector2> intersectionPoints, PositionComponent other) {
    super.onCollision(intersectionPoints, other);
    if (_hasHit) return;

    if (other is Spidey) {
      _hasHit = true;
      other.takeDamage(isHeavySkill ? 28 : 18);
      AudioManager.instance.playPunch();
      removeFromParent();
    } else if (other is WarehousePlatform) {
      // Only destroy if blast has plunged deep into the platform surface, preventing premature floor clipping
      if (position.y >= other.position.y + 12.0) {
        _hasHit = true;
        removeFromParent();
      }
    }
  }

  @override
  void render(Canvas canvas) {
    super.render(canvas);

    final pulse = math.sin(_animTimer * 12.0) * 0.15 + 0.85;

    // Glowing energy trail & aura
    final blastRect = Rect.fromCenter(center: Offset.zero, width: size.x * 1.25, height: size.y * 1.25);
    _glowPaint.color = (isHeavySkill ? const Color(0xFFDC2626) : const Color(0xFFEF4444)).withValues(alpha: 0.60 * pulse);
    canvas.drawOval(blastRect, _glowPaint);

    if (_blastSprite != null) {
      _blastSprite!.render(
        canvas,
        position: Vector2(-size.x * 0.5, -size.y * 0.5),
        size: size,
      );
    } else {
      // Procedural energy blast fallback
      final coreRect = Rect.fromCenter(center: Offset.zero, width: size.x * 0.9, height: size.y * 0.7);
      canvas.drawOval(coreRect, _corePaint);

      final rimPaint = Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0;
      canvas.drawOval(coreRect, rimPaint);
    }
  }
}
