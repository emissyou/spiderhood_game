import 'dart:math' as math;
import 'package:flame/collisions.dart';
import 'package:flame/components.dart';
import 'package:flutter/material.dart';

import 'package:spideyhood/game/actors/player/spidey.dart';
import 'package:spideyhood/game/components/damage_number.dart';
import 'package:spideyhood/game/components/pickup_drop.dart';
import 'package:spideyhood/game/services/audio_manager.dart';
import 'package:spideyhood/game/story/warehouse_platform.dart';

enum BigMinionState { idle, walking, punching, skill, hurt, defeated }

class _BigMinionFrameData {
  final double imgW;
  final double imgH;
  final double centerX;
  final double feetY;
  final double scaleRefH;

  const _BigMinionFrameData({
    required this.imgW,
    required this.imgH,
    required this.centerX,
    required this.feetY,
    required this.scaleRefH,
  });
}

/// Heavy Bruiser Enforcer Minion for Chapter 4 Underground Harbor.
/// Features heavy punch combo, shockwave skill attack, and high resilience.
class BigMinion extends PositionComponent with CollisionCallbacks, HasGameReference {
  // Heavy juggernaut bruiser: 2850 HP in story mode
  static const int maxHp = 2850;
  final int _maxHpOverride;
  int health;
  int get maxHealth => _maxHpOverride > 0 ? _maxHpOverride : maxHp;

  double patrolDirection = -1.0;
  final double patrolSpeed = 60.0;
  final double chaseSpeed = 85.0;
  final double patrolRange;
  final double originX;
  final double groundLevel;
  final double standingOffsetY;
  final VoidCallback? onDefeated;
  bool isAggroEnabled;

  Vector2 velocity = Vector2.zero();
  bool isGrounded = true;
  bool isDefeated = false;
  bool isFrozen = false;
  WarehousePlatform? currentPlatform;

  double _hitCooldownTimer = 0.0;
  double _hurtTimer = 0.0;
  double _attackTimer = 0.0;
  double _attackCooldown = 0.8;
  double _skillCooldown = 1.8;
  double _webSlowTimer = 0.0;
  double _animTimer = 0.0;
  int _animIndex = 0;
  int get animIndex => _animIndex;
  bool _hasSkillLaunched = false;
  bool _hasSkillSlammed = false;
  double _skillSlamTimer = 0.0;
  final math.Random _random = math.Random();

  BigMinionState state = BigMinionState.idle;

  // Sprites
  final List<Sprite> _idleSprites = [];
  final List<Sprite> _walkSprites = [];
  final List<Sprite> _punchSprites = [];
  final List<Sprite> _skillSprites = [];
  Sprite? _defeatedSprite;
  Sprite? _webOverlaySprite;

  static const double _refH = 172.0;

  static const List<_BigMinionFrameData> _idleData = [
    _BigMinionFrameData(imgW: 97, imgH: 172, centerX: 48.0, feetY: 170.0, scaleRefH: _refH),
    _BigMinionFrameData(imgW: 89, imgH: 158, centerX: 44.0, feetY: 156.0, scaleRefH: _refH),
    _BigMinionFrameData(imgW: 89, imgH: 158, centerX: 44.0, feetY: 156.0, scaleRefH: _refH),
  ];

  static const List<_BigMinionFrameData> _walkData = [
    _BigMinionFrameData(imgW: 129, imgH: 172, centerX: 64.0, feetY: 170.0, scaleRefH: _refH),
    _BigMinionFrameData(imgW: 119, imgH: 159, centerX: 59.0, feetY: 157.0, scaleRefH: _refH),
  ];

  static const List<_BigMinionFrameData> _punchData = [
    _BigMinionFrameData(imgW: 121, imgH: 162, centerX: 60.0, feetY: 160.0, scaleRefH: _refH),
    _BigMinionFrameData(imgW: 130, imgH: 162, centerX: 65.0, feetY: 160.0, scaleRefH: _refH),
  ];

  static const List<_BigMinionFrameData> _skillData = [
    _BigMinionFrameData(imgW: 115, imgH: 153, centerX: 57.0, feetY: 151.0, scaleRefH: _refH),
    _BigMinionFrameData(imgW: 119, imgH: 159, centerX: 59.0, feetY: 157.0, scaleRefH: _refH),
    _BigMinionFrameData(imgW: 142, imgH: 190, centerX: 71.0, feetY: 188.0, scaleRefH: _refH),
  ];

  static const _BigMinionFrameData _defeatedData =
      _BigMinionFrameData(imgW: 109, imgH: 145, centerX: 54.0, feetY: 143.0, scaleRefH: _refH);

  // Cached health bar paints
  static final Paint _hpBg = Paint()..color = const Color(0xFF1E1B4B);
  static final Paint _hpBorder = Paint()
    ..color = const Color(0xFFA855F7)
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.2;
  static final Paint _hpFill = Paint()..color = const Color(0xFFC084FC);
  static final Paint _webOverlayPaint = Paint()..color = Colors.white.withValues(alpha: 0.88);

  BigMinion({
    required Vector2 position,
    Vector2? size,
    this.patrolRange = 60.0,
    this.groundLevel = 652.0,
    this.standingOffsetY = 35.0,
    this.isAggroEnabled = true,
    this.onDefeated,
    int? customHp,
  })  : _maxHpOverride = customHp ?? maxHp,
        health = customHp ?? maxHp,
        originX = position.x,
        super(
          position: position,
          size: size ?? Vector2(44, 76),
          anchor: Anchor.bottomCenter,
        );

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    add(RectangleHitbox());

    // 1. Idle frames (1..3)
    _idleSprites.clear();
    for (int i = 1; i <= 3; i++) {
      try {
        final s = await Sprite.load('enemies/big_minion/idle/$i.png');
        _idleSprites.add(s);
      } catch (_) {}
    }

    // 2. Walk frames (1..2)
    _walkSprites.clear();
    for (int i = 1; i <= 2; i++) {
      try {
        final s = await Sprite.load('enemies/big_minion/walk/$i.png');
        _walkSprites.add(s);
      } catch (_) {}
    }

    // 3. Punch frames (1..2)
    _punchSprites.clear();
    for (int i = 1; i <= 2; i++) {
      try {
        final s = await Sprite.load('enemies/big_minion/punch/$i.png');
        _punchSprites.add(s);
      } catch (_) {}
    }

    // 4. Skill frames (1..3)
    _skillSprites.clear();
    for (int i = 1; i <= 3; i++) {
      try {
        final s = await Sprite.load('enemies/big_minion/skill/$i.png');
        _skillSprites.add(s);
      } catch (_) {}
    }

    // 5. Defeated frame
    try {
      _defeatedSprite = await Sprite.load('enemies/big_minion/defeated/1.png');
    } catch (_) {}

    // Web stun overlay
    try {
      _webOverlaySprite = await Sprite.load('player/web_swing/4.png');
    } catch (_) {}
  }

  @override
  void update(double dt) {
    super.update(dt);

    if (isDefeated) {
      if (position.y < (currentPlatform?.position.y ?? (groundLevel + standingOffsetY))) {
        velocity.y += 980.0 * dt;
        position.y += velocity.y * dt;
      }
      return;
    }

    if (isFrozen) {
      velocity.x = 0;
      return;
    }

    if (!isAggroEnabled) {
      velocity.setZero();
      state = BigMinionState.idle;
      _animTimer += dt;
      if (_animTimer >= 0.22) {
        _animTimer = 0;
        _animIndex = (_animIndex + 1) % math.max(1, _idleSprites.length);
      }
      return;
    }

    // Timers
    if (_hitCooldownTimer > 0) _hitCooldownTimer -= dt;
    if (_hurtTimer > 0) {
      _hurtTimer -= dt;
      if (_hurtTimer <= 0 && state == BigMinionState.hurt) {
        state = BigMinionState.walking;
      }
    }
    if (_attackCooldown > 0) _attackCooldown -= dt;
    if (_skillCooldown > 0) _skillCooldown -= dt;
    if (_webSlowTimer > 0) _webSlowTimer = math.max(0.0, _webSlowTimer - dt);

    final speedFactor = _webSlowTimer > 0 ? 0.0 : 1.0;

    // Find Player
    Spidey? targetSpidey;
    if (parent != null) {
      final spideys = parent!.children.whereType<Spidey>();
      if (spideys.isNotEmpty) targetSpidey = spideys.first;
    }

    // AI Behaviors (Hyper-Armor / Poise: Big Minion can still engage Spidey and attack even if taking damage / hurt)
    if (state != BigMinionState.punching &&
        state != BigMinionState.skill) {
      if (targetSpidey != null && !targetSpidey.isDefeated) {
        final dx = targetSpidey.position.x - position.x;
        final dy = (targetSpidey.position.y - position.y).abs();
        final dist = dx.abs();

        // Check if Spidey is on same floor level (within 65px Y)
        if (dy <= 65.0 && dist < 420.0) {
          // Deadzone to prevent glitching / rapid left-right flipping when close
          if (dx.abs() >= 14.0) {
            patrolDirection = dx > 0 ? 1.0 : -1.0;
          }

          if (dist <= 52.0) {
            if (_attackCooldown <= 0) {
              _startPunch(targetSpidey);
            } else {
              // Within melee range but on cooldown: hold ground firmly, do not walk through Spidey
              velocity.x = 0;
              state = BigMinionState.idle;
            }
          } else if (dist <= 110.0 && dist > 50.0 && _skillCooldown <= 0) {
            _startSkill(targetSpidey);
          } else {
            state = BigMinionState.walking;
            velocity.x = patrolDirection * chaseSpeed * speedFactor;
          }
        } else {
          _patrol(speedFactor);
        }
      } else {
        _patrol(speedFactor);
      }
    }

    // Update attack durations
    if (state == BigMinionState.punching) {
      _attackTimer += dt;
      velocity.x = 0;
      if (_attackTimer >= 0.26) {
        state = BigMinionState.idle;
      }
    } else if (state == BigMinionState.skill) {
      _attackTimer += dt;
      final effectiveFloor = (currentPlatform != null ? currentPlatform!.getYAt(position.x) : groundLevel) + standingOffsetY;

      if (_attackTimer < 0.14) {
        // Frame 1: Starting to jump (crouch on ground)
        _animIndex = 0;
        velocity.setZero();
      } else if (!_hasSkillLaunched) {
        // Launch into air
        _hasSkillLaunched = true;
        velocity.y = -380.0; // Upward leap
        velocity.x = patrolDirection * 120.0; // Forward momentum towards Spidey
        isGrounded = false;
        _animIndex = 1; // Frame 2: Already in air
        velocity.y += 1050.0 * dt;
        position += velocity * dt;
      } else if (!_hasSkillSlammed) {
        // Frame 2: Already in air (rising and falling)
        _animIndex = 1;
        velocity.y += 1050.0 * dt;
        position += velocity * dt;

        // Check landing impact on the floor/platform
        if (velocity.y > 0 && position.y >= effectiveFloor) {
          position.y = effectiveFloor;
          velocity.setZero();
          isGrounded = true;
          _hasSkillSlammed = true;
          _skillSlamTimer = 0.0;
          _animIndex = 2; // Frame 3: Smashing it into the ground!
          AudioManager.instance.playPunch();

          final victim = targetSpidey ?? _skillTarget;
          if (victim != null && !victim.isDefeated) {
            final dist = (victim.position.x - position.x).abs();
            final dy = (victim.position.y - position.y).abs();
            if (dist <= 120.0 && dy <= 60.0) {
              victim.takeDamage(25);
              victim.velocity.y = -220.0;
              victim.velocity.x = patrolDirection * 240.0;
              victim.isGrounded = false;
            }
          }
        }
      } else {
        // Frame 3: Smashing it (recovery impact on ground)
        _animIndex = 2;
        velocity.setZero();
        position.y = effectiveFloor;
        isGrounded = true;
        _skillSlamTimer += dt;
        if (_skillSlamTimer >= 0.28 || _attackTimer >= 1.5) {
          state = BigMinionState.idle;
        }
      }
      return;
    }

    // Apply movement
    position.x += velocity.x * dt;

    // Gravity and Ground collision
    final effectiveFloor = (currentPlatform != null ? currentPlatform!.getYAt(position.x) : groundLevel) + standingOffsetY;
    if (position.y < effectiveFloor) {
      velocity.y += 980.0 * dt;
      position.y = math.min(effectiveFloor, position.y + velocity.y * dt);
      if (position.y >= effectiveFloor) {
        position.y = effectiveFloor;
        velocity.y = 0;
        isGrounded = true;
      }
    } else {
      position.y = effectiveFloor;
      velocity.y = 0;
      isGrounded = true;
    }

    // Animation frames
    _animTimer += dt;
    switch (state) {
      case BigMinionState.idle:
        if (_animTimer >= 0.22) {
          _animTimer = 0;
          _animIndex = (_animIndex + 1) % math.max(1, _idleSprites.length);
        }
        break;
      case BigMinionState.walking:
        if (_animTimer >= 0.18) {
          _animTimer = 0;
          _animIndex = (_animIndex + 1) % math.max(1, _walkSprites.length);
        }
        break;
      case BigMinionState.punching:
        final progress = (_attackTimer / 0.26).clamp(0.0, 0.99);
        _animIndex = (progress * _punchSprites.length).floor();
        break;
      case BigMinionState.skill:
        final progress = (_attackTimer / 0.38).clamp(0.0, 0.99);
        _animIndex = (progress * _skillSprites.length).floor();
        break;
      case BigMinionState.hurt:
      case BigMinionState.defeated:
        _animIndex = 0;
        break;
    }
  }

  void _patrol(double speedFactor) {
    state = BigMinionState.walking;
    velocity.x = patrolDirection * patrolSpeed * speedFactor;

    if (position.x > originX + patrolRange) {
      patrolDirection = -1.0;
    } else if (position.x < originX - patrolRange) {
      patrolDirection = 1.0;
    }
  }

  void _startPunch(Spidey target) {
    state = BigMinionState.punching;
    _attackTimer = 0.0;
    _attackCooldown = 0.85 + _random.nextDouble() * 0.25;
    AudioManager.instance.playPunch();

    // Damage Spidey after rapid windup (faster attack speed)
    Future.delayed(const Duration(milliseconds: 130), () {
      if (isMounted && !isDefeated && state == BigMinionState.punching) {
        final dist = (target.position.x - position.x).abs();
        final dy = (target.position.y - position.y).abs();
        if (dist <= 65.0 && dy <= 60.0) {
          target.takeDamage(15);
        }
      }
    });
  }

  Spidey? _skillTarget;

  void startPunch(Spidey target) => _startPunch(target);
  void startSkill(Spidey target) => _startSkill(target);

  void _startSkill(Spidey target) {
    _skillTarget = target;
    patrolDirection = target.position.x >= position.x ? 1.0 : -1.0;
    state = BigMinionState.skill;
    _attackTimer = 0.0;
    _animIndex = 0; // Frame 1: starting to jump (crouch windup)
    _hasSkillLaunched = false;
    _hasSkillSlammed = false;
    _skillSlamTimer = 0.0;
    _skillCooldown = 2.4 + _random.nextDouble() * 0.4;
    velocity.setZero();
  }

  /// Called when player attacks with punch, kick, or web
  void takeDamage(int damage) {
    if (isDefeated) return;
    if (!isAggroEnabled) {
      if (parent != null) {
        parent?.add(
          DamageNumber(
            amount: 0,
            position: position - Vector2(0, size.y + 14.0),
            color: const Color(0xFF38BDF8),
          ),
        );
      }
      return;
    }
    // Juggernaut Armor: 25% damage reduction so Big Minion is significantly tougher than the boss
    final actualDamage = damage >= 1000 ? damage : math.max(1, (damage * 0.75).round());
    health = math.max(0, health - actualDamage);
    _hurtTimer = 0.15;
    // Juggernaut Hyper-Armor (Poise): Ongoing attacks (punch, skill jump/smash) are NEVER interrupted by damage!
    if (state != BigMinionState.punching && state != BigMinionState.skill) {
      state = BigMinionState.hurt;
    }

    // Spawn damage number above head
    if (parent != null) {
      parent?.add(
        DamageNumber(
          amount: actualDamage,
          position: position - Vector2(0, size.y + 14.0),
          color: const Color(0xFFC084FC),
        ),
      );
    }

    if (health <= 0) {
      _die();
    }
  }

  /// Web shot hit immobilizes big minion for duration
  void hitByWeb(double duration) {
    if (isDefeated) return;
    if (!isAggroEnabled) {
      if (parent != null) {
        parent?.add(
          DamageNumber(
            amount: 0,
            position: position - Vector2(0, size.y + 14.0),
            color: const Color(0xFF38BDF8),
          ),
        );
      }
      return;
    }
    _webSlowTimer = duration;
    AudioManager.instance.playWebShoot();
    takeDamage(24);
  }

  void _die() {
    isDefeated = true;
    state = BigMinionState.defeated;
    velocity.x = 0;
    AudioManager.instance.playPunch();

    // Drop pickup: Web Fluid or Shield
    if (parent != null) {
      final roll = _random.nextInt(2);
      final dropType = roll == 0 ? DropType.webFluid : DropType.shield;
      parent?.add(
        PickupDrop(
          position: Vector2(position.x, position.y - 10.0),
          type: dropType,
        ),
      );
    }

    onDefeated?.call();

    // Fade out and remove after 2.5s
    Future.delayed(const Duration(milliseconds: 2500), () {
      if (isMounted) removeFromParent();
    });
  }

  @override
  void render(Canvas canvas) {
    super.render(canvas);

    canvas.save();
    // Offset downwards (+20.0px, moved down around 6px further) so heavy combat boots plant firmly on the floor surface
    canvas.translate(0, 20.0);

    // Flip sprite horizontally when facing left
    final facingRight = patrolDirection > 0;
    if (!facingRight) {
      canvas.scale(-1, 1);
    }

    // Render active sprite
    _BigMinionFrameData data = _idleData[0];
    Sprite? sprite;

    if (state == BigMinionState.defeated && _defeatedSprite != null) {
      data = _defeatedData;
      sprite = _defeatedSprite;
    } else if (state == BigMinionState.punching && _punchSprites.isNotEmpty) {
      final idx = _animIndex.clamp(0, _punchSprites.length - 1);
      data = _punchData[math.min(idx, _punchData.length - 1)];
      sprite = _punchSprites[idx];
    } else if (state == BigMinionState.skill && _skillSprites.isNotEmpty) {
      final idx = _animIndex.clamp(0, _skillSprites.length - 1);
      data = _skillData[math.min(idx, _skillData.length - 1)];
      sprite = _skillSprites[idx];
    } else if (state == BigMinionState.walking && _walkSprites.isNotEmpty) {
      final idx = _animIndex.clamp(0, _walkSprites.length - 1);
      data = _walkData[math.min(idx, _walkData.length - 1)];
      sprite = _walkSprites[idx];
    } else if (_idleSprites.isNotEmpty) {
      final idx = _animIndex.clamp(0, _idleSprites.length - 1);
      data = _idleData[math.min(idx, _idleData.length - 1)];
      sprite = _idleSprites[idx];
    }

    if (sprite != null) {
      final scale = size.y / data.scaleRefH;
      final drawW = data.imgW * scale;
      final drawH = data.imgH * scale;
      final drawX = -data.centerX * scale;
      final drawY = -data.feetY * scale;

      sprite.render(
        canvas,
        position: Vector2(drawX, drawY),
        size: Vector2(drawW, drawH),
      );
    } else {
      // Fallback brute shape
      final paint = Paint()..color = const Color(0xFF6B21A8);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(-size.x * 0.5, -size.y, size.x, size.y),
          const Radius.circular(6),
        ),
        paint,
      );
    }

    // Web stun effect overlay
    if (_webSlowTimer > 0 && _webOverlaySprite != null) {
      _webOverlaySprite!.render(
        canvas,
        position: Vector2(-size.x * 0.55, -size.y * 0.95),
        size: Vector2(size.x * 1.1, size.y * 0.95),
        overridePaint: _webOverlayPaint,
      );
    }

    // Health bar above head
    if (!isDefeated && health < maxHealth) {
      final barW = size.x * 1.25;
      final barH = 5.0;
      final barX = -barW * 0.5;
      final barY = -size.y - 14.0;
      final pct = (health / maxHealth).clamp(0.0, 1.0);

      canvas.drawRect(Rect.fromLTWH(barX, barY, barW, barH), _hpBg);
      canvas.drawRect(Rect.fromLTWH(barX, barY, barW * pct, barH), _hpFill);
      canvas.drawRect(Rect.fromLTWH(barX, barY, barW, barH), _hpBorder);
    }

    canvas.restore();
  }
}
