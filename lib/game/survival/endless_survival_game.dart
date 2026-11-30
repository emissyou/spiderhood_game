import 'dart:math' as math;
import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flame/game.dart';
import 'package:flutter/material.dart' hide PointerMoveEvent;
import 'package:flutter/services.dart';

import 'package:spideyhood/game/actors/enemies/big_minion.dart';
import 'package:spideyhood/game/actors/enemies/minion_with_gun.dart';
import 'package:spideyhood/game/actors/enemies/viper_boss.dart';
import 'package:spideyhood/game/actors/enemies/viper_guard.dart';
import 'package:spideyhood/game/actors/player/spidey.dart';
import 'package:spideyhood/game/components/pickup_drop.dart';
import 'package:spideyhood/game/components/web_anchor_point.dart';
import 'package:spideyhood/game/services/audio_manager.dart';
import 'package:spideyhood/game/services/story_progress_service.dart';
import 'package:spideyhood/game/story/harbor_background.dart';
import 'package:spideyhood/game/story/harbor_game.dart';
import 'package:spideyhood/game/story/warehouse_background.dart';
import 'package:spideyhood/game/story/warehouse_platform.dart';

enum EndlessMapType {
  warehouse,
  harbor,
}

enum EndlessWaveStage {
  skirmish,
  gunnerTactical,
  ambush,
  bossFinale,
}

/// Endless Wave Survival Game where the player fights relentless waves of enemies,
/// alternating between the Abandoned Warehouse and Manhattan Harbor every wave!
class EndlessSurvivalGame extends FlameGame
    with HasCollisionDetection, KeyboardEvents, TapCallbacks, PointerMoveCallbacks {
  late final Spidey player;
  final List<WebAnchorPoint> anchors = [];
  final List<WarehousePlatform> platforms = [];
  final List<Component> activeEnemies = [];
  PositionComponent? currentBackground;

  // Wave & Stage progression
  int currentWave = 1;
  EndlessWaveStage currentStage = EndlessWaveStage.skirmish;
  int totalEnemiesInWave = 0;
  int defeatedEnemiesInWave = 0;
  int totalEnemiesDefeated = 0;
  bool isWaveCleared = false;
  bool isTransitioningWave = false;
  bool isGameOver = false;

  // Ambush timed reinforcement (spawns 3 reinforcements if not defeated in time)
  double ambushReinforceTimer = 0.0;
  bool hasAmbushReinforced = false;
  static const double ambushReinforceThreshold = 8.0;

  EndlessMapType currentMap = EndlessMapType.warehouse;

  // Callbacks
  VoidCallback? onWaveChanged;
  VoidCallback? onWaveCleared;
  VoidCallback? onGameOver;
  VoidCallback? onExitToMenu;

  // Tap-to-swing targeting
  Vector2? lastPointerScreenPosition;
  Vector2? lastPointerWorldPosition;

  // Control state
  bool isLeftPressed = false;
  bool isRightPressed = false;
  double _currentSwingZoomTarget = 1.6;
  bool _wasSwingingLastFrame = false;

  // Dimensions
  double currentMapWidth = 2048.0;
  double currentMapHeight = 508.0;
  double currentGroundLevel = 496.0;

  double get effectiveEnemyGround => currentMap == EndlessMapType.harbor
      ? HarborGame.effectiveEnemyDockGround
      : 496.0;

  double get effectivePlayerGround => currentMap == EndlessMapType.harbor
      ? HarborGame.effectiveDockGround
      : 496.0;

  double get enemyGroundLevel => currentMap == EndlessMapType.harbor
      ? HarborGame.dockGroundLevel
      : 496.0;

  double get enemyStandingOffset => currentMap == EndlessMapType.harbor
      ? HarborGame.enemyStandingLevelOffset
      : 0.0;

  // Supply drops
  static const int maxActiveDrops = 3;
  double _dropSpawnTimer = 0.0;
  final math.Random _random = math.Random();

  @override
  Color backgroundColor() =>
      currentMap == EndlessMapType.warehouse ? const Color(0xFF10121A) : const Color(0xFF070B19);

  @override
  Future<void> onLoad() async {
    await super.onLoad();

    if (!AudioManager.instance.isMuted && !AudioManager.instance.isPlaying) {
      AudioManager.instance.playBgm();
    }

    // 1. Initialize Player: In endless mode, double player defense and health per user request!
    player = Spidey(
      position: Vector2(200, 496.0),
      groundLevel: 496.0,
      isGodMode: false,
    );
    player.maxHearts = 10;
    player.health = 10.0;
    player.defenseMultiplier = 2.0;
    player.allowHealthRegen = true;
    player.maxWebDistanceOverride = 850.0;
    player.swingCooldownMax = 0.0;
    player.swingReleaseFactor = 0.60;
    player.priority = 25;
    world.add(player);

    // 2. Setup initial map (Wave 1: Abandoned Warehouse)
    _setupMap(EndlessMapType.warehouse);

    // 3. Spawn first wave using phased stage progression
    _startWave();

    // 4. Initial Supply Drops
    _spawnDropAt(Vector2(400, currentGroundLevel), DropType.webFluid);
    _spawnDropAt(Vector2(1200, currentGroundLevel), DropType.heal);

    // 5. Camera Setup
    camera.viewfinder.anchor = const Anchor(0.5, 0.72);
    camera.viewfinder.zoom = _responsiveZoom(size.y);
  }

  double _responsiveZoom(double screenHeight) {
    if (screenHeight <= 0) return 1.6;
    final targetHeight = currentMap == EndlessMapType.warehouse ? 240.0 : 360.0;
    return (screenHeight / targetHeight).clamp(0.9, 2.5);
  }

  /// Sets up environment background, platforms, and sky anchors for the chosen map,
  /// matching the exact coordinates, layers, and standing levels of story mode!
  void _setupMap(EndlessMapType mapType) {
    currentMap = mapType;

    // Remove old background, platforms, and anchors
    if (currentBackground != null) {
      currentBackground!.removeFromParent();
      currentBackground = null;
    }
    for (final p in platforms) {
      p.removeFromParent();
    }
    platforms.clear();
    for (final a in anchors) {
      a.removeFromParent();
    }
    anchors.clear();

    if (mapType == EndlessMapType.warehouse) {
      // Map 1: Abandoned Warehouse (2048 x 508)
      currentMapWidth = WarehouseBackground.warehouseWidth;
      currentMapHeight = WarehouseBackground.warehouseHeight;
      currentGroundLevel = 496.0;

      final bg = WarehouseBackground();
      bg.priority = -10;
      currentBackground = bg;
      world.add(bg);

      // Elevated Industrial Catwalks matching story Warehouse
      final p1 = WarehousePlatform(position: Vector2(10, 320), size: Vector2(360, 20));
      final p2 = WarehousePlatform(position: Vector2(610, 365), size: Vector2(680, 20));
      platforms.addAll([p1, p2]);
      world.add(p1);
      world.add(p2);

      // Web anchors along rafters
      final rafterXs = [140.0, 290.0, 460.0, 630.0, 800.0, 970.0, 1140.0, 1310.0, 1480.0, 1650.0, 1820.0, 1960.0];
      for (int i = 0; i < rafterXs.length; i++) {
        final y = 110.0 + (i % 2 == 0 ? 0.0 : 25.0);
        final a = WebAnchorPoint(position: Vector2(rafterXs[i], y));
        anchors.add(a);
        world.add(a);
      }

      // Reposition and ground player safely in Warehouse
      player.groundLevel = currentGroundLevel;
      player.standingOffsetY = 0.0;
      player.position = Vector2(200.0, currentGroundLevel);
      player.velocity = Vector2.zero();
      player.isGrounded = true;
      player.state = SpideyState.idle;
    } else {
      // Map 2: Manhattan Harbor (2172 x 724)
      currentMapWidth = HarborGame.mapWidth;
      currentMapHeight = HarborGame.mapHeight;
      currentGroundLevel = HarborGame.effectiveDockGround;

      final bg = HarborBackground();
      bg.priority = -10;
      currentBackground = bg;
      world.add(bg);

      // Copy exact platform geometry from HarborGame (dock at 580, container stacks at 518/520/471)
      platforms.addAll([
        WarehousePlatform(
          position: Vector2(0, HarborGame.dockGroundLevel),
          size: Vector2(HarborGame.mapWidth, HarborGame.mapHeight - HarborGame.dockGroundLevel),
          isVisible: false,
          priority: 10,
          label: 'MAIN WATERFRONT DOCK',
        ),
        WarehousePlatform(
          position: Vector2(513, 518),
          size: Vector2(166, 62),
          isVisible: false,
          priority: 10,
          label: 'CONTAINER 1 (BLUE BOX)',
        ),
        WarehousePlatform(
          position: Vector2(965, 520),
          size: Vector2(119, 60),
          isVisible: false,
          priority: 10,
          label: 'CONTAINER 2 (UNDER CRANE)',
        ),
        WarehousePlatform(
          position: Vector2(1137, 518),
          size: Vector2(57, 62),
          isVisible: false,
          priority: 10,
          label: 'L1 LEFT STEP',
        ),
        WarehousePlatform(
          position: Vector2(1194, 518),
          size: Vector2(246, 62),
          isVisible: false,
          priority: 10,
          label: 'L1 BASE (UNDER HIGHEST)',
        ),
        WarehousePlatform(
          position: Vector2(1440, 518),
          size: Vector2(34, 62),
          isVisible: false,
          priority: 10,
          label: 'L1 CENTER GAP',
        ),
        WarehousePlatform(
          position: Vector2(1474, 518),
          size: Vector2(110, 62),
          isVisible: false,
          priority: 10,
          label: 'L1 BASE (UNDER RED)',
        ),
        WarehousePlatform(
          position: Vector2(1584, 518),
          size: Vector2(157, 62),
          isVisible: false,
          priority: 10,
          label: 'L1 RIGHT STEP',
        ),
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

      // Web anchors across harbor crane trusses & overhead wires (exact copy of HarborGame)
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
        Vector2(260, 120),
        Vector2(700, 110),
        Vector2(1150, 100),
        Vector2(1580, 115),
        Vector2(1980, 110),
      ];
      for (final pos in anchorCoordinates) {
        final a = WebAnchorPoint(position: pos);
        anchors.add(a);
        world.add(a);
      }

      // Reposition and ground player safely on dock with harbor standing offset
      player.groundLevel = HarborGame.dockGroundLevel;
      player.standingOffsetY = HarborGame.standingLevelOffset;
      player.position = Vector2(220.0, HarborGame.effectiveDockGround);
      player.velocity = Vector2.zero();
      player.isGrounded = true;
      player.currentPlatform = platforms.first;
      player.state = SpideyState.idle;
    }
  }

  void _clearActiveEnemies() {
    for (final e in activeEnemies) {
      e.removeFromParent();
    }
    activeEnemies.clear();
  }

  /// Initiates the phased multi-stage wave flow.
  void _startWave() {
    isWaveCleared = false;
    defeatedEnemiesInWave = 0;
    totalEnemiesInWave = 0;
    _clearActiveEnemies();
    _startSkirmishStage();
  }

  /// STAGE 1: Skirmish (Wave 1: 3 enemies spawn).
  void _startSkirmishStage() {
    currentStage = EndlessWaveStage.skirmish;
    final count = 3 + (currentWave - 1);
    final isHarbor = (currentMap == EndlessMapType.harbor);

    for (int i = 0; i < count; i++) {
      Vector2 spawnPos;
      if (isHarbor) {
        if (i == 0) {
          spawnPos = Vector2(650, effectiveEnemyGround);
        } else if (i == 1) {
          spawnPos = Vector2(1020, 520 + enemyStandingOffset);
        } else if (i == 2) {
          spawnPos = Vector2(1450, effectiveEnemyGround);
        } else {
          spawnPos = Vector2(500.0 + (i * 240.0), effectiveEnemyGround);
        }
      } else {
        if (i == 0) {
          spawnPos = Vector2(300, 320);
        } else if (i == 1) {
          spawnPos = Vector2(850, 365);
        } else if (i == 2) {
          spawnPos = Vector2(1450, 496.0);
        } else {
          spawnPos = Vector2(600.0 + (i * 220.0), 496.0);
        }
      }

      // Ensure Big Minion spawns in skirmish starting from Wave 1!
      if (i == 2 || (i > 2 && i % 2 == 0)) {
        _spawnEnemy(_createBigMinion(spawnPos, 80));
      } else {
        _spawnEnemy(_createGuard(spawnPos, 100));
      }
    }

    onWaveChanged?.call();
  }

  /// STAGE 2: Gunner Tactical (When 3 are defeated, 1 Minion with gun + 1 normal enemy spawn).
  void _startGunnerStage() {
    currentStage = EndlessWaveStage.gunnerTactical;
    final gunnerCount = 1 + ((currentWave - 1) ~/ 2);
    final normalCount = 1 + (currentWave - 1);
    final isHarbor = (currentMap == EndlessMapType.harbor);

    // Spawn Gunner(s) on tactical elevated position
    for (int g = 0; g < gunnerCount; g++) {
      final gunnerPos = isHarbor
          ? (g == 0
              ? Vector2(1020, 520 + enemyStandingOffset)
              : Vector2(1380, 471 + enemyStandingOffset))
          : (g == 0
              ? Vector2(950, 365)
              : Vector2(1500, 496.0));
      _spawnEnemy(_createGunner(gunnerPos));
    }

    // Spawn Normal / Brute minions (including Big Minion)
    for (int n = 0; n < normalCount; n++) {
      final normalPos = isHarbor
          ? Vector2(600.0 + (n * 320.0), effectiveEnemyGround)
          : Vector2(650.0 + (n * 300.0), 496.0);
      if (n == 0) {
        _spawnEnemy(_createBigMinion(normalPos, 80));
      } else {
        _spawnEnemy(_createGuard(normalPos, 110));
      }
    }

    onWaveChanged?.call();
  }

  /// STAGE 3: Ambush (3 enemies spawn again, and if not defeated after a few seconds, 3 reinforcements spawn).
  void _startAmbushStage() {
    currentStage = EndlessWaveStage.ambush;
    ambushReinforceTimer = 0.0;
    hasAmbushReinforced = false;
    final count = 3 + (currentWave - 1);
    final isHarbor = (currentMap == EndlessMapType.harbor);

    for (int i = 0; i < count; i++) {
      final spawnPos = isHarbor
          ? Vector2(550.0 + (i * 280.0), effectiveEnemyGround)
          : Vector2(500.0 + (i * 280.0), 496.0);
      if (i == 1 || (i > 1 && i % 2 == 1)) {
        _spawnEnemy(_createBigMinion(spawnPos, 80));
      } else {
        _spawnEnemy(_createGuard(spawnPos, 110));
      }
    }

    onWaveChanged?.call();
  }

  /// Spawns 3 reinforcement enemies if the player hasn't defeated the ambush in time.
  void _spawnAmbushReinforcements() {
    final isHarbor = (currentMap == EndlessMapType.harbor);
    final positions = isHarbor
        ? [
            Vector2(450, effectiveEnemyGround),
            Vector2(1100, effectiveEnemyGround),
            Vector2(1650, effectiveEnemyGround),
          ]
        : [
            Vector2(400, 496.0),
            Vector2(1000, 496.0),
            Vector2(1600, 496.0),
          ];

    for (int i = 0; i < positions.length; i++) {
      if (i == 0) {
        _spawnEnemy(_createBigMinion(positions[i], 80));
      } else if (i == 1 && currentWave >= 2) {
        _spawnEnemy(_createGunner(positions[i]));
      } else {
        _spawnEnemy(_createGuard(positions[i], 100));
      }
    }

    onWaveChanged?.call();
  }

  /// STAGE 4: Boss Finale (The final encounter of each wave is the Viper Boss!).
  void _startBossFinaleStage() {
    currentStage = EndlessWaveStage.bossFinale;
    final isHarbor = (currentMap == EndlessMapType.harbor);
    final bossPos = isHarbor
        ? Vector2(800, effectiveEnemyGround)
        : Vector2(1050, 496.0);

    final boss = _createBoss(bossPos);
    _spawnEnemy(boss);

    // Escort Big Minion brute alongside the boss
    final escortPos = isHarbor
        ? Vector2(1350, effectiveEnemyGround)
        : Vector2(1450, 496.0);
    _spawnEnemy(_createBigMinion(escortPos, 80));

    // Additional escort on higher waves
    if (currentWave >= 3) {
      final escort2Pos = isHarbor
          ? Vector2(500, effectiveEnemyGround)
          : Vector2(600, 496.0);
      _spawnEnemy(_createGunner(escort2Pos));
    }

    onWaveChanged?.call();
  }

  void _spawnEnemy(Component enemy) {
    totalEnemiesInWave++;
    activeEnemies.add(enemy);
    world.add(enemy);
  }

  ViperGuard _createGuard(Vector2 pos, double range) {
    final isHarbor = currentMap == EndlessMapType.harbor;
    late final ViperGuard guard;
    guard = ViperGuard(
      position: pos,
      patrolRange: range,
      groundLevel: isHarbor ? HarborGame.dockGroundLevel : currentGroundLevel,
      standingOffsetY: isHarbor ? HarborGame.enemyStandingLevelOffset : 0.0,
      onDefeated: () => _handleEnemyDefeated(guard),
    );
    return guard;
  }

  MinionWithGun _createGunner(Vector2 pos) {
    final isHarbor = currentMap == EndlessMapType.harbor;
    late final MinionWithGun gunner;
    gunner = MinionWithGun(
      position: pos,
      groundLevel: isHarbor ? HarborGame.dockGroundLevel : currentGroundLevel,
      minPatrolX: math.max(100.0, pos.x - 120.0),
      maxPatrolX: math.min(currentMapWidth - 100.0, pos.x + 120.0),
      standingOffsetY: isHarbor ? HarborGame.enemyStandingLevelOffset : 0.0,
      shootAcrossArena: true,
      hasShield: false, // In endless remove the shield in all enemies per user request!
      onDefeated: () => _handleEnemyDefeated(gunner),
    );
    return gunner;
  }

  BigMinion _createBigMinion(Vector2 pos, double range) {
    final isHarbor = currentMap == EndlessMapType.harbor;
    late final BigMinion brute;
    brute = BigMinion(
      position: pos,
      patrolRange: range,
      groundLevel: isHarbor ? HarborGame.dockGroundLevel : currentGroundLevel,
      standingOffsetY: isHarbor ? HarborGame.enemyStandingLevelOffset : 35.0,
      customHp: 320 + (currentWave * 25),
      onDefeated: () => _handleEnemyDefeated(brute),
    );
    return brute;
  }

  ViperBoss _createBoss(Vector2 pos) {
    final isHarbor = currentMap == EndlessMapType.harbor;
    late final ViperBoss boss;
    boss = ViperBoss(
      position: pos,
      groundLevel: isHarbor ? HarborGame.dockGroundLevel : currentGroundLevel,
      standingOffsetY: isHarbor ? HarborGame.enemyStandingLevelOffset : 0.0,
      initialBossState: BossState.combat,
      escapesAtLowHealth: false,
      isAggroEnabled: true,
      canEvolveToFlying: currentWave >= 2,
      onDefeated: () => _handleEnemyDefeated(boss),
    );
    boss.health = 500 + (currentWave * 120);
    return boss;
  }

  void _handleEnemyDefeated(Component enemy) {
    activeEnemies.remove(enemy);
    defeatedEnemiesInWave++;
    totalEnemiesDefeated++;
    onWaveChanged?.call();

    _checkStageAdvance();
  }

  void _checkStageAdvance() {
    activeEnemies.removeWhere((c) => c.isRemoving || c.isRemoved);
    if (activeEnemies.isEmpty && !isWaveCleared) {
      switch (currentStage) {
        case EndlessWaveStage.skirmish:
          _startGunnerStage();
          break;
        case EndlessWaveStage.gunnerTactical:
          _startAmbushStage();
          break;
        case EndlessWaveStage.ambush:
          _startBossFinaleStage();
          break;
        case EndlessWaveStage.bossFinale:
          _completeWave();
          break;
      }
    }
  }

  void _completeWave() {
    isWaveCleared = true;
    AudioManager.instance.playWebShoot();

    // Persist new highest wave reached
    StoryProgressService.instance.saveEndlessWave(currentWave);
    StoryProgressService.instance.saveEndlessWave(currentWave + 1);

    onWaveCleared?.call();
  }

  /// Called by the SquareMosaicTransition at midpoint (when screen is completely covered)
  /// to switch to the alternating map and spawn the next wave!
  void advanceToNextWave() {
    currentWave++;
    StoryProgressService.instance.saveEndlessWave(currentWave);

    final nextMap = (currentWave % 2 == 1) ? EndlessMapType.warehouse : EndlessMapType.harbor;
    _setupMap(nextMap);

    // Reward player: restore 3 hearts & web fluid
    player.health = math.min(player.health + 3.0, player.effectiveMaxHealth.toDouble());
    player.webFluid = math.min(player.webFluid + 10.0, player.effectiveMaxWebFluid.toDouble());

    // Spawn regular map supply drops
    _spawnDropAt(
      Vector2(currentMapWidth * 0.35, currentGroundLevel - (currentMap == EndlessMapType.harbor ? 10.0 : 0.0)),
      DropType.webFluid,
    );
    _spawnDropAt(
      Vector2(currentMapWidth * 0.70, currentGroundLevel - (currentMap == EndlessMapType.harbor ? 10.0 : 0.0)),
      DropType.heal,
    );

    _startWave();
  }

  void _spawnDropAt(Vector2 pos, DropType type) {
    final drop = PickupDrop(
      position: pos,
      type: type,
      groundLevel: pos.y,
    );
    world.add(drop);
  }

  void _spawnRandomDrop() {
    final activeDrops = world.children.whereType<PickupDrop>().length;
    if (activeDrops >= maxActiveDrops) return;

    final dropX = 200.0 + _random.nextDouble() * (currentMapWidth - 400.0);
    final typeRoll = _random.nextInt(3);
    final type = typeRoll == 0
        ? DropType.heal
        : (typeRoll == 1 ? DropType.webFluid : DropType.shield);
    _spawnDropAt(Vector2(dropX, currentGroundLevel), type);
  }

  @override
  void update(double dt) {
    super.update(dt);

    if (isGameOver) return;

    // Check player defeat
    if (player.health <= 0 && !isGameOver) {
      isGameOver = true;
      AudioManager.instance.playPunch();
      onGameOver?.call();
      return;
    }

    // Ambush timed reinforcement check: if player hasn't cleared ambush in time, spawn 3 more!
    if (currentStage == EndlessWaveStage.ambush &&
        !hasAmbushReinforced &&
        activeEnemies.isNotEmpty) {
      ambushReinforceTimer += dt;
      if (ambushReinforceTimer >= ambushReinforceThreshold) {
        hasAmbushReinforced = true;
        _spawnAmbushReinforcements();
      }
    }

    // Supply drop timer
    _dropSpawnTimer += dt;
    if (_dropSpawnTimer >= 14.0) {
      _dropSpawnTimer = 0.0;
      _spawnRandomDrop();
    }

    // Movement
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
  }

  void _updateCamera(double dt) {
    final baseZoom = _responsiveZoom(size.y);
    final isSwinging = (player.state == SpideyState.swinging);

    if (isSwinging) {
      if (!_wasSwingingLastFrame) {
        _currentSwingZoomTarget = camera.viewfinder.zoom;
      }
      _currentSwingZoomTarget = math.max(
        baseZoom * 0.85,
        _currentSwingZoomTarget - (dt * 1.0),
      );
    } else {
      _currentSwingZoomTarget = baseZoom;
    }
    _wasSwingingLastFrame = isSwinging;

    camera.viewfinder.zoom += (_currentSwingZoomTarget - camera.viewfinder.zoom) * (2.2 * dt).clamp(0.0, 1.0);

    final zoom = math.max(0.1, camera.viewfinder.zoom);
    final minCamX = (camera.viewfinder.anchor.x * size.x) / zoom;
    final maxCamX = currentMapWidth - ((1.0 - camera.viewfinder.anchor.x) * size.x) / zoom;
    final camX = minCamX >= maxCamX
        ? currentMapWidth * 0.5
        : player.position.x.clamp(minCamX, maxCamX);

    final minCamY = (camera.viewfinder.anchor.y * size.y) / zoom;
    final maxCamY = currentMapHeight - ((1.0 - camera.viewfinder.anchor.y) * size.y) / zoom;
    final camY = minCamY >= maxCamY
        ? currentMapHeight * 0.5
        : (player.position.y - 15.0).clamp(minCamY, maxCamY);

    camera.viewfinder.position = Vector2(camX, camY);
  }

  // --- Controls & Touch ---

  @override
  void onPointerMove(PointerMoveEvent event) {
    super.onPointerMove(event);
    lastPointerScreenPosition = event.localPosition.clone();
    lastPointerWorldPosition = camera.globalToLocal(event.localPosition);
  }

  @override
  void onTapDown(TapDownEvent event) {
    super.onTapDown(event);
    if (isGameOver || isTransitioningWave) return;
    lastPointerScreenPosition = event.localPosition.clone();
    final worldPoint = camera.globalToLocal(event.localPosition);
    lastPointerWorldPosition = worldPoint.clone();

    // Tap directly anywhere on screen to swing!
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

  void onLeftDown() {
    isLeftPressed = true;
    player.move(-1.0);
  }

  void onLeftUp() {
    isLeftPressed = false;
    player.move(isRightPressed ? 1.0 : 0.0);
  }

  void onRightDown() {
    isRightPressed = true;
    player.move(1.0);
  }

  void onRightUp() {
    isRightPressed = false;
    player.move(isLeftPressed ? -1.0 : 0.0);
  }

  void startMoveLeft() => onLeftDown();
  void startMoveRight() => onRightDown();
  void stopMove() {
    isLeftPressed = false;
    isRightPressed = false;
    player.move(0.0);
  }

  void jump() => player.jump();
  void dropDownPlatform() => player.dropDownPlatform();
  void punch() => player.punch();
  void kick() => player.kick();
  void useSkill() => player.useSkill1();

  void onSwingDown() {
    if (player.state != SpideyState.swinging) {
      if (lastPointerWorldPosition != null) {
        player.shootWeb(lastPointerWorldPosition!);
      } else {
        _attachNearestWebAnchor();
      }
    }
  }

  void onSwingUp() {
    if (player.state == SpideyState.swinging) {
      player.releaseWeb(withBoost: true);
    }
  }

  void shootWebAhead() {
    if (player.state == SpideyState.swinging) {
      player.releaseWeb(withBoost: true);
      return;
    }
    if (lastPointerWorldPosition != null) {
      player.shootWeb(lastPointerWorldPosition!);
    } else {
      _attachNearestWebAnchor();
    }
  }

  void _attachNearestWebAnchor() {
    WebAnchorPoint? bestAnchor;
    double bestDist = double.infinity;
    for (final a in anchors) {
      final diff = a.position - player.position;
      if (diff.y >= -20) continue;
      final dist = diff.length;
      if (dist < bestDist && dist < 650.0) {
        bestDist = dist;
        bestAnchor = a;
      }
    }

    if (bestAnchor != null) {
      player.shootWeb(bestAnchor.position.clone());
    } else {
      final fallback = Vector2(
        player.position.x + (player.isFacingRight ? 80.0 : -80.0),
        math.max(60.0, player.position.y - 120.0),
      );
      player.shootWeb(fallback);
    }
  }

  @override
  KeyEventResult onKeyEvent(KeyEvent event, Set<LogicalKeyboardKey> keysPressed) {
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

      if (event.logicalKey == LogicalKeyboardKey.keyU) {
        player.useSkill1();
        return KeyEventResult.handled;
      }

      if (event.logicalKey == LogicalKeyboardKey.keyL ||
          event.logicalKey == LogicalKeyboardKey.shiftLeft ||
          event.logicalKey == LogicalKeyboardKey.shiftRight) {
        onSwingDown();
        return KeyEventResult.handled;
      }
    }

    if (event is KeyUpEvent) {
      if (event.logicalKey == LogicalKeyboardKey.keyL ||
          event.logicalKey == LogicalKeyboardKey.shiftLeft ||
          event.logicalKey == LogicalKeyboardKey.shiftRight) {
        onSwingUp();
        return KeyEventResult.handled;
      }
    }

    return KeyEventResult.ignored;
  }
}
