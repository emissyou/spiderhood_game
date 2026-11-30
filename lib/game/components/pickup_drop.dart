import 'dart:math' as math;
import 'package:flame/collisions.dart';
import 'package:flame/components.dart';
import 'package:flutter/material.dart';
import 'package:spideyhood/game/actors/player/spidey.dart';
import 'package:spideyhood/game/components/cyber_buff_effect.dart';
import 'package:spideyhood/game/components/damage_number.dart';
import 'package:spideyhood/game/config/game_config.dart';
import 'package:spideyhood/game/services/audio_manager.dart';
import 'package:spideyhood/game/story/warehouse_platform.dart';

enum DropType { heal, webFluid, shield, compoundV }

/// Collectible supply drop left behind when syndicate enemies are neutralized.
class PickupDrop extends PositionComponent with CollisionCallbacks, HasGameReference {
  final DropType type;
  final double groundLevel;
  final bool hasInfiniteLife;
  double _lifeTimer = 16.0;
  double _bobTimer = 0.0;
  double _verticalVelocity;
  bool _isGrounded;
  bool _isCollected = false;
  bool isVisible = true;

  Sprite? _sprite;

  PickupDrop({
    required Vector2 position,
    required this.type,
    this.groundLevel = 496.0,
    bool startGrounded = true,
    this.hasInfiniteLife = false,
  })  : _isGrounded = startGrounded,
        _verticalVelocity = startGrounded ? 0.0 : -120.0,
        super(
          position: position,
          size: type == DropType.compoundV ? Vector2(22, 22) : Vector2(20, 26),
          anchor: Anchor.bottomCenter,
        );

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    add(RectangleHitbox());

    final assetPath = switch (type) {
      DropType.heal => 'drop/heal.png',
      DropType.webFluid => 'drop/web-fluid.png',
      DropType.shield => 'drop/shield.png',
      DropType.compoundV => 'drop/compound-v.png',
    };

    try {
      _sprite = await Sprite.load(assetPath);
    } catch (_) {
      _sprite = null;
    }
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (_isCollected) return;

    if (!hasInfiniteLife) {
      _lifeTimer -= dt;
      if (_lifeTimer <= 0) {
        Future.microtask(() {
          if (isMounted) removeFromParent();
        });
        return;
      }
    }

    _bobTimer += dt;

    if (!_isGrounded) {
      _verticalVelocity += GameConfig.gravity.y * dt * 0.7;
      position.y += _verticalVelocity * dt;

      if (position.y >= groundLevel) {
        position.y = groundLevel;
        _verticalVelocity = 0.0;
        _isGrounded = true;
      }
    }
  }

  @override
  void onCollision(Set<Vector2> intersectionPoints, PositionComponent other) {
    super.onCollision(intersectionPoints, other);
    if (_isCollected) return;

    // Settle onto warehouse platforms
    if (other is WarehousePlatform && !_isGrounded && _verticalVelocity >= 0) {
      final platTop = other.position.y;
      if (position.y >= platTop - 4.0 && position.y <= platTop + 18.0) {
        position.y = platTop;
        _verticalVelocity = 0.0;
        _isGrounded = true;
      }
    }

    // Collected by player
    if (other is Spidey) {
      _isCollected = true;
      _applyToPlayer(other);
      Future.microtask(() {
        if (isMounted) removeFromParent();
      });
    }
  }

  void _applyToPlayer(Spidey player) {
    switch (type) {
      case DropType.heal:
        if (!player.allowHealthRegen) return;
        player.health = math.min(player.health + 1.0, player.effectiveMaxHealth.toDouble());
        AudioManager.instance.playPunch();
        parent?.add(
          DamageNumber(
            amount: 1,
            position: position - Vector2(0, size.y + 12.0),
            color: const Color(0xFF10B981),
          ),
        );
        break;
      case DropType.webFluid:
        player.webFluid = math.min(player.webFluid + 5.0, player.effectiveMaxWebFluid.toDouble());
        AudioManager.instance.playWebShoot();
        parent?.add(
          DamageNumber(
            amount: 5,
            position: position - Vector2(0, size.y + 12.0),
            color: const Color(0xFF38BDF8),
          ),
        );
        break;
      case DropType.shield:
        player.shieldTimer = 1.0; // Invulnerable for 1 second!
        AudioManager.instance.playButtonClick();
        parent?.add(
          DamageNumber(
            amount: 0,
            position: position - Vector2(0, size.y + 12.0),
            color: const Color(0xFFFACC15),
          ),
        );
        break;
      case DropType.compoundV:
        player.skill1Cooldown = 0.0;
        player.webFluid = player.effectiveMaxWebFluid.toDouble();
        AudioManager.instance.playSwing();
        parent?.add(
          DamageNumber(
            amount: 10,
            position: position - Vector2(0, size.y + 12.0),
            color: const Color(0xFFA855F7),
          ),
        );
        break;
    }
  }

  @override
  void render(Canvas canvas) {
    if (!isVisible) return;
    super.render(canvas);

    // 1. High-Tech Cyber Buff Effect on Floor / Base (Reference: Image 3)
    // Renders concentric ground cyber rings, rotating tech brackets, ascending vertical light beacon, and spark motes
    final buffColor = switch (type) {
      DropType.heal => const Color(0xFF10B981),
      DropType.webFluid => const Color(0xFF38BDF8),
      DropType.compoundV => const Color(0xFFA855F7),
      DropType.shield => const Color(0xFF00E5FF),
    };
    CyberBuffEffect.render(
      canvas: canvas,
      groundCenter: Offset.zero,
      radius: type == DropType.shield ? 24.0 : 20.0,
      pillarHeight: 48.0,
      timer: _bobTimer,
      themeColor: buffColor,
    );

    // Smooth floating bobbing motion resting cleanly on top of platform surface
    final bobY = (math.sin(_bobTimer * 3.5) * 1.5) - 1.0;
    final center = Offset(0, -size.y * 0.5 + bobY);

    // Glowing Effects & Details for Shield Drop (Applied to all parts)
    if (type == DropType.shield) {
      final pulse = math.sin(_bobTimer * 5.0) * 0.18 + 0.82;

      // 1. Radiant Outer Glow Halo
      final glowPaint = Paint()
        ..color = const Color(0xFFFACC15).withValues(alpha: 0.55 * pulse)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10.0);
      canvas.drawCircle(center, 15.0 * pulse, glowPaint);

      // 2. Rotating Cyber-Tech Diamond Energy Ring
      canvas.save();
      canvas.translate(center.dx, center.dy);
      canvas.rotate(_bobTimer * 1.5);
      final diamondPaint = Paint()
        ..color = const Color(0xFFFDE047).withValues(alpha: 0.75 * pulse)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4;
      const dSize = 15.0;
      final diamondPath = Path()
        ..moveTo(0, -dSize)
        ..lineTo(dSize, 0)
        ..lineTo(0, dSize)
        ..lineTo(-dSize, 0)
        ..close();
      canvas.drawPath(diamondPath, diamondPaint);
      canvas.restore();

      // 3. Orbiting Energy Sparkles
      final sparkPaint = Paint()..color = const Color(0xFFFFFBEB);
      final sparkGlow = Paint()
        ..color = const Color(0xFFFACC15).withValues(alpha: 0.7)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.5);
      for (int i = 0; i < 4; i++) {
        final angle = -_bobTimer * 2.8 + (i * (math.pi * 0.5));
        final dist = 16.5 + math.sin(_bobTimer * 6.0 + i) * 1.5;
        final px = center.dx + math.cos(angle) * dist;
        final py = center.dy + math.sin(angle) * dist;
        canvas.drawCircle(Offset(px, py), 3.0, sparkGlow);
        canvas.drawCircle(Offset(px, py), 1.6, sparkPaint);
      }
    } else {
      // Gentle colored aura for other pickup items
      final auraColor = switch (type) {
        DropType.heal => const Color(0xFF10B981),
        DropType.webFluid => const Color(0xFF38BDF8),
        DropType.compoundV => const Color(0xFFA855F7),
        DropType.shield => const Color(0xFFFACC15),
      };
      final auraPaint = Paint()
        ..color = auraColor.withValues(alpha: 0.35)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6.0);
      canvas.drawCircle(center, 12.0, auraPaint);
    }

    // Render drop sprite cleanly
    if (_sprite != null) {
      _sprite!.render(
        canvas,
        position: Vector2(-size.x * 0.5, -size.y + bobY),
        size: size,
      );
    } else {
      if (type == DropType.shield) {
        // High-detail procedural shield crest fallback
        final w = size.x;
        final h = size.y;
        final top = -size.y + bobY;
        final left = -w * 0.5;

        final shieldPath = Path()
          ..moveTo(left, top + 4)
          ..quadraticBezierTo(0, top, left + w, top + 4)
          ..lineTo(left + w, top + h * 0.55)
          ..quadraticBezierTo(left + w * 0.8, top + h * 0.85, 0, top + h)
          ..quadraticBezierTo(left + w * 0.2, top + h * 0.85, left, top + h * 0.55)
          ..close();

        // Golden gradient body
        final shieldGrad = Paint()
          ..shader = LinearGradient(
            colors: [const Color(0xFFFEF08A), const Color(0xFFEAB308), const Color(0xFFB45309)],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ).createShader(Rect.fromLTWH(left, top, w, h));
        canvas.drawPath(shieldPath, shieldGrad);

        // Bold metallic border
        final shieldBorder = Paint()
          ..color = const Color(0xFFFFFBEB)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6;
        canvas.drawPath(shieldPath, shieldBorder);

        // Inner crest cross / emblem
        final emblemPaint = Paint()
          ..color = Colors.white.withValues(alpha: 0.9)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.0;
        final midY = top + h * 0.42;
        canvas.drawLine(Offset(0, top + 6), Offset(0, top + h * 0.75), emblemPaint);
        canvas.drawLine(Offset(-w * 0.28, midY), Offset(w * 0.28, midY), emblemPaint);
      } else {
        // Fallback rect without circles
        final fbColor = switch (type) {
          DropType.heal => const Color(0xFF10B981),
          DropType.webFluid => const Color(0xFF38BDF8),
          DropType.shield => const Color(0xFFFACC15),
          DropType.compoundV => const Color(0xFFA855F7),
        };
        final fbPaint = Paint()..color = fbColor;
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(-size.x * 0.5, -size.y + bobY, size.x, size.y),
            const Radius.circular(4),
          ),
          fbPaint,
        );
      }
    }

    // Top-right 4-point star sparkle glint on Shield Drop
    if (type == DropType.shield) {
      final starCenter = Offset(center.dx + 7.0, center.dy - 10.0);
      final starGlow = Paint()
        ..color = const Color(0xFFFEF08A).withValues(alpha: 0.85)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.5);
      canvas.drawCircle(starCenter, 3.5, starGlow);

      final starPaint = Paint()
        ..color = Colors.white
        ..strokeWidth = 1.3
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(Offset(starCenter.dx - 4.5, starCenter.dy), Offset(starCenter.dx + 4.5, starCenter.dy), starPaint);
      canvas.drawLine(Offset(starCenter.dx, starCenter.dy - 4.5), Offset(starCenter.dx, starCenter.dy + 4.5), starPaint);
    }
  }
}
