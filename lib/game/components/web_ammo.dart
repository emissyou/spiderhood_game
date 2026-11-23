import 'package:flame/collisions.dart';
import 'package:flame/components.dart';
import 'package:flutter/material.dart';

import 'package:spideyhood/game/actors/enemies/big_minion.dart';
import 'package:spideyhood/game/actors/enemies/thug.dart';
import 'package:spideyhood/game/actors/enemies/viper_boss.dart';
import 'package:spideyhood/game/actors/enemies/viper_guard.dart';
import 'package:spideyhood/game/actors/enemies/minion_with_gun.dart';
import 'package:spideyhood/game/components/missile_weapon.dart';
import 'package:spideyhood/game/components/web_mark.dart';

/// Web projectile shot during Spidey's Skill 1 attack.
/// Emerges right from Spidey's outstretched hand and travels rapidly horizontally.
class WebAmmo extends PositionComponent with CollisionCallbacks, HasGameReference {
  final double direction; // +1.0 for right, -1.0 for left
  final double speed;
  final double maxDistance;
  double _distanceTraveled = 0.0;
  bool _hasCollided = false;

  Sprite? _ammoSprite;

  static final Paint _beamPaint = Paint()..color = Colors.white;
  static final Paint _trailPaint = Paint()
    ..color = Colors.white.withValues(alpha: 0.45)
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.0;

  WebAmmo({
    required Vector2 position,
    required this.direction,
    this.speed = 780.0,
    this.maxDistance = 750.0,
  }) : super(
          position: position,
          size: Vector2(78, 22),
          anchor: Anchor.center,
        );

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    add(RectangleHitbox(
      size: Vector2(78, 60),
      position: Vector2(0, 0),
    ));

    // Load web ammo sprite using web swing strand asset
    try {
      _ammoSprite = await Sprite.load('player/web_swing/1.png');
    } catch (_) {
      try {
        _ammoSprite = await Sprite.load('player/skill_1/web_shoot.png');
      } catch (_) {
        _ammoSprite = null;
      }
    }
  }

  @override
  void update(double dt) {
    if (_hasCollided) return;
    super.update(dt);

    final moveDist = speed * dt;
    position.x += direction * moveDist;
    _distanceTraveled += moveDist;

    // Proactive overlap check so fast-moving projectile never tunnels or misses
    if (parent != null) {
      final baseBox = toRect();
      final ammoBox = Rect.fromLTRB(
        baseBox.left - 8.0,
        baseBox.top - 8.0,
        baseBox.right + 8.0,
        baseBox.bottom + 42.0,
      );
      final p = parent!;
      for (final boss in p.children.whereType<ViperBoss>().toList()) {
        if (boss.bossState != BossState.escaped && ammoBox.overlaps(boss.toRect())) {
          _hasCollided = true;
          boss.hitByWeb(direction);
          p.add(WebMark(position: position.clone()));
          removeFromParent();
          return;
        }
      }
      for (final bigMinion in p.children.whereType<BigMinion>().toList()) {
        if (!bigMinion.isDefeated && ammoBox.overlaps(bigMinion.toRect())) {
          _hasCollided = true;
          bigMinion.hitByWeb(3.0);
          p.add(WebMark(position: position.clone()));
          removeFromParent();
          return;
        }
      }
      for (final guard in p.children.whereType<ViperGuard>().toList()) {
        if (!guard.isDefeated && ammoBox.overlaps(guard.toRect())) {
          _hasCollided = true;
          guard.hitByWeb(direction);
          p.add(WebMark(position: position.clone()));
          removeFromParent();
          return;
        }
      }
      for (final gunMinion in p.children.whereType<MinionWithGun>().toList()) {
        if (!gunMinion.isDefeated && ammoBox.overlaps(gunMinion.toRect())) {
          _hasCollided = true;
          gunMinion.hitByWeb(direction);
          p.add(WebMark(position: position.clone()));
          removeFromParent();
          return;
        }
      }
      for (final thug in p.children.whereType<Thug>().toList()) {
        if (!thug.isDefeated && ammoBox.overlaps(thug.toRect())) {
          _hasCollided = true;
          thug.takeDamage(35, direction);
          p.add(WebMark(position: position.clone()));
          removeFromParent();
          return;
        }
      }
    }

    // Despawn if out of range or off-screen
    if (_distanceTraveled >= maxDistance || position.x < -100) {
      _hasCollided = true;
      removeFromParent();
    }
  }

  @override
  void onCollision(Set<Vector2> intersectionPoints, PositionComponent other) {
    super.onCollision(intersectionPoints, other);

    if (other is Thug && !other.isDefeated) {
      other.takeDamage(35, direction);
      parent?.add(WebMark(position: position.clone()));
      removeFromParent();
    } else if (other is ViperBoss && other.bossState != BossState.escaped) {
      other.hitByWeb(direction);
      parent?.add(WebMark(position: position.clone()));
      removeFromParent();
    } else if (other is BigMinion && !other.isDefeated) {
      other.hitByWeb(3.0);
      parent?.add(WebMark(position: position.clone()));
      removeFromParent();
    } else if (other is ViperGuard && !other.isDefeated) {
      other.hitByWeb(direction);
      parent?.add(WebMark(position: position.clone()));
      removeFromParent();
    } else if (other is MissileWeapon && !other.isDestroyed) {
      other.takeDamage(35);
      parent?.add(WebMark(position: position.clone()));
      removeFromParent();
    }
  }

  @override
  void render(Canvas canvas) {
    super.render(canvas);

    canvas.save();
    // Orient towards movement direction
    if (direction < 0) {
      canvas.scale(-1, 1);
    }

    if (_ammoSprite != null) {
      _ammoSprite!.render(
        canvas,
        position: Vector2(-size.x / 2, -size.y / 2),
        size: size,
      );
    } else {
      // Fallback comic web blast graphic
      final beamRect = Rect.fromCenter(
        center: Offset.zero,
        width: size.x,
        height: size.y * 0.45,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(beamRect, const Radius.circular(3)),
        _beamPaint,
      );
    }

    // Subtle comic motion streaks behind the web shot
    canvas.drawLine(
      Offset(-size.x / 2, -size.y * 0.25),
      Offset(-size.x * 0.72, -size.y * 0.25),
      _trailPaint,
    );
    canvas.drawLine(
      Offset(-size.x / 2, size.y * 0.25),
      Offset(-size.x * 0.72, size.y * 0.25),
      _trailPaint,
    );

    canvas.restore();
  }
}
