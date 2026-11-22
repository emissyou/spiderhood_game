import 'dart:math' as math;
import 'package:flame/collisions.dart';
import 'package:flame/components.dart';
import 'package:flutter/material.dart';

import 'package:spideyhood/game/actors/enemies/viper_guard.dart';
import 'package:spideyhood/game/actors/player/spidey.dart';
import 'package:spideyhood/game/components/damage_number.dart';
import 'package:spideyhood/game/components/gun_bullet.dart';
import 'package:spideyhood/game/services/audio_manager.dart';
import 'package:spideyhood/game/story/underground_harbor_game.dart';
import 'package:spideyhood/game/story/warehouse_platform.dart';

enum GunMinionState { idle, patrol, aiming, shooting, hurt, defeated }

/// Marksman minion equipped with a firearm, deployed exclusively on the final rooftop
/// of Moonlit Rooftop Cityscape.
class MinionWithGun extends PositionComponent with CollisionCallbacks, HasGameReference {
  static const int maxHp = 72; // 4 punches (18 dmg) to defeat
  int health = maxHp;

  bool isFacingRight = false;
  final double groundLevel;
  final bool isFatalGround;
  final double maxShootingRange;
  final double standingOffsetY;
  final bool shootAcrossArena;
  final VoidCallback? onDefeated;

  WarehousePlatform? currentPlatform;
  Vector2 velocity = Vector2.zero();
  bool isDefeated = false;
  bool isFrozen = false;
  bool isVisible = true;
  GunMinionState state = GunMinionState.idle;
  bool hasPlayerMoved = false;

  final double minPatrolX;
  final double maxPatrolX;
  double patrolDirection = 1.0;
  final double walkSpeed = 55.0;
  final double retreatSpeed = 75.0;
  double _walkAnimTimer = 0.0;

  final double _shootCooldown = 2.4;
  double _shootTimer = 0.0;
  double _aimTimer = 0.0;
  double _hurtTimer = 0.0;
  double _webSlowTimer = 0.0;

  // Sprites
  Sprite? _idleSprite;
  Sprite? _attackSprite;
  final List<Sprite> _walkSprites = [];
  Sprite? _hurtSprite;
  Sprite? _defeatedSprite;
  Sprite? _webOverlaySprite;

  static final Paint _hpBgPaint = Paint()..color = const Color(0xFF0F172A);
  static final Paint _hpBorderPaint = Paint()
    ..color = Colors.white38
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.0;
  static final Paint _hpFillPaint = Paint()..color = const Color(0xFFEF4444);

  final bool hasShield;

  MinionWithGun({
    required Vector2 position,
    required this.groundLevel,
    this.minPatrolX = 2010.0,
    this.maxPatrolX = 2150.0,
    this.maxShootingRange = 580.0,
    this.standingOffsetY = 0.0,
    this.shootAcrossArena = false,
    this.hasShield = true,
    this.onDefeated,
    bool? isFatalGround,
  }) : isFatalGround = isFatalGround ?? (groundLevel > 700.0),
       super(
          position: position,
          size: Vector2(40, 56),
          anchor: Anchor.bottomCenter,
        );

  /// Precise gun barrel tip coordinate from which bullets emerge
  Vector2 get gunBarrelPosition {
    // Barrel is located at ~70.4% character height above the feet, raised upward by 53px
    final barrelY = position.y - (size.y * 0.704) - 53.0;
    // Barrel extends forward horizontally in the direction the minion is facing
    final offsetDir = isFacingRight ? 1.0 : -1.0;
    final barrelX = position.x + (offsetDir * (size.x * 0.65));
    return Vector2(barrelX, barrelY);
  }

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    add(RectangleHitbox(
      position: Vector2(size.x * 0.15, 0),
      size: Vector2(size.x * 0.7, size.y),
    ));

    // Load Minion With Gun sprites
    try {
      _idleSprite = await Sprite.load('enemies/minion_wgun/walk/1.png');
    } catch (_) {}

    try {
      _attackSprite = await Sprite.load('enemies/minion_wgun/attack/1.png');
    } catch (_) {}

    try {
      _walkSprites.add(await Sprite.load('enemies/minion_wgun/walk/1.png'));
      _walkSprites.add(await Sprite.load('enemies/minion_wgun/walk/2.png'));
      _walkSprites.add(await Sprite.load('enemies/minion_wgun/walk/3.png'));
    } catch (_) {}

    try {
      _hurtSprite = await Sprite.load('enemies/minion_wgun/hurt/1.png');
    } catch (_) {}

    try {
      _defeatedSprite = await Sprite.load('enemies/minion_wgun/defeated/1.png');
    } catch (_) {}

    try {
      _webOverlaySprite = await Sprite.load('player/web_swing/1.png');
    } catch (_) {}
  }

  @override
  void update(double dt) {
    super.update(dt);

    if (isDefeated) return;

    if (isFrozen) {
      velocity.setZero();
      state = GunMinionState.idle;
      return;
    }

    // Platform grounding check & alley fall fatal elimination
    if (currentPlatform != null) {
      final platLeft = currentPlatform!.position.x;
      final platRight = platLeft + currentPlatform!.size.x;
      if (position.x < platLeft - 10.0 || position.x > platRight + 10.0) {
        currentPlatform = null;
      } else {
        position.y = currentPlatform!.getYAt(position.x) + standingOffsetY;
        velocity.y = 0;
      }
    }

    if (currentPlatform == null) {
      velocity.y += 980.0 * dt;
      position.y += velocity.y * dt;
      final effectiveGround = groundLevel + standingOffsetY;
      if (position.y >= effectiveGround) {
        position.y = effectiveGround;
        if (isFatalGround) {
          isDefeated = true;
          health = 0;
          onDefeated?.call();
          Future.microtask(() {
            if (isMounted) removeFromParent();
          });
          return;
        } else {
          velocity.y = 0;
        }
      }
    }

    // Web slow / freeze decay
    if (_webSlowTimer > 0) {
      _webSlowTimer -= dt;
      return;
    }

    // Hurt animation decay
    if (state == GunMinionState.hurt) {
      _hurtTimer -= dt;
      if (_hurtTimer <= 0) {
        state = GunMinionState.idle;
      }
      return;
    }

    // Query player for targeting
    final player = parent?.children.whereType<Spidey>().firstOrNull;
    if (player == null || player.isDefeated) {
      state = GunMinionState.idle;
      return;
    }

    final isMultiFloor = (game is UndergroundHarborGame) || (parent?.parent is UndergroundHarborGame);

    // In single-rooftop sniper mode (Part 2), face towards player
    if (!isMultiFloor) {
      isFacingRight = player.position.x > position.x;
    }

    // Detect initial player movement to awaken marksman
    if (!hasPlayerMoved) {
      final moved = (player.position.x - 80.0).abs() > 4.0 ||
          (player.position.y - 414.0).abs() > 6.0 ||
          player.velocity.length > 5.0 ||
          player.state != SpideyState.idle;
      if (moved) {
        hasPlayerMoved = true;
        // The moment player moves, start shooting cooldown
        _shootTimer = _shootCooldown;
      }
    }

    final dx = (player.position.x - position.x).abs();
    final dy = (player.position.y - position.y).abs();

    // Marksman combat engagement range: only shoot when player is within visual shooting range
    // In multi-floor facility (Chapter 4), only engage when player is on the same floor level (dy <= 65)
    final maxAllowedDy = isMultiFloor ? 65.0 : 320.0;

    if (isMultiFloor) {
      // Movement boundaries (within platform edges and patrol bounds)
      final platLeft = currentPlatform != null
          ? math.max(minPatrolX, currentPlatform!.position.x + 14.0)
          : minPatrolX;
      final platRight = currentPlatform != null
          ? math.min(maxPatrolX, currentPlatform!.position.x + currentPlatform!.size.x - 14.0)
          : maxPatrolX;

      if (dy > maxAllowedDy || dx > maxShootingRange) {
        // Player is on another floor or outside range: patrol back and forth
        if (state != GunMinionState.aiming && state != GunMinionState.shooting) {
          position.x += patrolDirection * walkSpeed * dt;
          if (position.x >= platRight) {
            position.x = platRight;
            patrolDirection = -1.0;
          } else if (position.x <= platLeft) {
            position.x = platLeft;
            patrolDirection = 1.0;
          }
          isFacingRight = patrolDirection > 0;
          state = GunMinionState.patrol;
          _walkAnimTimer += dt;
        }
        return;
      }

      // Keep distance: if player gets too close (< 200px), retreat away from player
      if (state != GunMinionState.aiming && state != GunMinionState.shooting) {
        if (dx < 200.0) {
          final retreatDir = player.position.x > position.x ? -1.0 : 1.0;
          final nextX = position.x + (retreatDir * retreatSpeed * dt);
          if (nextX >= platLeft && nextX <= platRight) {
            position.x = nextX;
            isFacingRight = retreatDir > 0; // Faces forward in direction of walking
            state = GunMinionState.patrol;
            _walkAnimTimer += dt;
          } else {
            isFacingRight = player.position.x > position.x;
            state = GunMinionState.idle;
          }
        } else if (dx > 380.0) {
          final approachDir = player.position.x > position.x ? 1.0 : -1.0;
          final nextX = position.x + (approachDir * walkSpeed * dt);
          if (nextX >= platLeft && nextX <= platRight) {
            position.x = nextX;
            isFacingRight = approachDir > 0; // Faces forward in direction of walking
            state = GunMinionState.patrol;
            _walkAnimTimer += dt;
          } else {
            isFacingRight = player.position.x > position.x;
            state = GunMinionState.idle;
          }
        } else {
          // In sweet spot (200..380px): stand ground and face player ready to shoot
          isFacingRight = player.position.x > position.x;
          state = GunMinionState.idle;
        }
      }

      // Shooting logic: always face player when aiming and shooting
      _shootTimer += dt;
      if (state == GunMinionState.idle && _shootTimer >= _shootCooldown) {
        state = GunMinionState.aiming;
        isFacingRight = player.position.x > position.x;
        _aimTimer = 0.35;
      } else if (state == GunMinionState.aiming) {
        isFacingRight = player.position.x > position.x;
        _aimTimer -= dt;
        if (_aimTimer <= 0) {
          _fireBulletAtPlayer(player);
        }
      }
      return;
    }

    // Default single-rooftop behavior (Moonlit Rooftop / Part 2)
    if (!shootAcrossArena && (dx > maxShootingRange || dy > maxAllowedDy)) {
      state = GunMinionState.idle;
      _aimTimer = 0.0;
      return;
    }

    // Only shoot after player initiates movement
    if (hasPlayerMoved) {
      _shootTimer += dt;
      if (state == GunMinionState.idle && _shootTimer >= _shootCooldown) {
        state = GunMinionState.aiming;
        _aimTimer = 0.35; // Slower, readable telegraph to give Spidey time to react
      } else if (state == GunMinionState.aiming) {
        _aimTimer -= dt;
        if (_aimTimer <= 0) {
          _fireBulletAtPlayer(player);
        }
      }
    }
  }

  void _fireBulletAtPlayer(Spidey player) {
    state = GunMinionState.shooting;
    _shootTimer = 0.0;

    // Aim at player's body center (moved up by another 5px)
    final targetCenter = Vector2(
      player.position.x,
      player.position.y - (player.size.y * 0.45) - 35.0,
    );

    // Spawn projectile exactly at the gun barrel tip directed towards player
    final bullet = GunBullet(
      position: gunBarrelPosition,
      targetPosition: targetCenter,
      direction: isFacingRight ? 1.0 : -1.0,
      speed: 520.0,
    );
    Future.microtask(() {
      if (parent != null) {
        parent?.add(bullet);
      }
    });

    // Audio SFX
    try {
      AudioManager.instance.playWebShoot();
    } catch (_) {}

    // Return to idle after short snappy recoil
    Future.delayed(const Duration(milliseconds: 180), () {
      if (!isDefeated && state == GunMinionState.shooting) {
        state = GunMinionState.idle;
      }
    });
  }

  /// Whether the marksman is currently shielded because normal guards are still active
  bool get isShielded {
    if (!hasShield || parent == null) return false;
    return parent!.children.whereType<ViperGuard>().any((g) => !g.isDefeated && !g.isWalkingOut);
  }

  /// Takes combat damage from Spidey punch, kick, or web projectile
  void takeDamage(int amount, [double knockback = 0.0]) {
    if (isDefeated) return;

    // Normal enemies must be defeated first before marksman can take damage
    if (isShielded) {
      AudioManager.instance.playButtonClick();
      final dmgPos = Vector2(position.x, position.y - size.y - 12);
      Future.microtask(() {
        if (parent != null) {
          parent?.add(DamageNumber(
            amount: 0,
            label: 'SHIELDED',
            position: dmgPos,
            color: const Color(0xFF38BDF8),
          ));
        }
      });
      return;
    }

    health = math.max(0, health - amount);

    // Display floating damage number
    final dmgPos = Vector2(position.x, position.y - size.y - 12);
    Future.microtask(() {
      if (parent != null) {
        parent?.add(DamageNumber(amount: amount, position: dmgPos));
      }
    });

    if (health <= 0) {
      isDefeated = true;
      state = GunMinionState.defeated;
      onDefeated?.call();
    } else {
      state = GunMinionState.hurt;
      _hurtTimer = 0.32;
      position.x += knockback * 16.0;
    }
  }

  /// Hits from Spidey's WebAmmo projectile: unable to move for 0.7s
  void hitByWeb(double dir) {
    takeDamage(35, dir);
    _webSlowTimer = 0.7;
  }

  @override
  void render(Canvas canvas) {
    if (!isVisible) return;
    super.render(canvas);

    canvas.save();

    // Flip horizontally when aiming left
    if (!isFacingRight) {
      canvas.scale(-1.0, 1.0);
    }

    bool spriteDrawn = false;

    if (state == GunMinionState.defeated && _defeatedSprite != null) {
      _defeatedSprite!.render(
        canvas,
        position: Vector2(-size.x * 0.5, -size.y * 0.45),
        size: Vector2(size.x * 1.4, size.y * 0.45),
      );
      spriteDrawn = true;
    } else if (state == GunMinionState.hurt && _hurtSprite != null) {
      _hurtSprite!.render(
        canvas,
        position: Vector2(-size.x * 0.5, -size.y),
        size: size,
      );
      spriteDrawn = true;
    } else if ((state == GunMinionState.aiming || state == GunMinionState.shooting) &&
        _attackSprite != null) {
      _attackSprite!.render(
        canvas,
        position: Vector2(-size.x * 0.5, -size.y),
        size: size,
      );
      spriteDrawn = true;
    } else if (state == GunMinionState.patrol && _walkSprites.isNotEmpty) {
      final spriteIndex = (_walkAnimTimer / 0.16).floor() % _walkSprites.length;
      _walkSprites[spriteIndex].render(
        canvas,
        position: Vector2(-size.x * 0.5, -size.y),
        size: size,
      );
      spriteDrawn = true;
    } else if (_idleSprite != null) {
      _idleSprite!.render(
        canvas,
        position: Vector2(-size.x * 0.5, -size.y),
        size: size,
      );
      spriteDrawn = true;
    } else if (_walkSprites.isNotEmpty) {
      _walkSprites.first.render(
        canvas,
        position: Vector2(-size.x * 0.5, -size.y),
        size: size,
      );
      spriteDrawn = true;
    } else if (_attackSprite != null) {
      _attackSprite!.render(
        canvas,
        position: Vector2(-size.x * 0.5, -size.y),
        size: size,
      );
      spriteDrawn = true;
    }

    // Fallback tactical render if running headless
    if (!spriteDrawn) {
      final bodyPaint = Paint()..color = const Color(0xFF1E293B);
      final gunPaint = Paint()..color = const Color(0xFF94A3B8);
      canvas.drawRect(Rect.fromLTWH(-size.x * 0.4, -size.y, size.x * 0.8, size.y), bodyPaint);
      canvas.drawRect(Rect.fromLTWH(0, -size.y * 0.75, size.x * 0.7, 8), gunPaint);
    }

    // Entangled web visual if slowed
    if (_webSlowTimer > 0 && _webOverlaySprite != null) {
      _webOverlaySprite!.render(
        canvas,
        position: Vector2(-15, -size.y * 0.7),
        size: Vector2(30, 24),
      );
    }

    canvas.restore();

    // Protective Cyber Shield bubble when marksman is shielded by active guards
    if (!isDefeated && isShielded) {
      final shieldCenter = Offset(0.0, -size.y * 0.5);
      final shieldRect = Rect.fromCenter(
        center: shieldCenter,
        width: size.x * 1.40,
        height: size.y * 1.18,
      );

      // 1. Radiant Glowing Halo
      final glowPaint = Paint()
        ..color = const Color(0xFF00F0FF).withValues(alpha: 0.40)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8.0);
      canvas.drawOval(shieldRect.inflate(3.5), glowPaint);

      // 2. Cyan Forcefield Fill
      final fillPaint = Paint()
        ..shader = RadialGradient(
          colors: [
            const Color(0xFFBAE6FD).withValues(alpha: 0.35),
            const Color(0xFF00F0FF).withValues(alpha: 0.22),
            const Color(0xFF0284C7).withValues(alpha: 0.45),
          ],
          stops: const [0.0, 0.7, 1.0],
        ).createShader(shieldRect);
      canvas.drawOval(shieldRect, fillPaint);

      // 3. Cyber Shield Grid Details
      final latticePaint = Paint()
        ..color = const Color(0xFFBAE6FD).withValues(alpha: 0.45)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0;
      canvas.drawOval(
        Rect.fromCenter(
          center: shieldCenter,
          width: shieldRect.width * 0.70,
          height: shieldRect.height * 0.70,
        ),
        latticePaint,
      );
      canvas.drawLine(
        Offset(shieldCenter.dx - shieldRect.width * 0.46, shieldCenter.dy),
        Offset(shieldCenter.dx + shieldRect.width * 0.46, shieldCenter.dy),
        latticePaint,
      );

      // 4. Dual Cyan Energy Borders
      final borderPaint = Paint()
        ..color = const Color(0xFF38BDF8).withValues(alpha: 0.95)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0;
      canvas.drawOval(shieldRect, borderPaint);

      final innerRimPaint = Paint()
        ..color = Colors.white.withValues(alpha: 0.8)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0;
      canvas.drawOval(shieldRect.deflate(2.0), innerRimPaint);

      // 5. Specular Glint Arc
      final glintPaint = Paint()
        ..color = Colors.white.withValues(alpha: 0.9)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0
        ..strokeCap = StrokeCap.round;
      canvas.drawArc(
        shieldRect.deflate(3.0),
        math.pi * 1.15,
        math.pi * 0.40,
        false,
        glintPaint,
      );

      // "SHIELDED" tag indicator above head
      const shieldTagW = 46.0;
      const shieldTagH = 10.0;
      final tagY = -size.y - 20.0;
      final tagRect = Rect.fromCenter(
        center: Offset(0.0, tagY),
        width: shieldTagW,
        height: shieldTagH,
      );
      final tagBg = Paint()..color = const Color(0xFF0369A1);
      final tagBorder = Paint()
        ..color = const Color(0xFF38BDF8)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0;
      canvas.drawRRect(RRect.fromRectAndRadius(tagRect, const Radius.circular(3)), tagBg);
      canvas.drawRRect(RRect.fromRectAndRadius(tagRect, const Radius.circular(3)), tagBorder);

      final tp = TextPainter(
        text: const TextSpan(
          text: 'SHIELDED',
          style: TextStyle(
            color: Color(0xFFE0F2FE),
            fontSize: 6.5,
            fontWeight: FontWeight.w900,
            fontFamily: 'monospace',
            letterSpacing: 0.5,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(-(tp.width / 2), tagY - (tp.height / 2)));
    }

    // Red Health Bar above head
    if (!isDefeated) {
      const barW = 28.0;
      const barH = 4.0;
      final barY = -size.y - 8.0;
      final hpRatio = (health / maxHp).clamp(0.0, 1.0);

      final bgRect = Rect.fromCenter(
        center: Offset(0.0, barY),
        width: barW,
        height: barH,
      );
      canvas.drawRRect(RRect.fromRectAndRadius(bgRect, const Radius.circular(2)), _hpBgPaint);
      canvas.drawRRect(RRect.fromRectAndRadius(bgRect, const Radius.circular(2)), _hpBorderPaint);

      final fillW = (barW - 2) * hpRatio;
      if (fillW > 0) {
        final fillRect = Rect.fromLTWH(
          -(barW / 2) + 1,
          barY - (barH / 2) + 1,
          fillW,
          barH - 2,
        );
        canvas.drawRRect(RRect.fromRectAndRadius(fillRect, const Radius.circular(1)), _hpFillPaint);
      }
    }
  }
}
