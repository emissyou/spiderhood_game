import 'dart:math' as math;
import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flame/game.dart';
import 'package:flutter/material.dart' hide PointerMoveEvent;
import 'package:flutter/services.dart';

import 'package:spideyhood/game/actors/enemies/minion_with_gun.dart';
import 'package:spideyhood/game/actors/enemies/viper_boss.dart';
import 'package:spideyhood/game/actors/enemies/viper_guard.dart';
import 'package:spideyhood/game/actors/player/spidey.dart';
import 'package:spideyhood/game/components/pickup_drop.dart';
import 'package:spideyhood/game/components/web_anchor_point.dart';
import 'package:spideyhood/game/config/game_config.dart';
import 'package:spideyhood/game/services/audio_manager.dart';
import 'package:spideyhood/game/story/harbor_background.dart';
import 'package:spideyhood/game/story/spidey_speech_bubble.dart';
import 'package:spideyhood/game/story/warehouse_platform.dart';

/// Story Mode Part 3: Manhattan Harbor Docks & Warehouse B7 Infiltration.
/// Features wide panoramic harbor environment (2172 x 724), waterfront dock platform,
/// lowered container platforms (+50 Y), cinematic camera pan to the boss at startup,
/// initial player perimeter restriction (around x=70 from start) until webbing first enemy.
class HarborGame extends FlameGame
    with HasCollisionDetection, KeyboardEvents, TapCallbacks, PointerMoveCallbacks {
  final bool startAfterStory2_2;
  final bool isFinalBossShowdown;

  HarborGame({
    this.startAfterStory2_2 = false,
    this.isFinalBossShowdown = false,
  });

  static const double mapWidth = HarborBackground.mapWidth; // 2172.0
  static const double mapHeight = HarborBackground.mapHeight; // 724.0
  static const double dockGroundLevel = 580.0; // Pier dock waterfront walking surface
  static const double standingLevelOffset = 51.0; // Leveling offset: moved down 31px (from 20.0 to 51.0)
  static const double enemyStandingLevelOffset = 58.0; // Enemies moved down 7px lower to eliminate floating appearance
  static double get effectiveDockGround => dockGroundLevel + standingLevelOffset; // 631.0
  static double get effectiveEnemyDockGround => dockGroundLevel + enemyStandingLevelOffset; // 638.0

  // Zoomed out camera settings so player can see more of the harbor and cranes
  static const double targetVisibleHeight = 420.0;
  static const double targetSwingVisibleHeight = 520.0;

  // Platform Supply Drops
  static const int maxActiveDrops = 3;
  double _dropSpawnTimer = 0.0;
  bool _hasSpawnedEmergencyHeal = false;
  final math.Random _random = math.Random();

  // Pointer aiming coordinates (wherever mouse is hovered or screen is clicked)
  Vector2? lastPointerScreenPosition;
  Vector2? lastPointerWorldPosition;

  // Control state
  bool isLeftPressed = false;
  bool isRightPressed = false;
  double _currentSwingZoomTarget = GameConfig.streetZoom;
  bool _wasSwingingLastFrame = false;

  static const List<String> part2_1Images = [
    'assets/images/story/part_2/part_2.1/1.png',
    'assets/images/story/part_2/part_2.1/2.png',
    'assets/images/story/part_2/part_2.1/3.png',
  ];

  static const List<String> part2_1Captions = [
    'SCENE 1: SPIDER-MAN PERCHES HIGH ABOVE THE PIERS, WATCHING THE SHADOWY DOCKS UNDER COVER OF NIGHT.',
    'SCENE 2: SCANNING WAREHOUSE B7 REVEALS VIPER WARLORD RALLYING MERCENARIES NEAR THE SHIPPING CONTAINERS.',
    'SCENE 3: HEAVILY ARMED SENTRIES STAND GUARD ON THE DOCK. I NEED TO SILENTLY WEB THEM UP TO INFILTRATE!',
  ];

  static const List<String> part2_2Images = [
    'assets/images/story/part_2/part_2.2/1.png',
    'assets/images/story/part_2/part_2.2/2.png',
    'assets/images/story/part_2/part_2.2/3.png',
  ];

  static const List<String> part2_2Captions = [
    'SCENE 1: THWIP! A DIRECT WEB STRIKE NEUTRALIZES THE SENTRY! THE ALARM SOUNDS ACROSS THE CARGO DOCK!',
    'SCENE 2: VIPER WARLORD: "CURSES, IT IS THE SPIDER! PACK THE MUNITIONS! RETREAT TO THE INNER FACILITY NOW!"',
    'SCENE 3: THE WARLORD AND HIS GUARDS RETREAT INTO WAREHOUSE B7. DEFEAT THE REMAINING DOCK ENFORCERS AND PURSUE HIM!',
  ];

  late final Spidey player;
  final List<WarehousePlatform> platforms = [];
  final List<WebAnchorPoint> anchors = [];
  late final MinionWithGun marksman;
  late final ViperBoss boss;
  late final ViperGuard firstGuard;
  late final ViperGuard secondGuard;
  final List<ViperGuard> harborGuards = [];
  final List<ViperGuard> warehouseMinions = [];

  // Cinematic Intro: starts false so Hero and enemies are immediately visible on screen!
  bool isCameraIntroActive = false;
  double _introTimer = 0.0;
  static const double panToBossDuration = 2.4;
  static const double holdOnBossDuration = 1.0;
  static const double panBackDuration = 1.8;
  double get totalIntroDuration => panToBossDuration + holdOnBossDuration + panBackDuration;

  // Story event flags
  bool hasTriggeredStory2_1 = false;
  bool isStory2_1Active = false;

  bool hasTriggeredStory2_2 = false;
  bool isStory2_2Active = false;

  bool hasBossWalkedOut = false;

  // Post Story 2.2 Boss Exit Cutscene:
  // Camera moves to boss & minions moving to the right side and disappearing into warehouse
  bool isBossExitCutsceneActive = false;
  double _bossExitTimer = 0.0;
  static const double bossExitPanDuration = 1.2;
  static const double bossWalkDuration = 2.4;
  static const double bossExitPanBackDuration = 1.2;
  double get totalBossExitDuration =>
      bossExitPanDuration + bossWalkDuration + bossExitPanBackDuration;

  // Quick mission announcement pop-up ("for a quick second") right after boss exits
  bool isMissionPopupActive = false;
  double _missionPopupTimer = 0.0;
  static const double missionPopupDuration = 2.0;

  // Movement restriction & Guide:
  // After Story 2.1 finishes and before Story 2.2 is triggered,
  // player movement is limited and the guide prompt appears ("Use Skill").
  // After the player uses the skill, the web projectile travels and hits enemy 1,
  // triggering Story 2.2, then the mission starts.
  bool hasUsedSkillToTriggerStory2_2 = false;
  double _skillHitWaitTimer = 0.0;
  bool get hasUsedSkill1AfterStory2_2 => hasUsedSkillToTriggerStory2_2;
  set hasUsedSkill1AfterStory2_2(bool val) => hasUsedSkillToTriggerStory2_2 = val;

  bool get isAwaitingSkillAfterStory2_1 =>
      hasTriggeredStory2_1 &&
      !isStory2_1Active &&
      !hasTriggeredStory2_2;

  bool get isMovementLockedAwaitingSkill1 => isAwaitingSkillAfterStory2_1;

  // Starting perimeter restriction: movement limited to around 70px from start until webbing first/second enemy
  final double startX = 62.0;
  static const double maxStartPerimeter = 70.0;
  bool hasWebbedFirstEnemy = false;

  int defeatedEnemies = 0;
  // Initial wave: 5 harbor guards + 1 marksman = 6 enemies.
  // Respawn wave: 2 with gun + 3 without gun = 5 enemies. Total = 11 enemies.
  static const int initialEnemiesToDefeat = 6;
  static const int wave2EnemiesCount = 5;
  final int totalEnemiesToDefeat = initialEnemiesToDefeat + wave2EnemiesCount; // 11
  int get totalEnemies => totalEnemiesToDefeat;
  bool hasSpawnedWave2 = false;
  final List<MinionWithGun> wave2Gunners = [];
  final List<ViperGuard> wave2Guards = [];
  bool hasCompleted = false;

  // Character visibility control
  bool areCharactersVisible = true;

  void toggleCharacterVisibility() {
    areCharactersVisible = !areCharactersVisible;
    player.isVisible = areCharactersVisible;
    marksman.isVisible = areCharactersVisible;
    boss.isVisible = areCharactersVisible;
    for (final g in harborGuards) {
      g.isVisible = areCharactersVisible;
    }
    for (final m in warehouseMinions) {
      m.isVisible = areCharactersVisible;
    }
    for (final g in wave2Gunners) {
      g.isVisible = areCharactersVisible;
    }
    for (final g in wave2Guards) {
      g.isVisible = areCharactersVisible;
    }
    for (final d in world.children.whereType<PickupDrop>()) {
      d.isVisible = areCharactersVisible;
    }
  }

  VoidCallback? onMissionComplete;
  VoidCallback? onRestartPart;
  VoidCallback? onRestartStory;
  VoidCallback? onExitToMenu;

  static double responsiveStreetZoom(double screenHeight) =>
      screenHeight / targetVisibleHeight;

  static double responsiveSwingZoom(double screenHeight) =>
      screenHeight / targetSwingVisibleHeight;

  @override
  Color backgroundColor() => const Color(0xFF0A192F);

  @override
  Future<void> onLoad() async {
    await super.onLoad();

    try {
      if (!AudioManager.instance.isMuted && !AudioManager.instance.isPlaying) {
        AudioManager.instance.playBgm();
      }
    } catch (_) {}

    // 1. Background Environment (2172 x 724)
    world.add(HarborBackground());

    // 2. Harbor Platforms & Containers (accurately matching dock surface and 2-layer container stacks):
    platforms.addAll([
      // Main Waterfront Dock Platform: Spans entire dock waterfront at Y = 580
      WarehousePlatform(
        position: Vector2(0, dockGroundLevel),
        size: Vector2(mapWidth, mapHeight - dockGroundLevel),
        isVisible: false,
        priority: 10,
        label: 'MAIN WATERFRONT DOCK',
      ),
      // Container 1 (Left Blue Box): x = 513..679 (Width = 166), surface y = 518
      WarehousePlatform(
        position: Vector2(513, 518),
        size: Vector2(166, 62),
        isVisible: false,
        priority: 10,
        label: 'CONTAINER 1 (BLUE BOX)',
      ),
      // Container 2 (Center under Yellow Crane): x = 965..1084 (Width = 119), surface y = 520
      WarehousePlatform(
        position: Vector2(965, 520),
        size: Vector2(119, 60),
        isVisible: false,
        priority: 10,
        label: 'CONTAINER 2 (UNDER CRANE)',
      ),

      // =======================================================================
      // RIGHT-SIDE 2-LAYER CONTAINER COMPLEX (x = 1137..1741)
      // =======================================================================
      // --- LAYER 1 (Lower Layer Platforms at Y = 518, Height = 62, on dock floor) ---
      // Lower Left Step: x = 1137..1194 (Width = 57)
      WarehousePlatform(
        position: Vector2(1137, 518),
        size: Vector2(57, 62),
        isVisible: false,
        priority: 10,
        label: 'L1 LEFT STEP',
      ),
      // Lower Foundation Base (under Highest Container): x = 1194..1440 (Width = 246)
      WarehousePlatform(
        position: Vector2(1194, 518),
        size: Vector2(246, 62),
        isVisible: false,
        priority: 10,
        label: 'L1 BASE (UNDER HIGHEST)',
      ),
      // Lower Center Walkable Gap: x = 1440..1474 (Width = 34)
      WarehousePlatform(
        position: Vector2(1440, 518),
        size: Vector2(34, 62),
        isVisible: false,
        priority: 10,
        label: 'L1 CENTER GAP',
      ),
      // Lower Foundation Base (under Red Container): x = 1474..1584 (Width = 110)
      WarehousePlatform(
        position: Vector2(1474, 518),
        size: Vector2(110, 62),
        isVisible: false,
        priority: 10,
        label: 'L1 BASE (UNDER RED)',
      ),
      // Right Lower Step: x = 1584..1741 (Width = 157)
      WarehousePlatform(
        position: Vector2(1584, 518),
        size: Vector2(157, 62),
        isVisible: false,
        priority: 10,
        label: 'L1 RIGHT STEP',
      ),

      // --- LAYER 2 (Upper Layer Platforms at Y = 471, Height = 47, stacked on Layer 1) ---
      // Merged Highest Platform (Green "D.A.R. 96" + Center Gap + Blue "TQF-12" + Upper Red Container):
      // x = 1194..1584 (Width = 390), surface y = 471 (ONLY 1 Marksman with Gun on top)
      WarehousePlatform(
        position: Vector2(1194, 471),
        size: Vector2(390, 47),
        isVisible: false,
        priority: 12,
        label: 'MERGED HIGHEST PLATFORM L2',
      ),
    ]);

    for (final p in platforms) {
      world.add(p);
    }

    // 3. Web Anchor Points on Harbor Cranes, Cargo Booms & Skyline
    final anchorCoordinates = [
      Vector2(160, 240),
      Vector2(370, 220),
      Vector2(570, 230),
      Vector2(770, 210),
      Vector2(1000, 220),
      Vector2(1240, 200),
      Vector2(1480, 230),
      Vector2(1700, 210),
      Vector2(1920, 200),
      Vector2(2080, 210),
      // High crane anchors
      Vector2(260, 120),
      Vector2(700, 110),
      Vector2(1150, 100),
      Vector2(1580, 115),
      Vector2(1980, 110),
    ];

    for (final coord in anchorCoordinates) {
      final anchor = WebAnchorPoint(position: coord);
      anchors.add(anchor);
      world.add(anchor);
    }

    // 4. Hero Spawn: Spawns at the Green Arrow on the far left pier (x = 62, y = 600 - leveled with dock)
    player = Spidey(
      position: Vector2(startX, effectiveDockGround),
      size: Vector2(28, 48),
      groundLevel: dockGroundLevel,
      worldWidth: mapWidth,
      standingOffsetY: standingLevelOffset,
      isGodMode: false,
    );
    player.maxHearts = 5; // 5 full lives
    player.health = 5.0; // 5.0 health
    player.damagePerHitOverride = 0.5; // Each damage deals half a life (0.5 heart)
    player.allowHealthRegen = false;
    player.maxWebDistanceOverride = 850.0; // Long swing reach across cranes, skyline, and harbor
    player.maxSwingDuration = null; // Can hold and swing as long as desired without early release
    player.swingCooldownMax = 0.0; // 0s cooldown so player can swing immediately upon release or spam swings
    player.swingReleaseFactor = 1.0; // Full forward momentum on release
    player.maxWebFluidOverride = 5; // Maximum 5 swings before recharge
    player.webFluid = 5.0;
    player.webFluidRegenRateOverride = 1.0 / 5.0; // Slower recharge: 5.0s recharge per fluid (0.2/s)
    player.skill1CooldownMaxOverride = 1.8; // 1.8s Skill 1 cooldown
    player.skillShotHeightOffset = 32.0; // Moved skill_1 ammo up around 32
    player.isGrounded = true;
    player.currentPlatform = platforms.first;
    player.priority = 25;
    world.add(player);
    world.add(SpideySpeechBubble());

    // 5. Supply Drops on Harbor Platforms (Chapter 3: moved down another 5px per user request)
    _spawnDropAt(Vector2(595, 538), DropType.webFluid);
    _spawnDropAt(Vector2(1528, 491), DropType.shield);

    if (isFinalBossShowdown) {
      // Final Showdown on Harbor Surface (Chapter 5)
      player.allowHealthRegen = true;

      // Supply Drops in Chapter 5: ground floor moved up around 10, platforms moved down around 15
      _spawnDropAt(Vector2(320, effectiveDockGround - 10.0), DropType.heal);
      _spawnDropAt(Vector2(595, 533), DropType.heal);
      _spawnDropAt(Vector2(1020, 535), DropType.shield);
      _spawnDropAt(Vector2(1380, 486), DropType.heal);
      _spawnDropAt(Vector2(1850, effectiveDockGround - 10.0), DropType.webFluid);

      firstGuard = ViperGuard(position: Vector2(-999, -999), groundLevel: dockGroundLevel);
      secondGuard = ViperGuard(position: Vector2(-999, -999), groundLevel: dockGroundLevel);
      marksman = MinionWithGun(position: Vector2(-999, -999), groundLevel: dockGroundLevel);

      // Boss: Viper Warlord confronts hero directly on harbor surface docks!
      boss = ViperBoss(
        position: Vector2(550, effectiveEnemyDockGround),
        groundLevel: effectiveEnemyDockGround,
        standingOffsetY: enemyStandingLevelOffset,
        initialBossState: BossState.combat,
        escapesAtLowHealth: false,
        isAggroEnabled: true,
        canEvolveToFlying: true,
        onDefeated: () {
          hasCompleted = true;
          AudioManager.instance.playWebShoot();
          Future.delayed(const Duration(milliseconds: 1500), () {
            onMissionComplete?.call();
          });
        },
      );
      boss.isFrozen = false;
      boss.skillCooldown = 1.8;
      boss.currentPlatform = platforms.first;
      boss.isGrounded = true;
      boss.isVisible = true;
      boss.priority = 25;
      world.add(boss);

      player.position.setValues(260.0, effectiveDockGround);
      hasWebbedFirstEnemy = true;
      isCameraIntroActive = false;
      isBossExitCutsceneActive = false;
      hasTriggeredStory2_1 = true;
      hasTriggeredStory2_2 = true;
      hasUsedSkillToTriggerStory2_2 = true;
      isMissionPopupActive = true;
      _missionPopupTimer = 0.0;
    } else {
      // 6. Normal Enemies (7 ViperGuards at blue arrows, moved down 7px lower to eliminate floating):
      final guardConfigs = [
        // Minion 1: Dock patrol before Container 1 (First Enemy to Web, clearly visible in front of hero)
        _GuardSpawn(pos: Vector2(280, effectiveEnemyDockGround), range: 0.0),
        // Minion 2: Dock patrol before Container 1 (clearly visible in front of hero)
        _GuardSpawn(pos: Vector2(440, effectiveEnemyDockGround), range: 0.0),
        // Minion 3: On Container 2 under the yellow crane (elevated at y = 520 + 58)
        _GuardSpawn(pos: Vector2(1020, 520 + enemyStandingLevelOffset), range: 30.0),
        // Minion 4: Dock ground patrol at base of container stack
        _GuardSpawn(pos: Vector2(1475, effectiveEnemyDockGround), range: 60.0),
        // Minion 5: On right container tier before warehouse (elevated at y = 518 + 58)
        _GuardSpawn(pos: Vector2(1650, 518 + enemyStandingLevelOffset), range: 45.0),
        // Minion 6: Inside Warehouse B7 (left of boss)
        _GuardSpawn(pos: Vector2(1827, effectiveEnemyDockGround), range: 35.0),
        // Minion 7: Inside Warehouse B7 (right of boss)
        _GuardSpawn(pos: Vector2(1998, effectiveEnemyDockGround), range: 35.0),
      ];

      for (int i = 0; i < guardConfigs.length; i++) {
        final cfg = guardConfigs[i];
        final guard = ViperGuard(
          position: cfg.pos,
          groundLevel: dockGroundLevel,
          patrolRange: cfg.range,
          standingOffsetY: enemyStandingLevelOffset,
          isFrozen: true, // Stationary when started until camera intro & story events
          isFatalGround: false,
          onHitByWeb: () {
            // When either of the first 2 enemies is struck by web, trigger Story 2.2!
            if ((i == 0 || i == 1) && !hasTriggeredStory2_2) {
              triggerStory2_2();
              AudioManager.instance.playWebShoot();
            }
          },
          onDefeated: () {
            if ((i == 0 || i == 1) && !hasTriggeredStory2_2) {
              triggerStory2_2();
            }
            // Only harbor enemies (0 to 4) count towards combat mission
            if (i <= 4) {
              defeatedEnemies++;
              if (defeatedEnemies == initialEnemiesToDefeat && !hasSpawnedWave2) {
                spawnWave2();
              }
              checkMissionCompletion();
            }
          },
        );
        if (i == 0) firstGuard = guard;
        if (i == 1) secondGuard = guard;
        if (i <= 4) {
          harborGuards.add(guard);
        } else {
          warehouseMinions.add(guard);
        }
        guard.currentPlatform = _findPlatformAt(cfg.pos.x, cfg.pos.y - enemyStandingLevelOffset);
        guard.isGrounded = true;
        guard.priority = 25;
        world.add(guard);
      }

      // 7. Enemy with Gun (ONLY 1 on the Highest Platform at x = 1315, y = 471 + 58, shield removed, moved down 7px):
      marksman = MinionWithGun(
        position: Vector2(1315, 471 + enemyStandingLevelOffset),
        groundLevel: dockGroundLevel,
        standingOffsetY: enemyStandingLevelOffset,
        isFatalGround: false,
        hasShield: false,
        minPatrolX: 1220.0,
        maxPatrolX: 1540.0,
        onDefeated: () {
          defeatedEnemies++;
          if (defeatedEnemies == initialEnemiesToDefeat && !hasSpawnedWave2) {
            spawnWave2();
          }
          checkMissionCompletion();
        },
      );
      marksman.currentPlatform = _findPlatformAt(1315, 471);
      marksman.isFacingRight = false; // Aims left towards approaching hero
      marksman.isFrozen = true;
      marksman.priority = 25;
      world.add(marksman);

      // 8. Boss Spawn (Red Scribble inside Warehouse B7 at x = 1911, y = 638 - moved down 7px):
      // Accompanied by the 2 Warehouse Minions (Minion 6 at x = 1827 & Minion 7 at x = 1998)
      boss = ViperBoss(
        position: Vector2(1911, effectiveEnemyDockGround),
        groundLevel: effectiveEnemyDockGround,
        standingOffsetY: enemyStandingLevelOffset,
        initialBossState: BossState.combat,
        escapesAtLowHealth: false,
        onDefeated: () {},
      );
      boss.isFrozen = true;
      boss.currentPlatform = _findPlatformAt(1911, dockGroundLevel);
      boss.isGrounded = true;
      boss.priority = 25;
      world.add(boss);
    }

    // Characters visible (with support for toggle)
    areCharactersVisible = true;
    player.isVisible = true;
    marksman.isVisible = true;
    boss.isVisible = true;
    for (final g in harborGuards) {
      g.isVisible = true;
    }
    for (final m in warehouseMinions) {
      m.isVisible = true;
    }
    for (final d in world.children.whereType<PickupDrop>()) {
      d.isVisible = true;
    }

    // 9. Camera Viewport Configuration
    camera.viewfinder.anchor = const Anchor(0.5, 0.65);
    camera.viewfinder.zoom = responsiveStreetZoom(size.y);

    if (startAfterStory2_2 && !isFinalBossShowdown) {
      if (!isFinalBossShowdown) {
      applyStartAfterStory2_2();
    }
    }
  }

  /// When restarted after defeat, skip directly to the combat mission after Story 2.2
  void applyStartAfterStory2_2() {
    if (isFinalBossShowdown) return;
    isCameraIntroActive = false;
    hasTriggeredStory2_1 = true;
    isStory2_1Active = false;
    hasTriggeredStory2_2 = true;
    isStory2_2Active = false;
    hasUsedSkillToTriggerStory2_2 = true;
    isBossExitCutsceneActive = false;
    hasBossWalkedOut = true;
    isMissionPopupActive = false;
    hasWebbedFirstEnemy = true;
    defeatedEnemies = 0;
    hasSpawnedWave2 = false;

    // Reset player position and refresh health/fluid
    player.position = Vector2(startX, effectiveDockGround);
    player.velocity = Vector2.zero();
    player.state = SpideyState.idle;
    player.isGrounded = true;
    player.currentPlatform = platforms.first;
    player.health = player.effectiveMaxHealth.toDouble();
    player.webFluid = player.effectiveMaxWebFluid.toDouble();
    player.skill1Cooldown = 0.0;
    player.shieldTimer = 0.0;

    // Boss and warehouse minions already retreated into Warehouse B7
    boss.isVisible = false;
    boss.isWalkingOut = true;
    boss.position.x = 2300.0;
    if (boss.isMounted) {
      boss.removeFromParent();
    }

    for (final m in warehouseMinions) {
      m.isVisible = false;
      m.isWalkingOut = true;
      m.position.x = 2300.0;
      if (m.isMounted) {
        m.removeFromParent();
      }
    }

    // All harbor guards & marksman are unfrozen and active!
    firstGuard.isFrozen = false;
    firstGuard.health = ViperGuard.maxHp;
    firstGuard.isVisible = true;

    secondGuard.isFrozen = false;
    secondGuard.health = ViperGuard.maxHp;
    secondGuard.isVisible = true;

    for (int i = 2; i < harborGuards.length; i++) {
      harborGuards[i].isFrozen = false;
      harborGuards[i].health = ViperGuard.maxHp;
      harborGuards[i].isVisible = true;
    }

    marksman.isFrozen = false;
    marksman.health = MinionWithGun.maxHp;
    marksman.isVisible = true;

    // Focus camera directly on player at the dock
    final minCamX = (camera.viewfinder.anchor.x * size.x) / camera.viewfinder.zoom;
    final maxCamX = mapWidth - ((1.0 - camera.viewfinder.anchor.x) * size.x) / camera.viewfinder.zoom;
    camera.viewfinder.position = Vector2(
      startX.clamp(minCamX, maxCamX),
      effectiveDockGround - 20.0,
    );
  }

  void restartMission({bool afterStory2_2 = true}) {
    if (onRestartPart != null) {
      onRestartPart!();
      return;
    }
    if (!isFinalBossShowdown) {
      applyStartAfterStory2_2();
    }
  }

  /// When all initial harbor enemies die, spawn Wave 2 reinforcements:
  /// 2 with gun and 3 without gun
  void spawnWave2() {
    if (hasSpawnedWave2) return;
    hasSpawnedWave2 = true;
    AudioManager.instance.playWebShoot();

    // 1. Respawn 2 enemies with gun (no shield, positioned on key platforms)
    // Gunner 1 on Container 1 (surface y = 518)
    final gunner1 = MinionWithGun(
      position: Vector2(600, 518 + enemyStandingLevelOffset),
      groundLevel: dockGroundLevel,
      standingOffsetY: enemyStandingLevelOffset,
      isFatalGround: false,
      hasShield: false,
      minPatrolX: 520.0,
      maxPatrolX: 670.0,
      onDefeated: () {
        defeatedEnemies++;
        checkMissionCompletion();
      },
    );
    gunner1.currentPlatform = _findPlatformAt(600, 518);
    gunner1.isFacingRight = false;
    gunner1.isFrozen = false;
    gunner1.isVisible = areCharactersVisible;
    gunner1.priority = 25;
    wave2Gunners.add(gunner1);
    world.add(gunner1);

    // Gunner 2 on Highest Platform Layer 2 (surface y = 471)
    final gunner2 = MinionWithGun(
      position: Vector2(1380, 471 + enemyStandingLevelOffset),
      groundLevel: dockGroundLevel,
      standingOffsetY: enemyStandingLevelOffset,
      isFatalGround: false,
      hasShield: false,
      minPatrolX: 1220.0,
      maxPatrolX: 1540.0,
      onDefeated: () {
        defeatedEnemies++;
        checkMissionCompletion();
      },
    );
    gunner2.currentPlatform = _findPlatformAt(1380, 471);
    gunner2.isFacingRight = false;
    gunner2.isFrozen = false;
    gunner2.isVisible = areCharactersVisible;
    gunner2.priority = 25;
    wave2Gunners.add(gunner2);
    world.add(gunner2);

    // 2. Respawn 3 enemies without gun (ViperGuard on dock floor)
    final guardSpawns = [
      Vector2(380, effectiveEnemyDockGround),
      Vector2(1100, effectiveEnemyDockGround),
      Vector2(1700, effectiveEnemyDockGround),
    ];
    for (final pos in guardSpawns) {
      final guard = ViperGuard(
        position: pos,
        groundLevel: dockGroundLevel,
        patrolRange: 50.0,
        standingOffsetY: enemyStandingLevelOffset,
        isFrozen: false,
        isFatalGround: false,
        onDefeated: () {
          defeatedEnemies++;
          checkMissionCompletion();
        },
      );
      guard.currentPlatform = _findPlatformAt(pos.x, pos.y - enemyStandingLevelOffset);
      guard.isGrounded = true;
      guard.isVisible = areCharactersVisible;
      guard.priority = 25;
      wave2Guards.add(guard);
      world.add(guard);
    }
  }

  void skipIntro() {
    if (!isCameraIntroActive) return;
    isCameraIntroActive = false;
    // Enemies stay in their initial story poses until Story 2.1 triggers
  }

  void triggerStory2_1() {
    if (hasTriggeredStory2_1) return;
    hasTriggeredStory2_1 = true;
    isStory2_1Active = true;
    player.velocity.setZero();
    player.state = SpideyState.idle;
    isLeftPressed = false;
    isRightPressed = false;
    try {
      overlays.add('StoryPart2_1');
    } catch (_) {}
  }

  void onStory2_1Complete() {
    try {
      overlays.remove('StoryPart2_1');
    } catch (_) {}
    isStory2_1Active = false;

    // Movement is limited to starting dock area (x <= 132) and guide prompt appears.
    player.velocity.setZero();
    player.state = SpideyState.idle;
    isLeftPressed = false;
    isRightPressed = false;

    // The first 2 enemies are stationary sentries:
    firstGuard.isFrozen = true;
    secondGuard.isFrozen = true;

    // Other harbor enemies are patrolling:
    for (int i = 2; i < harborGuards.length; i++) {
      harborGuards[i].isFrozen = false;
    }
    marksman.isFrozen = false;

    // Boss and warehouse minions remain waiting in Warehouse B7:
    boss.isFrozen = true;
    for (final m in warehouseMinions) {
      m.isFrozen = true;
    }
  }

  void triggerStory2_2() {
    if (hasTriggeredStory2_2) return;
    hasTriggeredStory2_2 = true;
    isStory2_2Active = true;
    player.velocity.setZero();
    player.state = SpideyState.idle;
    isLeftPressed = false;
    isRightPressed = false;
    try {
      overlays.add('StoryPart2_2');
    } catch (_) {}
  }

  void onStory2_2Complete() {
    try {
      overlays.remove('StoryPart2_2');
    } catch (_) {}
    isStory2_2Active = false;

    // Start cinematic camera cutscene to boss moving right and disappearing
    isBossExitCutsceneActive = true;
    _bossExitTimer = 0.0;
    hasBossWalkedOut = true;

    // Freeze player and all harbor enemies during the cutscene
    player.velocity.setZero();
    player.state = SpideyState.idle;
    isLeftPressed = false;
    isRightPressed = false;

    firstGuard.isFrozen = true;
    secondGuard.isFrozen = true;
    for (int i = 2; i < harborGuards.length; i++) {
      harborGuards[i].isFrozen = true;
    }
    marksman.isFrozen = true;

    // Boss & warehouse minions start running to the right side
    boss.isFrozen = false;
    boss.isWalkingOut = true;
    for (final m in warehouseMinions) {
      m.isFrozen = false;
      m.isWalkingOut = true;
    }
  }

  void skipBossExitCutscene() {
    if (!isBossExitCutsceneActive) return;
    finishBossExitCutscene();
  }

  void finishBossExitCutscene() {
    isBossExitCutsceneActive = false;

    // Ensure boss and warehouse minions keep walking out
    boss.isWalkingOut = true;
    for (final m in warehouseMinions) {
      m.isWalkingOut = true;
    }

    // Immediately trigger mission announcement pop-up for a quick second
    isMissionPopupActive = true;
    _missionPopupTimer = 0.0;
  }

  void finishMissionPopup() {
    if (!isMissionPopupActive) return;
    isMissionPopupActive = false;

    // Movement restriction is now lifted
    hasWebbedFirstEnemy = true;

    // Enemies unfreeze and START ATTACKING THE PLAYER!
    firstGuard.isFrozen = false;
    secondGuard.isFrozen = false;
    for (int i = 2; i < harborGuards.length; i++) {
      harborGuards[i].isFrozen = false;
    }
    marksman.isFrozen = false;

    // Immediate aggro towards player
    if (firstGuard.isMounted) {
      firstGuard.patrolDirection = (player.position.x < firstGuard.position.x) ? -1.0 : 1.0;
    }
    if (secondGuard.isMounted) {
      secondGuard.patrolDirection = (player.position.x < secondGuard.position.x) ? -1.0 : 1.0;
    }
  }

  WarehousePlatform? _findPlatformAt(double x, [double? y]) {
    WarehousePlatform? best;
    double minDy = double.infinity;
    for (final p in platforms) {
      if (x >= p.position.x && x <= p.position.x + p.size.x) {
        if (y == null) return p;
        final dy = (p.position.y - y).abs();
        if (dy < minDy) {
          minDy = dy;
          best = p;
        }
      }
    }
    return best;
  }

  void _spawnDropAt(Vector2 pos, DropType type) {
    final drop = PickupDrop(
      position: pos,
      type: type,
      groundLevel: pos.y,
    );
    drop.isVisible = areCharactersVisible;
    drop.priority = 15;
    world.add(drop);
  }

  void _spawnRandomDrop() {
    final currentDrops = world.children.whereType<PickupDrop>().length;
    if (currentDrops >= maxActiveDrops) return;

    final platIdx = _random.nextInt(platforms.length);
    final plat = platforms[platIdx];
    final dropX = plat.position.x + 30.0 + _random.nextDouble() * math.max(10.0, plat.size.x - 60.0);
    final dropY = plat.position.y == dockGroundLevel
        ? (effectiveDockGround - 10.0)
        : (plat.position.y + 15.0);

    final typeRoll = _random.nextInt(3);
    final type = switch (typeRoll) {
      0 => DropType.heal,
      1 => DropType.webFluid,
      _ => DropType.shield,
    };
    _spawnDropAt(Vector2(dropX, dropY), type);
  }

  @override
  void update(double dt) {
    if (isStory2_1Active || isStory2_2Active) {
      return;
    }

    if (isFinalBossShowdown) {
      super.update(dt);
      _dropSpawnTimer += dt;
      if (_dropSpawnTimer >= 10.0) {
        _dropSpawnTimer = 0.0;
        _spawnRandomDrop();
      }

      // Emergency heal drop when player health reaches 50%
      if (!_hasSpawnedEmergencyHeal && player.health <= (player.effectiveMaxHealth * 0.50)) {
        _hasSpawnedEmergencyHeal = true;
        final dropX = (player.position.x + (player.isFacingRight ? 90.0 : -90.0)).clamp(250.0, 1950.0);
        _spawnDropAt(Vector2(dropX, effectiveDockGround - 10.0), DropType.heal);
      }

      if (player.position.y >= mapHeight - 4.0 && player.state != SpideyState.swinging) {
        _handleWaterFall();
      }
      if (player.state != SpideyState.swinging) {
        if (isLeftPressed && !isRightPressed) {
          player.move(-1.0);
        } else if (isRightPressed && !isLeftPressed) {
          player.move(1.0);
        } else if (!isLeftPressed && !isRightPressed && player.state == SpideyState.running) {
          player.move(0.0);
        }
      }
      _updateCamera(dt);
      return;
    }

    super.update(dt);

    // Handle cinematic camera pan sequence at startup
    if (isCameraIntroActive) {
      _introTimer += dt;
      if (_introTimer >= totalIntroDuration) {
        skipIntro();
      }
      _updateCamera(dt);
      return;
    }

    // Handle boss exit cutscene after Story 2.2: camera moves to boss moving right and disappearing
    if (isBossExitCutsceneActive) {
      _bossExitTimer += dt;
      if (_bossExitTimer >= totalBossExitDuration) {
        finishBossExitCutscene();
      }
      _updateCamera(dt);
      return;
    }

    // Handle quick mission announcement pop-up
    if (isMissionPopupActive) {
      _missionPopupTimer += dt;
      if (_missionPopupTimer >= missionPopupDuration) {
        finishMissionPopup();
      }
      _updateCamera(dt);
      return;
    }

    if (!hasTriggeredStory2_1) {
      // After moving camera to boss, when player moves, Story 2.1 triggers
      if (isLeftPressed || isRightPressed || player.velocity.x.abs() > 5.0 || player.velocity.y.abs() > 5.0) {
        triggerStory2_1();
        return;
      }
    }

    // Check if either of first 2 guards was webbed or damaged to trigger Story 2.2
    if (!hasTriggeredStory2_2 && hasTriggeredStory2_1 && !isStory2_1Active) {
      if (firstGuard.health < ViperGuard.maxHp ||
          secondGuard.health < ViperGuard.maxHp ||
          firstGuard.isDefeated ||
          secondGuard.isDefeated) {
        triggerStory2_2();
        return;
      }
      if (hasUsedSkillToTriggerStory2_2) {
        _skillHitWaitTimer += dt;
        if (_skillHitWaitTimer >= 1.5) {
          triggerStory2_2();
          return;
        }
      }
    }

    _dropSpawnTimer += dt;
    if (_dropSpawnTimer >= 10.0) {
      _dropSpawnTimer = 0.0;
      _spawnRandomDrop();
    }

    // Water pit fall check: Spidey plunges to bottom of harbor water before respawning
    if (player.position.y >= mapHeight - 4.0 && player.state != SpideyState.swinging) {
      _handleWaterFall();
    }

    // Horizontal movement during normal gameplay
    if (!isCameraIntroActive && player.state != SpideyState.swinging) {
      if (isAwaitingSkillAfterStory2_1) {
        player.move(0.0);
        player.velocity.x = 0;
        if (player.state == SpideyState.running) {
          player.state = SpideyState.idle;
        }
      } else if (isLeftPressed && !isRightPressed) {
        player.move(-1.0);
      } else if (isRightPressed && !isLeftPressed) {
        player.move(1.0);
      } else if (!isLeftPressed && !isRightPressed && player.state == SpideyState.running) {
        player.move(0.0);
      }
    }

    // Limit player movement to starting dock perimeter (x <= 132.0) until mission starts after Story 2.2
    if (!hasWebbedFirstEnemy) {
      if (player.position.x > startX + maxStartPerimeter) {
        player.position.x = startX + maxStartPerimeter;
        if (player.velocity.x > 0) player.velocity.x = 0;
      }
      if (player.position.x < 35.0) {
        player.position.x = 35.0;
        if (player.velocity.x < 0) player.velocity.x = 0;
      }
    }

    // Check mission completion (all guards defeated and player follows boss into Warehouse B7)
    checkMissionCompletion();

    _updateCamera(dt);
  }

  void _handleWaterFall() {
    // Respawn Spidey at Green Arrow start dock
    player.position = Vector2(startX, effectiveDockGround);
    player.velocity = Vector2.zero();
    player.isGrounded = true;
    player.currentPlatform = platforms.first;
    player.state = SpideyState.idle;
    player.takeDamage(10); // 1 heart penalty
    AudioManager.instance.playWebShoot();
  }

  void _updateCamera(double dt) {
    final baseStreetZoom = responsiveStreetZoom(size.y);
    final baseSwingZoom = responsiveSwingZoom(size.y);
    final isSwinging = (player.state == SpideyState.swinging);

    if (isSwinging) {
      if (!_wasSwingingLastFrame) {
        _currentSwingZoomTarget = camera.viewfinder.zoom;
      }
      _currentSwingZoomTarget = math.max(
        baseSwingZoom,
        _currentSwingZoomTarget - (dt * 1.15),
      );
    } else {
      _currentSwingZoomTarget = baseStreetZoom;
    }
    _wasSwingingLastFrame = isSwinging;

    final targetZoom = _currentSwingZoomTarget;
    final zoomSpeed = isSwinging ? 2.2 : 1.6;
    camera.viewfinder.zoom += (targetZoom - camera.viewfinder.zoom) * (zoomSpeed * dt).clamp(0.0, 1.0);

    final targetAnchorY = isSwinging ? 0.65 : 0.72;
    final currentAnchorY = camera.viewfinder.anchor.y;
    final newAnchorY = currentAnchorY + (targetAnchorY - currentAnchorY) * (2.0 * dt).clamp(0.0, 1.0);
    camera.viewfinder.anchor = Anchor(0.5, newAnchorY);

    final zoom = math.max(0.1, camera.viewfinder.zoom);
    final minCamX = (camera.viewfinder.anchor.x * size.x) / zoom;
    final maxCamX = mapWidth - ((1.0 - camera.viewfinder.anchor.x) * size.x) / zoom;

    final minCamY = (camera.viewfinder.anchor.y * size.y) / zoom;
    final maxCamY = mapHeight - ((1.0 - camera.viewfinder.anchor.y) * size.y) / zoom;

    double focusX;
    double focusY;

    if (isCameraIntroActive) {
      final t = _introTimer;
      final bossX = boss.position.x; // 1911.0
      if (t < panToBossDuration) {
        // Pan from player (startX = 62) to boss (1911)
        final r = (t / panToBossDuration).clamp(0.0, 1.0);
        final smoothR = (1.0 - math.cos(r * math.pi)) / 2.0;
        focusX = startX + (bossX - startX) * smoothR;
        focusY = effectiveDockGround;
      } else if (t < panToBossDuration + holdOnBossDuration) {
        // Hold focus on boss in warehouse
        focusX = bossX;
        focusY = effectiveDockGround;
      } else {
        // Pan back from boss to player
        final r = ((t - (panToBossDuration + holdOnBossDuration)) / panBackDuration).clamp(0.0, 1.0);
        final smoothR = (1.0 - math.cos(r * math.pi)) / 2.0;
        focusX = bossX + (startX - bossX) * smoothR;
        focusY = effectiveDockGround;
      }
    } else if (isBossExitCutsceneActive) {
      final t = _bossExitTimer;
      final playerX = player.position.x;
      const warehouseExitX = 2020.0;
      if (t < bossExitPanDuration) {
        // Pan camera from player to boss in warehouse
        final r = (t / bossExitPanDuration).clamp(0.0, 1.0);
        final smoothR = (1.0 - math.cos(r * math.pi)) / 2.0;
        focusX = playerX + (warehouseExitX - playerX) * smoothR;
        focusY = effectiveDockGround;
      } else if (t < bossExitPanDuration + bossWalkDuration) {
        // Hold focus on boss as they run to the right side and disappear into the warehouse
        focusX = boss.isMounted ? boss.position.x.clamp(1900.0, 2150.0) : warehouseExitX;
        focusY = effectiveDockGround;
      } else {
        // Pan camera smoothly back to player
        final r = ((t - (bossExitPanDuration + bossWalkDuration)) / bossExitPanBackDuration).clamp(0.0, 1.0);
        final smoothR = (1.0 - math.cos(r * math.pi)) / 2.0;
        focusX = warehouseExitX + (playerX - warehouseExitX) * smoothR;
        focusY = effectiveDockGround;
      }
    } else {
      focusX = player.position.x;
      focusY = player.position.y - 20.0;
    }

    final camX = minCamX >= maxCamX
        ? mapWidth * 0.5
        : focusX.clamp(minCamX, maxCamX);

    final camY = minCamY >= maxCamY
        ? mapHeight * 0.5
        : focusY.clamp(minCamY, maxCamY);

    camera.viewfinder.position = Vector2(camX, camY);
  }

  // Touch and Keyboard Controls
  void startMoveLeft() {
    if (isCameraIntroActive) {
      skipIntro();
      return;
    }
    if (isBossExitCutsceneActive) {
      skipBossExitCutscene();
      return;
    }
    if (isMissionPopupActive) {
      finishMissionPopup();
      return;
    }
    if (isStory2_1Active || isStory2_2Active) return;
    if (!hasTriggeredStory2_1) {
      triggerStory2_1();
      return;
    }
    if (isMovementLockedAwaitingSkill1) return;
    isLeftPressed = true;
    player.move(-1.0);
  }

  void startMoveRight() {
    if (isCameraIntroActive) {
      skipIntro();
      return;
    }
    if (isBossExitCutsceneActive) {
      skipBossExitCutscene();
      return;
    }
    if (isMissionPopupActive) {
      finishMissionPopup();
      return;
    }
    if (isStory2_1Active || isStory2_2Active) return;
    if (!hasTriggeredStory2_1) {
      triggerStory2_1();
      return;
    }
    if (isMovementLockedAwaitingSkill1) return;
    isRightPressed = true;
    player.move(1.0);
  }

  void stopMove() {
    isLeftPressed = false;
    isRightPressed = false;
    player.move(0.0);
  }

  void jump() {
    if (isCameraIntroActive) {
      skipIntro();
      return;
    }
    if (isBossExitCutsceneActive) {
      skipBossExitCutscene();
      return;
    }
    if (isMissionPopupActive) {
      finishMissionPopup();
      return;
    }
    if (isStory2_1Active || isStory2_2Active) return;
    if (!hasTriggeredStory2_1) {
      triggerStory2_1();
      return;
    }
    if (isMovementLockedAwaitingSkill1) return;
    player.jump();
  }

  void dropDownPlatform() {
    if (isCameraIntroActive) {
      skipIntro();
      return;
    }
    if (isBossExitCutsceneActive) {
      skipBossExitCutscene();
      return;
    }
    if (isMissionPopupActive) {
      finishMissionPopup();
      return;
    }
    if (isStory2_1Active || isStory2_2Active) return;
    if (!hasTriggeredStory2_1) {
      triggerStory2_1();
      return;
    }
    if (isMovementLockedAwaitingSkill1) return;
    player.dropDownPlatform();
  }

  void punch() {
    if (isCameraIntroActive) {
      skipIntro();
      return;
    }
    if (isBossExitCutsceneActive) {
      skipBossExitCutscene();
      return;
    }
    if (isMissionPopupActive) {
      finishMissionPopup();
      return;
    }
    if (isStory2_1Active || isStory2_2Active) return;
    if (isAwaitingSkillAfterStory2_1) return;
    player.punch();
  }

  void kick() {
    if (isCameraIntroActive) {
      skipIntro();
      return;
    }
    if (isBossExitCutsceneActive) {
      skipBossExitCutscene();
      return;
    }
    if (isMissionPopupActive) {
      finishMissionPopup();
      return;
    }
    if (isStory2_1Active || isStory2_2Active) return;
    if (isAwaitingSkillAfterStory2_1) return;
    player.kick();
  }

  void useSkill() {
    if (isCameraIntroActive) {
      skipIntro();
      return;
    }
    if (isBossExitCutsceneActive) {
      skipBossExitCutscene();
      return;
    }
    if (isMissionPopupActive) {
      finishMissionPopup();
      return;
    }
    if (isStory2_1Active || isStory2_2Active) return;
    if (isAwaitingSkillAfterStory2_1) {
      hasUsedSkillToTriggerStory2_2 = true;
      _skillHitWaitTimer = 0.0;
      player.isFacingRight = true;
      player.useSkill1();
      AudioManager.instance.playWebShoot();
      // Wait for web shot to hit enemy 1 before triggering Story 2.2!
      return;
    }
    player.useSkill1();
  }

  @override
  void onPointerMove(PointerMoveEvent event) {
    super.onPointerMove(event);
    lastPointerScreenPosition = event.localPosition.clone();
    lastPointerWorldPosition = camera.globalToLocal(event.localPosition);
  }

  @override
  void onTapDown(TapDownEvent event) {
    super.onTapDown(event);
    if (isStory2_1Active || isStory2_2Active) return;
    if (isCameraIntroActive) {
      skipIntro();
      return;
    }
    if (isBossExitCutsceneActive) {
      skipBossExitCutscene();
      return;
    }
    if (isMissionPopupActive) {
      finishMissionPopup();
      return;
    }
    if (!hasTriggeredStory2_1) {
      triggerStory2_1();
      return;
    }
    if (isAwaitingSkillAfterStory2_1) return;

    lastPointerScreenPosition = event.localPosition.clone();
    final worldPoint = camera.globalToLocal(event.localPosition);
    lastPointerWorldPosition = worldPoint;

    // Chapter 5: When tapping/holding the flying boss, web pulls him to the ground for 3s (5s cooldown)
    if (isFinalBossShowdown && boss.canBePulledDown) {
      final bossCenter = Vector2(boss.position.x, boss.position.y - boss.size.y * 0.5);
      if ((worldPoint - bossCenter).length < 120.0) {
        final pulled = boss.pullDownByWeb(player);
        if (pulled) {
          player.shootWeb(bossCenter);
          return;
        }
      }
    }

    // Attach swing hold wherever mouse or screen was clicked
    if (player.state == SpideyState.swinging) {
      player.releaseWeb(withBoost: true);
    }
    player.shootWeb(worldPoint);
  }

  @override
  void onTapUp(TapUpEvent event) {
    super.onTapUp(event);
    if (player.state == SpideyState.swinging) {
      player.releaseWeb(withBoost: true);
    }
  }

  @override
  void onTapCancel(TapCancelEvent event) {
    super.onTapCancel(event);
    if (player.state == SpideyState.swinging) {
      player.releaseWeb(withBoost: true);
    }
  }

  void onSwingDown() {
    if (isCameraIntroActive) {
      skipIntro();
      return;
    }
    if (isBossExitCutsceneActive) {
      skipBossExitCutscene();
      return;
    }
    if (isMissionPopupActive) {
      finishMissionPopup();
      return;
    }
    if (isStory2_1Active || isStory2_2Active) return;
    if (isAwaitingSkillAfterStory2_1) return;
    if (player.state == SpideyState.swinging) {
      player.releaseWeb(withBoost: true);
    }

    // Chapter 5: When pressing swing near flying boss, web pulls him to the ground for 3s
    if (isFinalBossShowdown && boss.canBePulledDown) {
      final bossCenter = Vector2(boss.position.x, boss.position.y - boss.size.y * 0.5);
      final dist = (player.position - boss.position).length;
      if (dist < 520.0) {
        final pulled = boss.pullDownByWeb(player);
        if (pulled) {
          player.shootWeb(bossCenter);
          return;
        }
      }
    }

    _attachSwingAnchorOrPointed();
  }

  void onSwingUp() {
    if (player.state == SpideyState.swinging) {
      player.releaseWeb(withBoost: true);
    }
  }

  void shootWebAhead() {
    if (isCameraIntroActive) {
      skipIntro();
      return;
    }
    if (isBossExitCutsceneActive) {
      skipBossExitCutscene();
      return;
    }
    if (isMissionPopupActive) {
      finishMissionPopup();
      return;
    }
    if (isStory2_1Active || isStory2_2Active) return;
    if (isAwaitingSkillAfterStory2_1) return;
    if (player.state == SpideyState.swinging) {
      player.releaseWeb(withBoost: true);
      return;
    }
    _attachSwingAnchorOrPointed();
  }

  void _attachSwingAnchorOrPointed() {
    Vector2? target;
    if (lastPointerScreenPosition != null) {
      target = camera.globalToLocal(lastPointerScreenPosition!);
    } else if (lastPointerWorldPosition != null) {
      target = lastPointerWorldPosition;
    }
    if (target != null) {
      player.shootWeb(target);
    } else {
      _attachNearestWebAnchor();
    }
  }

  void _attachNearestWebAnchor() {
    WebAnchorPoint? bestAnchor;
    double bestScore = double.infinity;
    final dir = player.isFacingRight ? 1.0 : -1.0;

    for (final a in anchors) {
      final dx = a.position.x - player.position.x;
      final dy = a.position.y - player.position.y;
      if (dy >= -20) continue;

      final dist = math.sqrt(dx * dx + dy * dy);
      if (dist < 20.0 || dist > 210.0) continue;

      final isForward = (dx * dir) > -30.0;
      final score = dist - (isForward ? 70.0 : 0.0);
      if (score < bestScore) {
        bestScore = score;
        bestAnchor = a;
      }
    }

    if (bestAnchor != null) {
      player.shootWeb(bestAnchor.position.clone());
    } else {
      final fallbackX = player.position.x + (player.isFacingRight ? 50.0 : -50.0);
      final fallbackY = math.max(60.0, player.position.y - 95.0);
      player.shootWeb(Vector2(fallbackX, fallbackY));
    }
  }

  void checkMissionCompletion() {
    if (hasCompleted) return;
    if (defeatedEnemies >= totalEnemiesToDefeat) {
      // Once all harbor enemies are defeated, Spidey follows the boss into Warehouse B7
      if (player.position.x >= 2040.0) {
        hasCompleted = true;
        AudioManager.instance.playWebShoot();
        Future.delayed(const Duration(milliseconds: 1000), () {
          onMissionComplete?.call();
        });
      }
    }
  }

  @override
  KeyEventResult onKeyEvent(KeyEvent event, Set<LogicalKeyboardKey> keysPressed) {
    if (isStory2_1Active || isStory2_2Active) {
      return KeyEventResult.ignored;
    }

    if (isCameraIntroActive && event is KeyDownEvent) {
      skipIntro();
      return KeyEventResult.handled;
    }

    if (isBossExitCutsceneActive && event is KeyDownEvent) {
      skipBossExitCutscene();
      return KeyEventResult.handled;
    }

    if (isMissionPopupActive && event is KeyDownEvent) {
      finishMissionPopup();
      return KeyEventResult.handled;
    }

    if (isBossExitCutsceneActive || isMissionPopupActive) {
      return KeyEventResult.ignored;
    }

    if (!hasTriggeredStory2_1 && event is KeyDownEvent) {
      triggerStory2_1();
      return KeyEventResult.handled;
    }

    if (isMovementLockedAwaitingSkill1) {
      isLeftPressed = false;
      isRightPressed = false;
      if (event is KeyDownEvent && event.logicalKey == LogicalKeyboardKey.keyL) {
        useSkill();
        return KeyEventResult.handled;
      }
      return KeyEventResult.ignored;
    }

    isLeftPressed = keysPressed.contains(LogicalKeyboardKey.keyA) ||
        keysPressed.contains(LogicalKeyboardKey.arrowLeft);
    isRightPressed = keysPressed.contains(LogicalKeyboardKey.keyD) ||
        keysPressed.contains(LogicalKeyboardKey.arrowRight);

    if (event is KeyDownEvent) {
      if (event.logicalKey == LogicalKeyboardKey.keyW ||
          event.logicalKey == LogicalKeyboardKey.arrowUp ||
          event.logicalKey == LogicalKeyboardKey.space) {
        player.jump();
        return KeyEventResult.handled;
      }

      if (event.logicalKey == LogicalKeyboardKey.keyS ||
          event.logicalKey == LogicalKeyboardKey.arrowDown) {
        dropDownPlatform();
        return KeyEventResult.handled;
      }

      if (event.logicalKey == LogicalKeyboardKey.keyJ) {
        player.punch();
        return KeyEventResult.handled;
      }

      if (event.logicalKey == LogicalKeyboardKey.keyK) {
        player.kick();
        return KeyEventResult.handled;
      }

      if (event.logicalKey == LogicalKeyboardKey.keyL) {
        useSkill();
        return KeyEventResult.handled;
      }

      if (event.logicalKey == LogicalKeyboardKey.keyU) {
        onSwingDown();
        return KeyEventResult.handled;
      }
    }

    if (event is KeyUpEvent) {
      if (event.logicalKey == LogicalKeyboardKey.keyU) {
        onSwingUp();
        return KeyEventResult.handled;
      }
    }

    return KeyEventResult.ignored;
  }
}

class _GuardSpawn {
  final Vector2 pos;
  final double range;
  const _GuardSpawn({required this.pos, required this.range});
}
