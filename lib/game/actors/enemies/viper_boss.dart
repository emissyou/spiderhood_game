import 'dart:math' as math;
import 'package:flame/collisions.dart';
import 'package:flame/components.dart';
import 'package:flutter/material.dart';

import 'package:spideyhood/game/actors/enemies/big_minion.dart';
import 'package:spideyhood/game/actors/enemies/viper_guard.dart';
import 'package:spideyhood/game/actors/player/spidey.dart';
import 'package:spideyhood/game/components/boss_energy_blast.dart';
import 'package:spideyhood/game/components/cyber_buff_effect.dart';
import 'package:spideyhood/game/components/damage_number.dart';
import 'package:spideyhood/game/components/hex_shield_renderer.dart';
import 'package:spideyhood/game/config/game_config.dart';
import 'package:spideyhood/game/services/audio_manager.dart';
import 'package:spideyhood/game/story/underground_harbor_game.dart';
import 'package:spideyhood/game/story/warehouse_game.dart';
import 'package:spideyhood/game/story/warehouse_platform.dart';

enum BossState {
  meetingMinions,
  movingToRight,
  waitingRightInvulnerable,
  summoningPhase1,
  combat,
  enragedCombat,
  escaping,
  escaped,
}

enum BossAnimPose { idle, running, punching, kicking, skill, hurt, defeated, flyIdle, flying, flyShoot }

class _BossFrameData {
  final double imgW;
  final double imgH;
  final double centerX;
  final double feetY;
  final double scaleRefH;
  const _BossFrameData({
    required this.imgW,
    required this.imgH,
    required this.centerX,
    required this.feetY,
    required this.scaleRefH,
  });
}

/// Syndicate Warlord / Boss stationed at the Abandoned Warehouse.
class ViperBoss extends PositionComponent with CollisionCallbacks, HasGameReference {
  static const int maxHp = 700;
  int health = maxHp;
  int get maxHealth => maxHp;
  bool get isInvulnerable => bossState == BossState.waitingRightInvulnerable;
  bool get isEnraged => hasTriggeredEnrage;
  BossAnimPose get currentAnim => animPose;
  int get attackDamage => hasTriggeredEnrage ? 36 : 18;

  double patrolDirection = -1.0;
  final double runSpeed = 110.0;
  final double chaseSpeed = 130.0;
  final double groundLevel;

  Vector2 velocity = Vector2.zero();
  bool isGrounded = true;
  WarehousePlatform? currentPlatform;

  BossState bossState = BossState.meetingMinions;
  BossAnimPose animPose = BossAnimPose.idle;

  // Timers and combat cooldowns
  double _hitCooldownTimer = 0.0;
  double _hurtTimer = 0.0;
  double _attackTimer = 0.0;
  double _attackCooldown = 0.95;
  double _jumpCooldown = 0.0;
  double skillCooldown = 0.0;
  double _webSlowTimer = 0.0;
  double _animTimer = 0.0;
  double _buffAnimTimer = 0.0;
  int _animIndex = 0;

  // Enrage, buff and escape milestone triggers
  bool hasTriggeredEnrage = false;
  bool showBuffEffect = false;
  bool hasTriggeredEscape = false;
  double _enrageSkillCastTimer = 0.0;

  // Enhanced Flying Boss mechanics (Phase 3 Evolution at <= 30% HP)
  bool isFlying = false;
  bool hasEvolved = false;
  double flyAltitudeY = 0.0;
  double _flySwayTimer = 0.0;
  double _flyingShootTimer = 0.0;
  double _flyingShootDuration = 0.0;
  int _flyingShootCount = 0;

  // Chapter 5 Boss Web-Pull Grounding Mechanic
  bool isBeingPulledDown = false;
  double _pullDownTimer = 0.0;
  static const double pullDownDuration = 1.0; // Smooth, slow pull down duration
  double _pullStartY = 0.0;
  bool isGroundedByWeb = false;
  double webPullGroundedTimer = 0.0;
  double webPullCooldownTimer = 0.0;
  double get webPullCooldown => webPullCooldownTimer;
  bool get canBePulledDown => isFlying && !isGroundedByWeb && !isBeingPulledDown && webPullCooldownTimer <= 0;

  /// Hook and pull the flying boss down to the dock ground using web frame
  bool pullDownByWeb(Spidey player) {
    if (!canBePulledDown) return false;
    isBeingPulledDown = true;
    _pullDownTimer = 0.0;
    _pullStartY = position.y;
    webPullCooldownTimer = 6.0; // 6-second cooldown after pull
    velocity = Vector2.zero();
    animPose = BossAnimPose.hurt;
    AudioManager.instance.playWebShoot();

    player.startBossPull(this);
    return true;
  }

  /// True while the escape-wave minions have been summoned but not yet mounted in the world tree.
  /// Prevents the escape scenario from triggering for 1 frame before the new minions are visible.
  bool escapeMinionsPending = false;

  final math.Random _random = math.Random();

  // Sprites
  final List<Sprite> _idleSprites = [];
  final List<Sprite> _runSprites = [];
  final List<Sprite> _punchSprites = [];
  final List<Sprite> _kickSprites = [];
  final List<Sprite> _skillSprites = [];
  final List<Sprite> _flyIdleSprites = [];
  final List<Sprite> _flyingSprites = [];
  Sprite? _hurtSprite;
  Sprite? _defeatedSprite;
  Sprite? _webOverlaySprite;

  static const List<_BossFrameData> _idleData = [
    _BossFrameData(imgW: 157, imgH: 279, centerX: 76.5, feetY: 269.0, scaleRefH: 279.0),
    _BossFrameData(imgW: 157, imgH: 279, centerX: 76.5, feetY: 271.0, scaleRefH: 279.0),
    _BossFrameData(imgW: 160, imgH: 285, centerX: 73.5, feetY: 273.0, scaleRefH: 279.0),
    _BossFrameData(imgW: 157, imgH: 279, centerX: 73.5, feetY: 271.0, scaleRefH: 279.0),
    _BossFrameData(imgW: 159, imgH: 283, centerX: 78.5, feetY: 276.0, scaleRefH: 279.0),
  ];

  static const List<_BossFrameData> _runData = [
    _BossFrameData(imgW: 233, imgH: 291, centerX: 118.0, feetY: 262.0, scaleRefH: 279.0),
    _BossFrameData(imgW: 212, imgH: 266, centerX: 105.5, feetY: 258.0, scaleRefH: 279.0),
    _BossFrameData(imgW: 212, imgH: 266, centerX: 106.5, feetY: 265.0, scaleRefH: 279.0),
    _BossFrameData(imgW: 192, imgH: 241, centerX: 95.5, feetY: 240.0, scaleRefH: 279.0),
  ];

  static const List<_BossFrameData> _punchData = [
    _BossFrameData(imgW: 191, imgH: 239, centerX: 95.0, feetY: 238.0, scaleRefH: 279.0),
    _BossFrameData(imgW: 223, imgH: 278, centerX: 111.0, feetY: 276.0, scaleRefH: 279.0),
    _BossFrameData(imgW: 247, imgH: 309, centerX: 123.0, feetY: 308.0, scaleRefH: 279.0),
  ];

  static const List<_BossFrameData> _kickData = [
    _BossFrameData(imgW: 263, imgH: 329, centerX: 130.5, feetY: 328.0, scaleRefH: 279.0),
    _BossFrameData(imgW: 249, imgH: 311, centerX: 128.5, feetY: 300.0, scaleRefH: 279.0),
  ];

  static const List<_BossFrameData> _skillData = [
    _BossFrameData(imgW: 176, imgH: 313, centerX: 95.0, feetY: 312.0, scaleRefH: 279.0),
    _BossFrameData(imgW: 236, imgH: 295, centerX: 117.5, feetY: 293.0, scaleRefH: 279.0),
  ];

  static const List<_BossFrameData> _flyIdleData = [
    _BossFrameData(imgW: 157, imgH: 192, centerX: 78.5, feetY: 190.0, scaleRefH: 192.0),
    _BossFrameData(imgW: 186, imgH: 185, centerX: 93.0, feetY: 183.0, scaleRefH: 192.0),
    _BossFrameData(imgW: 235, imgH: 216, centerX: 117.5, feetY: 214.0, scaleRefH: 192.0),
  ];

  static const List<_BossFrameData> _flyingData = [
    _BossFrameData(imgW: 306, imgH: 172, centerX: 153.0, feetY: 165.0, scaleRefH: 192.0),
    _BossFrameData(imgW: 258, imgH: 146, centerX: 129.0, feetY: 142.0, scaleRefH: 192.0),
  ];

  static const _BossFrameData _hurtData =
      _BossFrameData(imgW: 204, imgH: 255, centerX: 104.0, feetY: 254.0, scaleRefH: 279.0);

  static const _BossFrameData _defeatedData =
      _BossFrameData(imgW: 294, imgH: 235, centerX: 146.5, feetY: 203.0, scaleRefH: 279.0);

  static const double scaleRefH = 279.0;

  // Cached health bar and shield visual paints
  static final Paint _hpBgPaint = Paint()..color = const Color(0xFF0F172A);
  static final Paint _hpBorderPaint = Paint()
    ..color = const Color(0xFFE2E8F0)
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.2;
  static final Paint _hpRed = Paint()..color = const Color(0xFFEF4444);
  static final Paint _hpEnrage = Paint()..color = const Color(0xFFDC2626);

  // Fallback vector paints
  static final Paint _bossArmorPaint = Paint()..color = const Color(0xFF1C1917);
  static final Paint _bossVestPaint = Paint()..color = const Color(0xFF7F1D1D);
  static final Paint _bossVisorPaint = Paint()..color = const Color(0xFFF59E0B);

  final VoidCallback? onDefeated;
  bool isVisible = true;
  final bool escapesAtLowHealth;
  final bool canEvolveToFlying;
  bool isFrozen = false;
  bool isWalkingOut = false;
  final double standingOffsetY;
  bool isAggroEnabled;

  ViperBoss({
    required Vector2 position,
    Vector2? size,
    this.groundLevel = 480.0,
    this.standingOffsetY = 0.0,
    BossState initialBossState = BossState.meetingMinions,
    this.escapesAtLowHealth = true,
    bool? canEvolveToFlying,
    this.isAggroEnabled = true,
    this.onDefeated,
  }) : canEvolveToFlying = canEvolveToFlying ?? !escapesAtLowHealth,
       bossState = initialBossState,
       super(
          position: position,
          size: size ?? Vector2(38, 68),
          anchor: Anchor.bottomCenter,
        );

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    add(RectangleHitbox());

    // 1. Idle frames (1..5)
    _idleSprites.clear();
    for (int i = 1; i <= 5; i++) {
      try {
        final s = await Sprite.load('story/enemy/boss/idle/$i.png');
        _idleSprites.add(s);
      } catch (_) {}
    }

    // 2. Running frames (1..4)
    _runSprites.clear();
    for (int i = 1; i <= 4; i++) {
      try {
        final s = await Sprite.load('story/enemy/boss/running/$i.png');
        _runSprites.add(s);
      } catch (_) {}
    }

    // 3. Attack punch frames (1..3)
    _punchSprites.clear();
    for (int i = 1; i <= 3; i++) {
      try {
        final s = await Sprite.load('story/enemy/boss/attack/punch/$i.png');
        _punchSprites.add(s);
      } catch (_) {}
    }

    // 4. Attack kick frames (1..2)
    _kickSprites.clear();
    for (int i = 1; i <= 2; i++) {
      try {
        final s = await Sprite.load('story/enemy/boss/attack/kick/$i.png');
        _kickSprites.add(s);
      } catch (_) {}
    }

    // 5. Attack skill frames (1..2)
    _skillSprites.clear();
    for (int i = 1; i <= 2; i++) {
      try {
        final s = await Sprite.load('story/enemy/boss/attack/skill/$i.png');
        _skillSprites.add(s);
      } catch (_) {}
    }

    // 6. Hurt frame
    try {
      _hurtSprite = await Sprite.load('story/enemy/boss/hurt/1.png');
    } catch (_) {}

    // 7. Defeated frame
    try {
      _defeatedSprite = await Sprite.load('story/enemy/boss/defeated/1.png');
    } catch (_) {}

    // 8. Sticky web overlay asset
    try {
      _webOverlaySprite = await Sprite.load('player/web_swing/4.png');
    } catch (_) {}

    // 9. Enhanced Flying Boss assets
    _flyIdleSprites.clear();
    for (int i = 1; i <= 3; i++) {
      try {
        final s = await Sprite.load('story/enemy/boss/enchance_boss/fly_idle/$i.png');
        _flyIdleSprites.add(s);
      } catch (_) {}
    }

    _flyingSprites.clear();
    for (int i = 1; i <= 2; i++) {
      try {
        final s = await Sprite.load('story/enemy/boss/enchance_boss/flying/$i.png');
        _flyingSprites.add(s);
      } catch (_) {}
    }
  }

  /// Called when Spider-Man makes his first movement/action after the cutscene.
  void onPlayerEngaged() {
    if (bossState == BossState.meetingMinions) {
      bossState = BossState.movingToRight;
      patrolDirection = 1.0;
    }
  }

  /// Web Shot projectile hit: deals damage (unless invulnerable) and applies 0.4s slow
  void hitByWeb(double knockbackDir) {
    if (!isAggroEnabled || bossState == BossState.waitingRightInvulnerable || bossState == BossState.escaping) {
      _showImmuneFx();
      return;
    }
    takeDamage(2, knockbackDir);
    _webSlowTimer = 0.7;
  }

  /// Take damage and knockback from Spidey's punches, kicks, and webs
  void takeDamage(int amount, [double knockbackDir = 1.0]) {
    if (!isAggroEnabled ||
        isWalkingOut ||
        bossState == BossState.waitingRightInvulnerable ||
        bossState == BossState.escaping ||
        bossState == BossState.escaped ||
        _hitCooldownTimer > 0) {
      if (!isAggroEnabled || bossState == BossState.waitingRightInvulnerable) {
        _showImmuneFx();
      }
      return;
    }

    _hitCooldownTimer = 0.20;

    // Tough boss armor: 25% passive reduction in Phase 1, 65% reduction when Enraged (HP <= 50%)!
    int actualDamage = (amount * 0.75).round();
    if (hasTriggeredEnrage) {
      actualDamage = math.max(1, (amount * 0.35).round());
    }

    health -= actualDamage;
    // Poise/hyper-armor: If boss is currently punching, kicking, casting skill, or flying,
    // do not interrupt the attack with hurt flinch! Boss attacks through damage.
    if (!isFlying &&
        animPose != BossAnimPose.punching &&
        animPose != BossAnimPose.kicking &&
        animPose != BossAnimPose.skill) {
      _hurtTimer = 0.16;
      animPose = BossAnimPose.hurt;
    }

    // Small crisp damage number directly above boss head
    parent?.add(
      DamageNumber(
        amount: actualDamage,
        position: position - Vector2(0, size.y + 16.0),
        color: hasTriggeredEnrage ? const Color(0xFFF87171) : const Color(0xFFFDE047),
      ),
    );

    if (health <= 0) {
      health = 0;
      isBeingPulledDown = false;
      isGroundedByWeb = false;
      final player = parent?.children.whereType<Spidey>().firstOrNull;
      if (player != null && player.isPullingBoss) {
        player.stopBossPull();
      }
      bossState = BossState.escaped;
      onDefeated?.call();
      removeFromParent();
      return;
    }

    // MILESTONE 1: Health becomes half (<= 50%) -> Activate Skill (Enrage, Critical Damage & Hard Defense)
    if (!hasTriggeredEnrage && health <= (maxHp * 0.50)) {
      hasTriggeredEnrage = true;
      bossState = BossState.enragedCombat;
      animPose = BossAnimPose.skill;
      _enrageSkillCastTimer = 0.70;
      AudioManager.instance.playPunch();
      _shootBossEnergyBlast(isHeavy: true);
      return;
    }

    // MILESTONE 2: Health becomes 30% or less -> Evolve into Enhanced Flying Boss!
    if (canEvolveToFlying && !hasEvolved && health <= (maxHp * 0.30)) {
      evolveToFlyingBoss();
      return;
    }

    // MILESTONE 3: Health becomes 10% -> Summon 5 minions, run away, and disappear!
    if (escapesAtLowHealth && !hasTriggeredEscape && health <= (maxHp * 0.10)) {
      hasTriggeredEscape = true;
      bossState = BossState.escaping;
      patrolDirection = 1.0;
      animPose = BossAnimPose.running;
      velocity.x = 240.0;
      escapeMinionsPending = true;
      _summonMinions(5);
      // Allow the minions to be mounted before escape can be triggered
      Future.microtask(() { escapeMinionsPending = false; });
      return;
    }
  }

  /// Evolve into the Enhanced Flying Boss at <= 30% HP
  void evolveToFlyingBoss() {
    hasEvolved = true;
    isFlying = true;
    showBuffEffect = false; // User requested: remove the buff effect glowing at its back when enhanced flying boss
    bossState = BossState.combat;
    animPose = BossAnimPose.flyIdle;
    flyAltitudeY = groundLevel - 160.0;
    position.y = flyAltitudeY;
    velocity.setZero();
    isGrounded = false;
    currentPlatform = null;
    _flyingShootTimer = 0.0;
    _flyingShootCount = 0;
    AudioManager.instance.playJump();

    _summonFlyingPhaseMinions();
  }

  /// Summon 1 Big Minion and 1 Normal Guard to attack Spidey together with the flying boss
  void _summonFlyingPhaseMinions() {
    if (parent == null) return;
    AudioManager.instance.playJump();

    final player = parent?.children.whereType<Spidey>().firstOrNull;
    final playerFeetY = player?.position.y ?? (groundLevel);

    // 1 Big Minion (spawned lower around 8 as requested)
    final bigMinion = BigMinion(
      position: Vector2((position.x - 140.0).clamp(320.0, 1850.0), playerFeetY + 8.0),
      groundLevel: playerFeetY,
      standingOffsetY: 8.0,
      patrolRange: 180.0,
      isAggroEnabled: true,
    );
    bigMinion.currentPlatform = player?.currentPlatform;
    parent!.add(bigMinion);

    // 1 Normal Minion (ViperGuard) (spawned at the exact same platform level as the player)
    final normalGuard = ViperGuard(
      position: Vector2((position.x + 140.0).clamp(320.0, 1850.0), playerFeetY),
      groundLevel: playerFeetY,
      standingOffsetY: 0.0,
      size: Vector2(28, 50),
      patrolRange: 180.0,
    );
    normalGuard.currentPlatform = player?.currentPlatform;
    normalGuard.isFrozen = false;
    parent!.add(normalGuard);
  }

  /// Fire a long-distance energy blast (Skill 1 on ground or flying shooting attack)
  void _shootBossEnergyBlast({bool isHeavy = false, Vector2? targetPos}) {
    if (parent == null) return;
    // Spawn trajectory directly aligned with the boss's hand / extended arm (never at feet)
    final spawnPos = Vector2(
      position.x + (patrolDirection * (size.x * 0.5 + 24.0)),
      position.y - (isFlying ? (size.y * 0.72) : (size.y * 0.65)),
    );
    final blast = BossEnergyBlast(
      position: spawnPos,
      direction: patrolDirection,
      targetPosition: targetPos,
      speed: isHeavy ? 540.0 : 500.0,
      isHeavySkill: isHeavy,
    );
    parent!.add(blast);
    AudioManager.instance.playPunch();
  }

  void _showImmuneFx() {
    parent?.add(
      DamageNumber(
        amount: 0,
        position: position - Vector2(0, size.y + 16.0),
        color: const Color(0xFF38BDF8),
      ),
    );
  }

  /// Summon syndicate minions into the arena
  void _summonMinions(int count) {
    if (parent == null) return;
    AudioManager.instance.playJump();

    final spawnPositions = [
      Vector2(680.0, 365.0),
      Vector2(880.0, 365.0),
      Vector2(1100.0, 365.0),
      Vector2(1450.0, groundLevel),
      Vector2(1650.0, groundLevel),
    ];

    for (int i = 0; i < count; i++) {
      final pos = spawnPositions[i % spawnPositions.length];
      final minion = ViperGuard(
        position: pos.clone(),
        patrolRange: 180.0,
        groundLevel: groundLevel,
        size: Vector2(28, 50),
        onDefeated: () {
          if (game is WarehouseGame) {
            final wGame = game as WarehouseGame;
            wGame.defeatedGuards++;
            wGame.checkAllMinionsDefeated();
          }
        },
      );
      parent!.add(minion);
    }
  }

  @override
  void update(double dt) {
    super.update(dt);

    _buffAnimTimer += dt;
    if (_hitCooldownTimer > 0) _hitCooldownTimer -= dt;
    if (_attackCooldown > 0) _attackCooldown -= dt;
    if (_jumpCooldown > 0) _jumpCooldown -= dt;
    if (_webSlowTimer > 0) _webSlowTimer -= dt;
    if (skillCooldown > 0) skillCooldown -= dt;

    final speedFactor = _webSlowTimer > 0 ? 0.25 : 1.0;

    if (isWalkingOut) {
      patrolDirection = 1.0;
      animPose = BossAnimPose.running;
      velocity.x = 110.0;
      _applyMovementAndPhysics(dt);
      _updateAnimation(dt, 0.12);
      if (position.x >= 2180.0) {
        velocity.setZero();
        Future.microtask(() {
          if (isMounted) removeFromParent();
        });
      }
      return;
    }

    if (isFrozen) {
      animPose = BossAnimPose.idle;
      velocity.setZero();
      _updateAnimation(dt, 0.20);
      return;
    }

    if (!isAggroEnabled) {
      animPose = BossAnimPose.idle;
      velocity.setZero();
      _updateAnimation(dt, 0.25);
      return;
    }

    // 1. Cutscene meeting state
    if (bossState == BossState.meetingMinions) {
      animPose = BossAnimPose.idle;
      velocity.setZero();
      _updateAnimation(dt, 0.20);
      return;
    }

    // 2. Boss moves to far right when Spider-Man moves, dropping to the floor in the right terminal sector
    if (bossState == BossState.movingToRight) {
      animPose = BossAnimPose.running;
      patrolDirection = 1.0;
      velocity.x = 210.0;
      // When boss passes bridge end (x>1280) drop to floor since there is no elevated platform there
      if (position.x > 1280.0) {
        currentPlatform = null;
        isGrounded = false;
      }
      if (position.x >= 1860.0) {
        position.x = 1860.0;
        position.y = groundLevel;
        velocity.setZero();
        bossState = BossState.waitingRightInvulnerable;
        animPose = BossAnimPose.idle;
      }
      _applyMovementAndPhysics(dt);
      _updateAnimation(dt, 0.12);
      return;
    }

    // 3. Waiting at far right with invulnerable energy shield until all initial minions are defeated
    if (bossState == BossState.waitingRightInvulnerable) {
      animPose = BossAnimPose.idle;
      velocity.setZero();
      position.y = groundLevel; // Firmly grounded on the floor in the right terminal sector
      isGrounded = true;
      patrolDirection = -1.0; // Face left towards the arena
      _updateAnimation(dt, 0.25);
      return;
    }

    // 4. All initial minions defeated: Boss leaps down into the combat arena and summons 5 minions!
    if (bossState == BossState.summoningPhase1) {
      _summonMinions(5);
      bossState = BossState.combat;
      velocity.y = -480.0;
      velocity.x = -220.0;
      isGrounded = false;
      currentPlatform = null;
      AudioManager.instance.playJump();
      return;
    }

    // 5. Enrage casting skill animation
    if (_enrageSkillCastTimer > 0) {
      _enrageSkillCastTimer -= dt;
      velocity.setZero();
      animPose = BossAnimPose.skill;
      _applyMovementAndPhysics(dt);
      _updateAnimation(dt, 0.14);
      if (_enrageSkillCastTimer <= 0) {
        animPose = BossAnimPose.running;
      }
      return;
    }

    // 6. Escaping: runs right and disappears
    if (bossState == BossState.escaping) {
      animPose = BossAnimPose.running;
      patrolDirection = 1.0;
      velocity.x = 260.0;
      _applyMovementAndPhysics(dt);
      _updateAnimation(dt, 0.10);
      if (position.x >= 2040.0) {
        bossState = BossState.escaped;
        removeFromParent();
      }
      return;
    }

    // Web Pull Cooldown
    if (webPullCooldownTimer > 0) {
      webPullCooldownTimer -= dt;
    }

    // Active Web Pulling Animation (slowly pulling the boss down while covered in web)
    if (isBeingPulledDown) {
      _pullDownTimer += dt;
      final progress = (_pullDownTimer / pullDownDuration).clamp(0.0, 1.0);
      final eased = Curves.easeInOutCubic.transform(progress);
      position.y = _pullStartY + (groundLevel - _pullStartY) * eased;
      velocity = Vector2.zero();
      animPose = BossAnimPose.hurt;

      final player = parent?.children.whereType<Spidey>().firstOrNull;
      if (player != null && player.isPullingBoss) {
        player.webAnchor = position - Vector2(0, size.y * 0.5);
      }

      if (progress >= 1.0) {
        position.y = groundLevel;
        isBeingPulledDown = false;
        isGroundedByWeb = true;
        webPullGroundedTimer = 3.0; // Grounded and vulnerable on the floor for 3 seconds
        AudioManager.instance.playPunch();

        if (player != null && player.isPullingBoss) {
          player.stopBossPull();
        }
      }
      _updateAnimation(dt, 0.16);
      return;
    }

    // 6.4. Chapter 5: Boss Grounded & Stunned by Web (Vulnerable to Spidey attacks)
    if (isGroundedByWeb) {
      webPullGroundedTimer -= dt;
      // Yanked down firmly onto dock platform
      position.y += (groundLevel - position.y) * math.min(1.0, dt * 14.0);
      velocity = Vector2.zero();
      animPose = BossAnimPose.hurt;

      if (webPullGroundedTimer <= 0) {
        // 3 seconds elapsed: break free and fly back up!
        isGroundedByWeb = false;
        velocity.y = -260.0;
        position.y -= 10.0; // Start liftoff immediately
        animPose = BossAnimPose.flying;
        AudioManager.instance.playJump();
      }
      _updateAnimation(dt, 0.16);
      return;
    }

    // 6.5. Enhanced Flying Boss Combat AI: Smooth, Glitch-Free Flight with Deadband
    if (isFlying) {
      if (_hurtTimer > 0) _hurtTimer -= dt;

      // Aerial floating sway
      _flySwayTimer += dt;
      final targetY = flyAltitudeY + math.sin(_flySwayTimer * 2.8) * 16.0;
      position.y += (targetY - position.y) * math.min(1.0, dt * 3.5);

      final player = parent?.children.whereType<Spidey>().firstOrNull;
      if (player != null) {
        final dx = player.position.x - position.x;
        patrolDirection = dx >= 0 ? 1.0 : -1.0;
        final dist = dx.abs();

        // Flying Movement with Hysteresis Deadband (140px .. 330px) to prevent flickering/glitching
        double targetVx = 0.0;
        if (_flyingShootDuration > 0) {
          // Stable hover while shooting
          targetVx = 0.0;
          animPose = BossAnimPose.flyIdle;
        } else if (dist > 330.0) {
          // Fly forward towards player
          targetVx = patrolDirection * (chaseSpeed * 1.1) * speedFactor;
          animPose = BossAnimPose.flying;
        } else if (dist < 140.0) {
          // Smoothly hover backward away from player (flyIdle pose retreating)
          targetVx = -patrolDirection * (chaseSpeed * 0.75) * speedFactor;
          animPose = BossAnimPose.flyIdle;
        } else {
          // Stable combat hover range (~140px to ~330px)
          targetVx = 0.0;
          animPose = BossAnimPose.flyIdle;
        }

        // Smooth velocity acceleration & damping (no instant snaps)
        velocity.x += (targetVx - velocity.x) * math.min(1.0, dt * 5.0);
        position.x += velocity.x * dt;
        position.x = position.x.clamp(240.0, 2040.0);

        // Long-distance flying shooting attacks
        _flyingShootTimer += dt;
        if (_flyingShootTimer >= 2.3) {
          _flyingShootTimer = 0.0;
          _flyingShootCount++;
          final isHeavy = (_flyingShootCount % 3 == 0);
          _flyingShootDuration = 0.45;
          // Target player's center/torso, NOT feet/ground!
          final targetChest = player.position - Vector2(0, player.size.y * 0.55);
          _shootBossEnergyBlast(isHeavy: isHeavy, targetPos: targetChest);
        }
      } else {
        velocity.x = 0;
        animPose = BossAnimPose.flyIdle;
      }

      if (_flyingShootDuration > 0) {
        _flyingShootDuration -= dt;
      }

      final frameDuration = (animPose == BossAnimPose.flying && velocity.x.abs() > 20.0) ? 0.14 : 0.18;
      _updateAnimation(dt, frameDuration);
      return;
    }

    // 7. Active Combat & Enraged Combat: chase player, jump between platforms, punch & kick
    if (bossState == BossState.combat || bossState == BossState.enragedCombat) {
      // Allow active boss attacks to execute and finish even while taking damage
      if (animPose == BossAnimPose.punching || animPose == BossAnimPose.kicking || animPose == BossAnimPose.skill) {
        _attackTimer -= dt;
        _updateAnimation(dt, 0.10);
        if (_attackTimer <= 0) {
          animPose = BossAnimPose.running;
        }
        _applyMovementAndPhysics(dt);
        return;
      }

      if (_hurtTimer > 0) {
        _hurtTimer -= dt;
      }

      if (parent != null) {
        final gameRef = findGame();
        final player = (gameRef is WarehouseGame)
            ? gameRef.player
            : parent!.children.whereType<Spidey>().firstOrNull;
        if (player != null) {
          final dx = player.position.x - position.x;
          final dy = (player.position.y - position.y).abs();

          // In Chapter 4 Underground Facility, Boss stays on Floor 1 and only engages when player reaches Floor 1
          final isMultiFloor = (gameRef is UndergroundHarborGame) || (parent?.parent is UndergroundHarborGame);
          if (isMultiFloor && dy > 70.0) {
            velocity.x = 0;
            animPose = BossAnimPose.idle;
            return;
          }

          if (dx.abs() >= 14.0) {
            patrolDirection = dx > 0 ? 1.0 : -1.0;
          }

        // At mid-long range (130px - 550px): Boss casts Skill 1 and shoots projectile long distance!
        if (dx.abs() >= 130.0 && dx.abs() <= 550.0 && skillCooldown <= 0 && isGrounded) {
          velocity.x = 0;
          animPose = BossAnimPose.skill;
          _attackTimer = 0.50;
          skillCooldown = hasTriggeredEnrage ? 3.0 : 4.5;
          _animTimer = 0.0;
          _animIndex = 0;
          _hurtTimer = 0.0;
          _shootBossEnergyBlast(isHeavy: hasTriggeredEnrage, targetPos: player.position.clone());
          _applyMovementAndPhysics(dt);
          return;
        }

        // In close range (< 46px horizontal, < 30px vertical): Attack!
        // Even when taking damage, the boss still attacks when off cooldown!
        if (dx.abs() < 46.0 && dy.abs() < 30.0) {
          velocity.x = 0;
          if (_attackCooldown <= 0) {
            animPose = _random.nextBool() ? BossAnimPose.punching : BossAnimPose.kicking;
            _attackTimer = 0.35;
            _attackCooldown = hasTriggeredEnrage ? 0.95 : 1.35;
            _animTimer = 0.0;
            _animIndex = 0;
            _hurtTimer = 0.0; // Strike immediately overrides flinch!
            AudioManager.instance.playPunch();

            // Deal critical damage when enraged!
            final dmg = animPose == BossAnimPose.punching
                ? (hasTriggeredEnrage ? 36 : 18)
                : (hasTriggeredEnrage ? 54 : 28);
            player.takeDamage(dmg);
            _applyMovementAndPhysics(dt);
            return;
          } else {
            // Still in close melee range but waiting for attack cooldown
            if (_hurtTimer > 0) {
              animPose = BossAnimPose.hurt;
            } else {
              animPose = BossAnimPose.idle;
            }
          }
        } else {
          final curChaseSpeed = (hasTriggeredEnrage ? (chaseSpeed * 1.25) : chaseSpeed) * speedFactor;
          velocity.x = patrolDirection * curChaseSpeed;
          if (_hurtTimer > 0) {
            animPose = BossAnimPose.hurt;
          } else {
            animPose = BossAnimPose.running;
          }

          if (isGrounded && _jumpCooldown <= 0 && _webSlowTimer <= 0) {
            // Gap jump between platforms
            final isNearLeftEdge = (position.x >= 310.0 && position.x <= 365.0 && patrolDirection > 0);
            final isNearCenterEdge = (position.x >= 615.0 && position.x <= 670.0 && patrolDirection < 0);
            final playerAcrossGap = (position.y < 380.0 && player.position.y < 380.0 &&
                ((position.x < 400.0 && player.position.x > 500.0) ||
                 (position.x > 600.0 && player.position.x < 450.0)));

            if ((isNearLeftEdge || isNearCenterEdge) && playerAcrossGap) {
              velocity.y = -560.0;
              velocity.x = patrolDirection * 360.0;
              isGrounded = false;
              currentPlatform = null;
              _jumpCooldown = 1.8;
              AudioManager.instance.playJump();
            }
            // Jump up to platform from floor
            else if ((player.position.y < position.y - 30.0) && dx.abs() < 250.0) {
              velocity.y = -630.0;
              velocity.x = patrolDirection * 170.0;
              isGrounded = false;
              currentPlatform = null;
              _jumpCooldown = 1.6;
              AudioManager.instance.playJump();
            }
            // Drop down to floor
            else if ((player.position.y > position.y + 40.0) && position.y < 400.0) {
              velocity.y = -100.0;
              velocity.x = patrolDirection * curChaseSpeed;
              isGrounded = false;
              currentPlatform = null;
              _jumpCooldown = 1.4;
            }
          }
        }
      }
    }

      _applyMovementAndPhysics(dt);
      _updateAnimation(dt, 0.12);
    }
  }

  void _applyMovementAndPhysics(double dt) {
    // Platform grounding check
    if (currentPlatform != null) {
      final platLeft = currentPlatform!.position.x;
      final platRight = platLeft + currentPlatform!.size.x;
      if (position.x >= platLeft - 8.0 && position.x <= platRight + 8.0 && velocity.y >= 0) {
        position.y = currentPlatform!.getYAt(position.x) + standingOffsetY;
        velocity.y = 0;
        isGrounded = true;
      } else {
        currentPlatform = null;
        isGrounded = false;
      }
    }

    if (!isGrounded) {
      velocity.y += GameConfig.gravity.y * dt;
    }

    position += velocity * dt;

    if (position.y >= groundLevel) {
      position.y = groundLevel;
      velocity.y = 0;
      isGrounded = true;
      currentPlatform = null;
    }
  }

  void _updateAnimation(double dt, double frameDuration) {
    _animTimer += dt;
    int maxFrames = 1;
    switch (animPose) {
      case BossAnimPose.idle:
        maxFrames = _idleSprites.isNotEmpty ? _idleSprites.length : 1;
        break;
      case BossAnimPose.running:
        maxFrames = _runSprites.isNotEmpty ? _runSprites.length : 1;
        break;
      case BossAnimPose.punching:
        maxFrames = _punchSprites.isNotEmpty ? _punchSprites.length : 1;
        break;
      case BossAnimPose.kicking:
        maxFrames = _kickSprites.isNotEmpty ? _kickSprites.length : 1;
        break;
      case BossAnimPose.skill:
        maxFrames = _skillSprites.isNotEmpty ? _skillSprites.length : 1;
        break;
      case BossAnimPose.flyIdle:
        maxFrames = _flyIdleSprites.isNotEmpty ? _flyIdleSprites.length : 1;
        break;
      case BossAnimPose.flying:
        maxFrames = _flyingSprites.isNotEmpty ? _flyingSprites.length : 1;
        break;
      case BossAnimPose.flyShoot:
        maxFrames = _flyingSprites.isNotEmpty ? _flyingSprites.length : 1;
        break;
      case BossAnimPose.hurt:
      case BossAnimPose.defeated:
        maxFrames = 1;
        break;
    }
    _animIndex = (_animTimer / frameDuration).floor() % maxFrames;
  }

  @override
  void onCollision(Set<Vector2> intersectionPoints, PositionComponent other) {
    super.onCollision(intersectionPoints, other);

    if (isFlying && other is WarehousePlatform) return;

    if (other is WarehousePlatform) {
      final platTop = other.position.y;
      final targetY = platTop + standingOffsetY;
      final bossBottom = position.y;
      if (velocity.y >= 0 && bossBottom >= targetY - 12.0 && bossBottom <= targetY + 24.0) {
        position.y = targetY;
        velocity.y = 0;
        isGrounded = true;
        currentPlatform = other;
      }
    }

    if (other is Spidey &&
        bossState != BossState.waitingRightInvulnerable &&
        bossState != BossState.escaping &&
        bossState != BossState.escaped) {
      if (other.state == SpideyState.attacking) {
        final dir = other.isFacingRight ? 1.0 : -1.0;
        takeDamage(18, dir);
      } else if (other.state == SpideyState.kicking) {
        final dir = other.isFacingRight ? 1.0 : -1.0;
        takeDamage(32, dir);
      }
    }
  }

  @override
  void render(Canvas canvas) {
    if (!isVisible) return;
    super.render(canvas);

    canvas.save();
    // Offset slightly downwards (+13.0px) so boss boots align firmly with minion and player feet line
    canvas.translate(0, 13.0);

    // 1. Invulnerable Twin Bracket Deflector Shield Barrier when waiting at the right side (Enemy Red)
    if (bossState == BossState.waitingRightInvulnerable) {
      HexShieldRenderer.renderBubble(
        canvas: canvas,
        center: Offset(0, -size.y * 0.5),
        width: size.x * 1.9,
        height: size.y * 1.35,
        animTime: _buffAnimTimer,
        primaryColor: const Color(0xFFFF1744),
      );
    }

    // 2. High-Tech Cyber Boss Buff / Rage Aura (Reference: Image 3)
    // Features multi-tier rotating cyber rune ground circles, ascending vertical flame beacon,
    // rising fiery embers, and energetic body backlight surge!
    // Removed when enhanced flying boss is active per user request.
    if ((hasTriggeredEnrage || showBuffEffect) && !isFlying && bossState != BossState.escaped) {
      CyberBuffEffect.renderBossBuff(
        canvas: canvas,
        groundCenter: Offset.zero,
        bodyHeight: size.y,
        bodyWidth: size.x,
        timer: _buffAnimTimer,
        primaryColor: hasTriggeredEnrage ? const Color(0xFFDC2626) : const Color(0xFFEF4444),
        accentColor: const Color(0xFFF59E0B),
      );
    }

    // Flip horizontally when facing left
    if (patrolDirection < 0) {
      canvas.scale(-1, 1);
    }

    bool spriteRendered = false;

    // Render Enhanced Flying Boss sprites when airborne: ONLY flying idle or flying moving
    if (isFlying) {
      if (isGroundedByWeb || isBeingPulledDown) {
        // Grounded or being pulled by web: show vulnerable hurt pose covered in web
        if (_hurtSprite != null) {
          final scale = size.y / _hurtData.scaleRefH;
          _hurtSprite!.render(
            canvas,
            position: Vector2(-_hurtData.centerX * scale, -_hurtData.feetY * scale),
            size: Vector2(_hurtData.imgW * scale, _hurtData.imgH * scale),
          );
        } else if (_flyIdleSprites.isNotEmpty) {
          final scale = size.y / 192.0;
          _flyIdleSprites[0].render(
            canvas,
            position: Vector2(-_flyIdleData[0].imgW * scale * 0.5, -size.y * 0.5 - (_flyIdleData[0].imgH * scale * 0.5)),
            size: Vector2(_flyIdleData[0].imgW * scale, _flyIdleData[0].imgH * scale),
          );
        }

        // Tangled web overlay lines across the grounded boss
        _renderWebEntanglement(canvas);
        canvas.restore();
        return;
      }

      if ((animPose == BossAnimPose.flying || velocity.x.abs() > 25.0) && _flyingSprites.isNotEmpty) {
        // 1. Flying Moving Animation (story/enemy/boss/enchance_boss/flying/1.png, 2.png)
        final idx = _animIndex % _flyingSprites.length;
        final data = idx < _flyingData.length ? _flyingData[idx] : _flyingData[0];
        final scale = size.y / data.scaleRefH;
        final drawW = data.imgW * scale;
        final drawH = data.imgH * scale;
        _flyingSprites[idx].render(
          canvas,
          position: Vector2(-drawW * 0.5, -size.y * 0.5 - (drawH * 0.5)),
          size: Vector2(drawW, drawH),
        );
      } else if (_flyIdleSprites.isNotEmpty) {
        // 2. Flying Idle Animation (story/enemy/boss/enchance_boss/fly_idle/1.png, 2.png, 3.png)
        final idx = _animIndex % _flyIdleSprites.length;
        final data = idx < _flyIdleData.length ? _flyIdleData[idx] : _flyIdleData[0];
        final scale = size.y / data.scaleRefH;
        final drawW = data.imgW * scale;
        final drawH = data.imgH * scale;
        _flyIdleSprites[idx].render(
          canvas,
          position: Vector2(-drawW * 0.5, -size.y * 0.5 - (drawH * 0.5)),
          size: Vector2(drawW, drawH),
        );
      }

      // Strictly return: NEVER fall back to ground idle, running, hurt, or punch sprites while airborne!
      canvas.restore();
      return;
    }

    if (!spriteRendered && animPose == BossAnimPose.defeated && _defeatedSprite != null) {
      final scale = size.y / _defeatedData.scaleRefH;
      _defeatedSprite!.render(
        canvas,
        position: Vector2(-_defeatedData.centerX * scale, -_defeatedData.feetY * scale),
        size: Vector2(_defeatedData.imgW * scale, _defeatedData.imgH * scale),
      );
      spriteRendered = true;
    } else if (animPose == BossAnimPose.hurt && _hurtSprite != null) {
      final scale = size.y / _hurtData.scaleRefH;
      _hurtSprite!.render(
        canvas,
        position: Vector2(-_hurtData.centerX * scale, -_hurtData.feetY * scale),
        size: Vector2(_hurtData.imgW * scale, _hurtData.imgH * scale),
      );
      spriteRendered = true;
    } else if (animPose == BossAnimPose.skill && _skillSprites.isNotEmpty) {
      final idx = _animIndex % _skillSprites.length;
      final data = idx < _skillData.length ? _skillData[idx] : _skillData[0];
      final scale = size.y / data.scaleRefH;
      _skillSprites[idx].render(
        canvas,
        position: Vector2(-data.centerX * scale, -data.feetY * scale),
        size: Vector2(data.imgW * scale, data.imgH * scale),
      );
      spriteRendered = true;
    } else if (animPose == BossAnimPose.punching && _punchSprites.isNotEmpty) {
      final idx = _animIndex % _punchSprites.length;
      final data = idx < _punchData.length ? _punchData[idx] : _punchData[0];
      final scale = size.y / data.scaleRefH;
      _punchSprites[idx].render(
        canvas,
        position: Vector2(-data.centerX * scale, -data.feetY * scale),
        size: Vector2(data.imgW * scale, data.imgH * scale),
      );
      spriteRendered = true;
    } else if (animPose == BossAnimPose.kicking && _kickSprites.isNotEmpty) {
      final idx = _animIndex % _kickSprites.length;
      final data = idx < _kickData.length ? _kickData[idx] : _kickData[0];
      final scale = size.y / data.scaleRefH;
      _kickSprites[idx].render(
        canvas,
        position: Vector2(-data.centerX * scale, -data.feetY * scale),
        size: Vector2(data.imgW * scale, data.imgH * scale),
      );
      spriteRendered = true;
    } else if (animPose == BossAnimPose.running && _runSprites.isNotEmpty) {
      final idx = _animIndex % _runSprites.length;
      final data = idx < _runData.length ? _runData[idx] : _runData[0];
      final scale = size.y / data.scaleRefH;
      _runSprites[idx].render(
        canvas,
        position: Vector2(-data.centerX * scale, -data.feetY * scale),
        size: Vector2(data.imgW * scale, data.imgH * scale),
      );
      spriteRendered = true;
    } else if (_idleSprites.isNotEmpty) {
      final idx = _animIndex % _idleSprites.length;
      final data = idx < _idleData.length ? _idleData[idx] : _idleData[0];
      final scale = size.y / data.scaleRefH;
      _idleSprites[idx].render(
        canvas,
        position: Vector2(-data.centerX * scale, -data.feetY * scale),
        size: Vector2(data.imgW * scale, data.imgH * scale),
      );
      spriteRendered = true;
    }

    // Vector fallback
    if (!spriteRendered) {
      final w = size.x;
      final h = size.y;
      canvas.drawRect(Rect.fromLTWH(-w * 0.45, -h * 0.45, w * 0.9, h * 0.45), _bossArmorPaint);
      canvas.drawRect(Rect.fromLTWH(-w * 0.5, -h * 0.85, w, h * 0.45), _bossVestPaint);
      canvas.drawOval(Rect.fromCenter(center: Offset(0, -h * 0.9), width: w * 0.6, height: h * 0.25), _bossArmorPaint);
      canvas.drawRect(Rect.fromLTWH(w * 0.05, -h * 0.92, w * 0.25, 4), _bossVisorPaint);
    }

    // Render sticky web asset entangled across boss body while slowed
    if (_webSlowTimer > 0 && _webOverlaySprite != null) {
      _webOverlaySprite!.render(
        canvas,
        position: Vector2(-22, -size.y * 0.65),
        size: Vector2(44, 34),
      );
    }

    canvas.restore();

    // Overhead Boss Health Bar
    if (bossState != BossState.escaped) {
      const barW = 52.0;
      const barH = 5.0;
      final barY = -size.y - 6.0;
      final hpPct = (health / maxHp).clamp(0.0, 1.0);

      // Dark background container
      final bgRect = Rect.fromCenter(
        center: Offset(0, barY),
        width: barW,
        height: barH,
      );
      canvas.drawRRect(RRect.fromRectAndRadius(bgRect, const Radius.circular(2)), _hpBgPaint);
      canvas.drawRRect(RRect.fromRectAndRadius(bgRect, const Radius.circular(2)), _hpBorderPaint);

      // Fill bar
      if (hpPct > 0) {
        final fillPaint = hasTriggeredEnrage ? _hpEnrage : _hpRed;
        final fillRect = Rect.fromLTWH(
          -barW * 0.5 + 1.0,
          barY - (barH * 0.5) + 1.0,
          (barW - 2.0) * hpPct,
          barH - 2.0,
        );
        canvas.drawRRect(RRect.fromRectAndRadius(fillRect, const Radius.circular(1)), fillPaint);
      }
    }
  }

  static final Paint _webStrandPaint = Paint()
    ..color = Colors.white.withValues(alpha: 0.90)
    ..style = PaintingStyle.stroke
    ..strokeWidth = 2.0;

  void _renderWebEntanglement(Canvas canvas) {
    final w = size.x * 0.85;
    final h = size.y * 0.75;
    final top = -size.y * 0.85;
    // Criss-cross tangled web lines binding the grounded boss
    canvas.drawLine(Offset(-w, top), Offset(w, top + h), _webStrandPaint);
    canvas.drawLine(Offset(w, top), Offset(-w, top + h), _webStrandPaint);
    canvas.drawLine(Offset(-w * 0.8, top + h * 0.25), Offset(w * 0.8, top + h * 0.75), _webStrandPaint);
    canvas.drawLine(Offset(w * 0.8, top + h * 0.25), Offset(-w * 0.8, top + h * 0.75), _webStrandPaint);
    canvas.drawLine(Offset(-w, top + h * 0.5), Offset(w, top + h * 0.5), _webStrandPaint);
  }
}
