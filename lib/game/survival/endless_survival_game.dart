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
import 'package:spideyhood/game/story/harbor_background.dart';
import 'package:spideyhood/game/story/warehouse_background.dart';
import 'package:spideyhood/game/story/warehouse_platform.dart';

enum EndlessMapType {
  warehouse,
  harbor,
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

  // Wave progression
  int currentWave = 1;
  int totalEnemiesInWave = 0;
  int defeatedEnemiesInWave = 0;
  int totalEnemiesDefeated = 0;
  bool isWaveCleared = false;
  bool isTransitioningWave = false;
  bool isGameOver = false;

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

    // 1. Initialize Player
    player = Spidey(
      position: Vector2(200, 496.0),
      groundLevel: 496.0,
      isGodMode: false,
    );
    player.maxHearts = 5;
    player.health = 5;
    player.allowHealthRegen = true;
    player.maxWebDistanceOverride = 850.0;
    player.swingCooldownMax = 0.0;
    player.swingReleaseFactor = 0.60;
    player.priority = 25;
    world.add(player);

    // 2. Setup initial map (Wave 1: Abandoned Warehouse)
    _setupMap(EndlessMapType.warehouse);

    // 3. Spawn first wave
    _spawnWaveEnemies();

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

  /// Sets up environment background, platforms, and sky anchors for the chosen map.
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

      // Elevated Industrial Catwalks
      final p1 = WarehousePlatform(position: Vector2(10, 320), size: Vector2(360, 20));
      final p2 = WarehousePlatform(position: Vector2(610, 365), size: Vector2(680, 20));
      platforms.addAll([p1, p2]);
      world.add(p1);
      world.add(p2);

      // Web anchors along rafters
      final rafterXs = [140.0, 320.0, 520.0, 720.0, 920.0, 1120.0, 1320.0, 1520.0, 1720.0, 1920.0];
      for (int i = 0; i < rafterXs.length; i++) {
        final y = 115.0 + (i % 2 == 0 ? 0.0 : 25.0);
        final a = WebAnchorPoint(position: Vector2(rafterXs[i], y));
        anchors.add(a);
        world.add(a);
      }
    } else {
      // Map 2: Manhattan Harbor (2172 x 724)
      currentMapWidth = HarborBackground.mapWidth;
      currentMapHeight = HarborBackground.mapHeight;
      currentGroundLevel = 631.0;

      final bg = HarborBackground();
      bg.priority = -10;
      currentBackground = bg;
      world.add(bg);

      // Container elevated platforms
      final p1 = WarehousePlatform(position: Vector2(520, 571), size: Vector2(240, 20));
      final p2 = WarehousePlatform(position: Vector2(980, 571), size: Vector2(220, 20));
      final p3 = WarehousePlatform(position: Vector2(1440, 521), size: Vector2(240, 20));
      platforms.addAll([p1, p2, p3]);
      world.add(p1);
      world.add(p2);
      world.add(p3);

      // Web anchors across harbor crane trusses & overhead wires
      final harborXs = [160.0, 360.0, 560.0, 780.0, 1000.0, 1220.0, 1440.0, 1660.0, 1880.0, 2040.0];
      for (int i = 0; i < harborXs.length; i++) {
        final y = 220.0 + (i % 2 == 0 ? 0.0 : 35.0);
        final a = WebAnchorPoint(position: Vector2(harborXs[i], y));
        anchors.add(a);
        world.add(a);
      }
    }

    // Reposition and ground player safely
    player.groundLevel = currentGroundLevel;
    player.position = Vector2(220.0, currentGroundLevel);
    player.velocity = Vector2.zero();
    player.isGrounded = true;
    player.state = SpideyState.idle;
  }

  /// Spawns a unique, scaled combination of enemies for the current wave.
  void _spawnWaveEnemies() {
    isWaveCleared = false;
    defeatedEnemiesInWave = 0;

    // Clean up any remaining previous enemies
    for (final e in activeEnemies) {
      e.removeFromParent();
    }
    activeEnemies.clear();

    final enemiesToSpawn = <Component>[];
    final ground = currentGroundLevel;

    if (currentWave == 1) {
      // Wave 1: Syndicate Enforcers (Minion Guard, Minion with Gun, Big Minion Brute)
      totalEnemiesInWave = 3;
      enemiesToSpawn.add(_createGuard(Vector2(650, ground), 110));
      enemiesToSpawn.add(_createGunner(Vector2(1050, ground)));
      enemiesToSpawn.add(_createBigMinion(Vector2(1450, ground), 80));
    } else if (currentWave == 2) {
      // Wave 2: 2 Minions + 1 Gunner + 1 Big Minion
      totalEnemiesInWave = 4;
      enemiesToSpawn.add(_createGuard(Vector2(600, ground), 110));
      enemiesToSpawn.add(_createGunner(Vector2(950, ground)));
      enemiesToSpawn.add(_createGuard(Vector2(1300, ground), 110));
      enemiesToSpawn.add(_createBigMinion(Vector2(1650, ground), 80));
    } else if (currentWave == 3) {
      // Wave 3: Boss Encounter (Viper Boss + Big Minion + Minion with Gun)
      totalEnemiesInWave = 3;
      enemiesToSpawn.add(
        ViperBoss(
          position: Vector2(1000, ground),
          groundLevel: ground,
          standingOffsetY: currentMap == EndlessMapType.harbor ? 58.0 : 0.0,
          initialBossState: BossState.combat,
          escapesAtLowHealth: false,
          isAggroEnabled: true,
          canEvolveToFlying: false,
          onDefeated: _onEnemyDefeated,
        ),
      );
      enemiesToSpawn.add(_createBigMinion(Vector2(600, ground), 80));
      enemiesToSpawn.add(_createGunner(Vector2(1500, ground)));
    } else if (currentWave == 4) {
      // Wave 4: 2 Big Minions + 2 Guards + 1 Gunner
      totalEnemiesInWave = 5;
      enemiesToSpawn.add(_createBigMinion(Vector2(600, ground), 80));
      enemiesToSpawn.add(_createGuard(Vector2(950, ground), 100));
      enemiesToSpawn.add(_createGunner(Vector2(1250, ground)));
      enemiesToSpawn.add(_createGuard(Vector2(1550, ground), 100));
      enemiesToSpawn.add(_createBigMinion(Vector2(1850, ground), 80));
    } else if (currentWave % 3 == 0 || currentWave % 5 == 0) {
      // Boss Waves (Wave 3, 5, 6, 9, 10...): Viper Boss + Big Minions + Gunner Squad!
      final isEvolveAllowed = currentWave >= 6;
      totalEnemiesInWave = 4;
      enemiesToSpawn.add(
        ViperBoss(
          position: Vector2(1100, ground),
          groundLevel: ground,
          standingOffsetY: currentMap == EndlessMapType.harbor ? 58.0 : 0.0,
          initialBossState: BossState.combat,
          escapesAtLowHealth: false,
          isAggroEnabled: true,
          canEvolveToFlying: isEvolveAllowed,
          onDefeated: _onEnemyDefeated,
        ),
      );
      enemiesToSpawn.add(_createBigMinion(Vector2(700, ground), 80));
      enemiesToSpawn.add(_createGunner(Vector2(1450, ground)));
      enemiesToSpawn.add(_createGuard(Vector2(1750, ground), 100));
    } else {
      // Scaling dynamic waves: Rich mix of Big Minion, Minion with Gun, and Viper Guard!
      final count = (4 + (currentWave * 0.55)).clamp(5, 10).toInt();
      totalEnemiesInWave = count;
      final step = (currentMapWidth - 500.0) / count;
      for (int i = 0; i < count; i++) {
        final posX = 400.0 + (i * step) + (_random.nextDouble() * 40.0 - 20.0);
        if (i % 3 == 0) {
          // Big minion heavy brute
          enemiesToSpawn.add(_createBigMinion(Vector2(posX, ground), 80.0));
        } else if (i % 3 == 1) {
          // Minion with plasma gun
          enemiesToSpawn.add(_createGunner(Vector2(posX, ground)));
        } else {
          // Viper syndicate guard minion
          enemiesToSpawn.add(_createGuard(Vector2(posX, ground), 100.0));
        }
      }
    }

    for (final e in enemiesToSpawn) {
      activeEnemies.add(e);
      world.add(e);
    }

    onWaveChanged?.call();
  }

  ViperGuard _createGuard(Vector2 pos, double range) {
    return ViperGuard(
      position: pos,
      patrolRange: range,
      groundLevel: currentGroundLevel,
      standingOffsetY: currentMap == EndlessMapType.harbor ? 58.0 : 0.0,
      onDefeated: _onEnemyDefeated,
    );
  }

  MinionWithGun _createGunner(Vector2 pos) {
    return MinionWithGun(
      position: pos,
      groundLevel: currentGroundLevel,
      minPatrolX: math.max(100.0, pos.x - 120.0),
      maxPatrolX: math.min(currentMapWidth - 100.0, pos.x + 120.0),
      standingOffsetY: currentMap == EndlessMapType.harbor ? 58.0 : 0.0,
      shootAcrossArena: true,
      onDefeated: _onEnemyDefeated,
    );
  }

  BigMinion _createBigMinion(Vector2 pos, double range) {
    return BigMinion(
      position: pos,
      patrolRange: range,
      groundLevel: currentGroundLevel,
      standingOffsetY: currentMap == EndlessMapType.harbor ? 58.0 : 0.0,
      customHp: 320,
      onDefeated: _onEnemyDefeated,
    );
  }

  void _onEnemyDefeated() {
    defeatedEnemiesInWave++;
    totalEnemiesDefeated++;
    onWaveChanged?.call();

    if (defeatedEnemiesInWave >= totalEnemiesInWave && !isWaveCleared) {
      isWaveCleared = true;
      AudioManager.instance.playWebShoot();
      onWaveCleared?.call();
    }
  }

  /// Called by the SquareMosaicTransition at midpoint (when screen is completely covered)
  /// to switch to the alternating map and spawn the next wave!
  void advanceToNextWave() {
    currentWave++;
    final nextMap = (currentWave % 2 == 1) ? EndlessMapType.warehouse : EndlessMapType.harbor;
    _setupMap(nextMap);

    // Reward player: restore 2 hearts & web fluid
    player.health = math.min(player.health + 2.0, player.effectiveMaxHealth.toDouble());
    player.webFluid = math.min(player.webFluid + 10.0, player.effectiveMaxWebFluid.toDouble());

    // Spawn regular map supply drops
    _spawnDropAt(Vector2(currentMapWidth * 0.35, currentGroundLevel), DropType.webFluid);
    _spawnDropAt(Vector2(currentMapWidth * 0.70, currentGroundLevel), DropType.heal);

    _spawnWaveEnemies();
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
