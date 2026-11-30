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
import 'package:spideyhood/game/components/floating_ladder_guide.dart';
import 'package:spideyhood/game/components/ladder.dart';
import 'package:spideyhood/game/components/missile_weapon.dart';
import 'package:spideyhood/game/components/pickup_drop.dart';
import 'package:spideyhood/game/components/web_anchor_point.dart';
import 'package:spideyhood/game/config/game_config.dart';
import 'package:spideyhood/game/services/audio_manager.dart';
import 'package:spideyhood/game/story/underground_coordinate_grid.dart';
import 'package:spideyhood/game/story/underground_harbor_background.dart';
import 'package:spideyhood/game/story/warehouse_platform.dart';

/// Story Mode Part 4: Underground Harbor Inner Facility & Boss Showdown.
/// Features 3-floor facility (2172 x 724), vertical ladders, catwalks,
/// gun minions on each floor, and the final confrontation with Viper Warlord and 2 Big Minions.
class UndergroundHarborGame extends FlameGame
    with HasCollisionDetection, KeyboardEvents, TapCallbacks, PointerMoveCallbacks {
  static const double mapWidth = UndergroundHarborBackground.mapWidth; // 2172.0
  static const double mapHeight = UndergroundHarborBackground.mapHeight; // 724.0

  // Floor Y levels: platform coordinates moved down by 20px
  static const double floor1Y = 652.0; // Floor 1 Ground (was 632.0, +20)
  static const double floor2LeftY = 438.0; // Floor 2 Left (was 418.0, +20)
  static const double floor2BasinY = 491.0; // Floor 2 Basin (was 471.0, +20)
  static const double floor2RightY = 437.0; // Floor 2 Right (was 417.0, +20)
  static const double floor2EndY = 502.0; // Floor 2 Far Right (was 482.0, +20)
  static const double floor3LeftY = 261.0; // Floor 3 Left (Spidey Spawn, was 241.0, +20)
  static const double floor3CraneY = 319.0; // Floor 3 Under Crane (was 299.0, +20)
  static const double floor3CatwalkY = 289.0; // Floor 3 Catwalk (was 269.0, +20)
  static const double floor3TopY = 192.0; // Floor 3 Upper Catwalk (was 172.0, +20)
  static const double floor3LowerTierY = 330.0; // Floor 3 Lower Tier (was 310.0, +20)

  // Character and enemy standing offset: around 35px down relative to platforms
  static const double characterStandingOffsetY = 35.0;
  static const double enemyStandingOffsetY = 35.0;
  // Floor 3 enemy standing offset: moved down around 15px (50px offset)
  static const double floor3EnemyStandingOffsetY = 50.0;
  // Floor 2 enemy standing offset: moved up around 15px (45px offset)
  static const double floor2EnemyStandingOffsetY = 45.0;
  // Big Minion standing offset: moved down around 20px (55px offset) on boss floor
  static const double bigMinionStandingOffsetY = 55.0;
  // Missile Weapon standing offset: moved down around 25px further (95px from floor1Y)
  static const double missileWeaponStandingOffsetY = 95.0;

  // Spidey start at green door on Floor 3
  static const double startX = 242.0;
  static const double startY = floor3LeftY + characterStandingOffsetY; // 261.0 + 35.0 = 296.0

  // Zoomed camera settings
  static const double targetVisibleHeight = 440.0;

  static const List<String> part4Images = [
    'assets/images/story/part_4/1.png',
    'assets/images/story/part_4/2.png',
  ];
  static const List<String> part4Captions = [
    'SCENE 1: SPIDER-MAN REACHES THE DEEP FACILITY VAULT AND SPOTS THE MASSIVE SYNDICATE MISSILE WEAPON CHARGING ITS PAYLOAD.',
    'SCENE 2: VIPER WARLORD GUARDS THE LAUNCH PLATFORM! SHUT DOWN THE MISSILE WEAPON BEFORE IT CAN FIRE!',
  ];

  static const List<String> part5Images = [
    'assets/images/story/part_5/1.png',
    'assets/images/story/part_5/2.png',
  ];
  static const List<String> part5Captions = [
    'SCENE 1: THE MISSILE LAUNCH SYSTEM OVERHEATS AND DETONATES! THE WEAPON THREAT HAS BEEN NEUTRALIZED.',
    'SCENE 2: ENRAGED BY THE LOSS OF HIS PAYLOAD, VIPER WARLORD STEPS FORWARD FOR THE FINAL SHOWDOWN!',
  ];

  static const List<String> part6Images = [
    'assets/images/story/part_6/1.png',
    'assets/images/story/part_6/2.png',
  ];
  static const List<String> part6Captions = [
    'SCENE 1: CRITICALLY WOUNDED, VIPER WARLORD FLEES TOWARD THE EMERGENCY SURFACE LIFT TO ESCAPE THE FACILITY!',
    'SCENE 2: HIS TWO ENFORCERS REMAIN TO DELAY SPIDER-MAN! DEFEAT THEM AND FOLLOW THE BOSS TO THE SURFACE!',
  ];

  late final Spidey player;
  late final UndergroundHarborBackground background;
  late final ViperBoss boss;
  late final MissileWeapon missileWeapon;
  late final UndergroundCoordinateGrid coordinateGrid;

  late final Ladder ladder1;
  late final Ladder ladder2;
  late final Ladder ladder3;

  late final FloatingLadderGuide ladder1Guide;
  late final FloatingLadderGuide ladder2Guide;
  late final FloatingLadderGuide doorExitGuide;

  late final MinionWithGun g3Gun;
  late final ViperGuard g3_1;
  late final ViperGuard g3_2;

  late final MinionWithGun g2Gun;
  late final ViperGuard g2_1;
  late final ViperGuard g2_2;

  late final MinionWithGun g1Gun;
  late final ViperGuard g1_1;
  late final ViperGuard g1_2;

  BigMinion? bm1;
  BigMinion? bm2;
  BigMinion? shieldGuardian;

  String? missionNotice;
  double missionNoticeTimer = 0.0;

  void showMissionNotice(String notice, [double duration = 2.8]) {
    missionNotice = notice;
    missionNoticeTimer = duration;
  }

  bool arePlatformsVisible = false;
  bool isFullFacilityView = false;
  final List<BigMinion> bigMinions = [];
  final List<ViperGuard> guards = [];
  final List<MinionWithGun> gunMinions = [];
  final List<WarehousePlatform> platforms = [];
  final List<Ladder> ladders = [];
  final List<WebAnchorPoint> anchors = [];

  // Encounter progression state
  int lowestFloorReached = 3; // 3 = Floor 3 (top), 2 = Floor 2 (middle), 1 = Floor 1 (bottom)
  bool hasTriggeredStoryPart4 = false;
  bool isWeaponDefensePhase = false;
  bool hasWeaponShieldTriggered = false;
  bool hasHealth50DropTriggered = false;
  bool hasTriggeredStoryPart5 = false;
  bool isBossFighting = false;
  bool hasTriggeredBossFlee = false;
  bool hasTriggeredStoryPart6 = false;
  bool areEnforcersAggroed = false;
  bool hasExitedToSurface = false;
  final List<PositionComponent> activeWeaponDefenders = [];

  // Floor enemy progression checks: moving down requires clearing the current floor
  bool get areFloor3EnemiesDefeated =>
      g3Gun.isDefeated && g3_1.isDefeated && g3_2.isDefeated;

  bool get areFloor2EnemiesDefeated =>
      g2Gun.isDefeated && g2_1.isDefeated && g2_2.isDefeated;

  bool get areFloor1EnforcersDefeated =>
      bm1 != null && bm2 != null && bm1!.isDefeated && bm2!.isDefeated;

  int get floor3EnemiesRemaining =>
      (g3Gun.isDefeated ? 0 : 1) + (g3_1.isDefeated ? 0 : 1) + (g3_2.isDefeated ? 0 : 1);

  int get floor2EnemiesRemaining =>
      (g2Gun.isDefeated ? 0 : 1) + (g2_1.isDefeated ? 0 : 1) + (g2_2.isDefeated ? 0 : 1);

  // Callbacks
  VoidCallback? onMissionComplete;
  VoidCallback? onPlayerDefeated;
  VoidCallback? onRestartPart;
  VoidCallback? onExitToMenu;
  VoidCallback? onExitToSurface;

  bool hasCompleted = false;
  int defeatedEnemies = 0;
  int get totalEnemies => guards.length + gunMinions.length + bigMinions.length + 1; // +1 for boss

  // Controls
  bool isLeftPressed = false;
  bool isRightPressed = false;
  Vector2? lastPointerScreenPosition;
  Vector2? lastPointerWorldPosition;

  @override
  Color backgroundColor() => Colors.black;

  @override
  Future<void> onLoad() async {
    await super.onLoad();

    // 1. Background
    background = UndergroundHarborBackground();
    world.add(background);

    // 2. Build 3-Floor Platforms
    _setupPlatforms();

    // 2.1 Full Facility Coordinate Grid with X and Y rulers (guide lines disabled per user request)
    coordinateGrid = UndergroundCoordinateGrid(isVisible: false);
    world.add(coordinateGrid);

    // 3. Build Ladders & Floating Guides
    _setupLadders();

    // 4. Web Anchor Points across the ceiling & crane girders
    _setupAnchors();

    // 5. Spidey (Spawn on Floor 3 Green Door)
    player = Spidey(
      position: Vector2(startX, startY),
      size: Vector2(28, 48),
      groundLevel: floor1Y,
      worldWidth: mapWidth,
      standingOffsetY: characterStandingOffsetY,
      isGodMode: false,
    );
    player.maxHearts = 5;
    player.health = 5.0;
    player.damagePerHitOverride = 0.5;
    player.allowHealthRegen = true;
    player.maxWebDistanceOverride = 850.0;
    player.maxSwingDuration = null;
    player.swingCooldownMax = 0.0;
    player.swingReleaseFactor = 1.0;
    player.maxWebFluidOverride = 5;
    player.webFluid = 5.0;
    player.webFluidRegenRateOverride = 1.0 / 5.0; // 5.0s per fluid
    player.skill1CooldownMaxOverride = 1.8;
    player.skillShotHeightOffset = 32.0;
    player.isGrounded = true;
    player.currentPlatform = platforms.firstWhere((p) => p.position.y == floor3LeftY);
    player.priority = 25;
    world.add(player);

    // 6. Spawn Enemies on Each Floor
    _spawnFloorEnemies();

    // 7. Spawn Viper Warlord Boss & 2 Big Minions at Floor 1 Yellow Area (X ≈ 1900)
    _spawnBossEncounter();

    // 8. Supply Drops (Floor 3, 2, and 1 Health Drops + Utility)
    // Positioned cleanly to rest directly on top of each floor platform (lowered by 5px):
    // Floor 3 Drops (resting on floor3LeftY = 261.0 and floor3CraneY = 319.0)
    _spawnDropAt(Vector2(420, floor3LeftY + 5.0), DropType.heal, hasInfiniteLife: true);
    _spawnDropAt(Vector2(780, floor3CraneY + 5.0), DropType.webFluid, hasInfiniteLife: true);
    // Floor 2 Drops (resting on floor2BasinY = 491.0)
    _spawnDropAt(Vector2(1100, floor2BasinY + 5.0), DropType.shield, hasInfiniteLife: true);
    _spawnDropAt(Vector2(1320, floor2BasinY + 5.0), DropType.heal, hasInfiniteLife: true);
    // Floor 1 Drops (resting on floor1Y = 652.0)
    _spawnDropAt(Vector2(950, floor1Y + 5.0), DropType.heal, hasInfiniteLife: true);
    _spawnDropAt(Vector2(1650, floor1Y + 5.0), DropType.webFluid, hasInfiniteLife: true);

    // Initial mission objective banner
    showMissionNotice('MISSION: DEFEAT ALL ENEMIES AND PROCEED INTO DEEPER FLOOR', 5.0);

    // Camera
    camera.viewfinder.anchor = Anchor.center;
    final initialZoom = size.y > 0 ? (size.y / targetVisibleHeight) : 1.0;
    camera.viewfinder.zoom = initialZoom;
    _updateCamera(0.016);
  }

  void _setupPlatforms() {
    platforms.clear();

    // --- FLOOR 1 (Ground) ---
    final floor1 = WarehousePlatform(
      position: Vector2(0, floor1Y),
      size: Vector2(mapWidth, mapHeight - floor1Y),
      isElevated: false,
      isVisible: arePlatformsVisible,
      label: 'FLOOR 1 (GROUND)',
    );
    platforms.add(floor1);

    // --- FLOOR 2 (Middle) ---
    // Left tier: 0..658
    platforms.add(WarehousePlatform(
      position: Vector2(0, floor2LeftY),
      size: Vector2(658, 18),
      isElevated: true,
      isVisible: arePlatformsVisible,
      label: 'FLOOR 2 LEFT',
    ));
    // Ramp down to basin: 658..760
    platforms.add(WarehousePlatform(
      position: Vector2(658, floor2LeftY),
      size: Vector2(102, 53),
      endY: floor2BasinY,
      isElevated: true,
      isVisible: arePlatformsVisible,
      label: 'FLOOR 2 RAMP DOWN',
    ));
    // Middle Basin: 760..1470
    platforms.add(WarehousePlatform(
      position: Vector2(760, floor2BasinY),
      size: Vector2(710, 18),
      isElevated: true,
      isVisible: arePlatformsVisible,
      label: 'FLOOR 2 BASIN',
    ));
    // Ramp up to right platform: 1470..1540
    platforms.add(WarehousePlatform(
      position: Vector2(1470, floor2BasinY),
      size: Vector2(70, 54),
      endY: floor2RightY,
      isElevated: true,
      isVisible: arePlatformsVisible,
      label: 'FLOOR 2 RAMP UP',
    ));
    // Right tier: 1540..1960
    platforms.add(WarehousePlatform(
      position: Vector2(1540, floor2RightY),
      size: Vector2(420, 18),
      isElevated: true,
      isVisible: arePlatformsVisible,
      label: 'FLOOR 2 RIGHT',
    ));
    // Ramp down right: 1960..2050
    platforms.add(WarehousePlatform(
      position: Vector2(1960, floor2RightY),
      size: Vector2(90, 65),
      endY: floor2EndY,
      isElevated: true,
      isVisible: arePlatformsVisible,
      label: 'FLOOR 2 RAMP RIGHT',
    ));
    // Right end tier: 2050..2172
    platforms.add(WarehousePlatform(
      position: Vector2(2050, floor2EndY),
      size: Vector2(122, 18),
      isElevated: true,
      isVisible: arePlatformsVisible,
      label: 'FLOOR 2 END',
    ));

    // --- FLOOR 3 (Top) ---
    // Left tier (Spidey spawn): 0..490
    platforms.add(WarehousePlatform(
      position: Vector2(0, floor3LeftY),
      size: Vector2(490, 18),
      isElevated: true,
      isVisible: arePlatformsVisible,
      label: 'FLOOR 3 SPAWN',
    ));
    // Ramp down: 490..565 (slopes from floor3LeftY 241 down to floor3CraneY 299)
    platforms.add(WarehousePlatform(
      position: Vector2(490, floor3LeftY),
      size: Vector2(75, 58),
      endY: floor3CraneY,
      isElevated: true,
      isVisible: arePlatformsVisible,
      label: 'FLOOR 3 RAMP',
    ));
    // Under crane lower catwalk: 565..970
    platforms.add(WarehousePlatform(
      position: Vector2(565, floor3CraneY),
      size: Vector2(405, 18),
      isElevated: true,
      isVisible: arePlatformsVisible,
      label: 'FLOOR 3 CRANE',
    ));
    // Ramp up: 970..1040 (slopes from floor3CraneY 299 up to floor3CatwalkY 269)
    platforms.add(WarehousePlatform(
      position: Vector2(970, floor3CraneY),
      size: Vector2(70, 30),
      endY: floor3CatwalkY,
      isElevated: true,
      isVisible: arePlatformsVisible,
      label: 'FLOOR 3 RAMP UP',
    ));
    // Long middle catwalk: 1040..1800
    platforms.add(WarehousePlatform(
      position: Vector2(1040, floor3CatwalkY),
      size: Vector2(760, 18),
      isElevated: true,
      isVisible: arePlatformsVisible,
      label: 'FLOOR 3 CATWALK',
    ));
    // Upper catwalk top-right: 1718..2172
    platforms.add(WarehousePlatform(
      position: Vector2(1718, floor3TopY),
      size: Vector2(454, 18),
      isElevated: true,
      isVisible: arePlatformsVisible,
      label: 'FLOOR 3 UPPER',
    ));
    // Lower tier top-right: 1800..2172 (extends under Ladder 3 to prevent void gap)
    platforms.add(WarehousePlatform(
      position: Vector2(1800, floor3LowerTierY),
      size: Vector2(372, 18),
      isElevated: true,
      isVisible: arePlatformsVisible,
      label: 'FLOOR 3 LOWER',
    ));

    for (final p in platforms) {
      world.add(p);
    }
  }

  void _setupLadders() {
    ladders.clear();

    // Ladder 1: Floor 2 left down to Floor 1 ground (X: 568..592)
    ladder1 = Ladder(
      position: Vector2(568, floor2LeftY),
      size: Vector2(24, floor1Y - floor2LeftY),
      topFloorY: floor2LeftY,
      bottomFloorY: floor1Y,
    );
    ladders.add(ladder1);
    world.add(ladder1);

    // Ladder 2: Floor 3 catwalk down to Floor 2 right platform (X: 1591..1615)
    ladder2 = Ladder(
      position: Vector2(1591, floor3CatwalkY),
      size: Vector2(24, floor2RightY - floor3CatwalkY),
      topFloorY: floor3CatwalkY,
      bottomFloorY: floor2RightY,
    );
    ladders.add(ladder2);
    world.add(ladder2);

    // Ladder 3: Floor 3 upper catwalk down to lower catwalk tier
    ladder3 = Ladder(
      position: Vector2(1820, floor3TopY),
      size: Vector2(24, floor3LowerTierY - floor3TopY),
      topFloorY: floor3TopY,
      bottomFloorY: floor3LowerTierY,
    );
    ladders.add(ladder3);
    world.add(ladder3);

    // Floating Guides for Ladders (guides player down once floor enemies are defeated)
    // Shifted +20px right per user specification:
    // Ladder 2 guide X = 1643.0, top rung Y = floor3CatwalkY
    ladder2Guide = FloatingLadderGuide(
      position: Vector2(1643.0, floor3CatwalkY),
      label: 'FLOOR 2 LADDER ⬇',
    );
    world.add(ladder2Guide);

    // Ladder 1 guide X = 620.0, top rung Y = floor2LeftY
    ladder1Guide = FloatingLadderGuide(
      position: Vector2(620.0, floor2LeftY),
      label: 'FLOOR 1 LADDER ⬇',
    );
    world.add(ladder1Guide);

    // Floor 1 Right Exit Door Guide (Follow the Boss to the Surface)
    // Downward arrow removed per user request: points right to the surface exit door
    doorExitGuide = FloatingLadderGuide(
      position: Vector2(2160.0, floor1Y - 14.0),
      label: 'FOLLOW THE BOSS ➡',
      showDownArrow: false,
    );
    world.add(doorExitGuide);
  }

  void _setupAnchors() {
    anchors.clear();
    // Grid of ceiling beams and structural pipes partitioned per floor
    final anchorPositions = [
      // Floor 3 ceiling beams (top structural rafters, Y ≈ 85..95)
      Vector2(180, 85),
      Vector2(380, 90),
      Vector2(580, 95),
      Vector2(780, 90),
      Vector2(980, 85),
      Vector2(1180, 90),
      Vector2(1380, 95),
      Vector2(1580, 85),
      Vector2(1780, 90),
      Vector2(1980, 85),
      // Floor 2 mid-level girder pipes (under Floor 3 structure, Y ≈ 290..355)
      Vector2(260, 290),
      Vector2(720, 345),
      Vector2(1250, 320),
      Vector2(1650, 320),
      Vector2(1950, 355),
      // Floor 1 lower girder anchors (under Floor 2 structure, Y ≈ 465..520)
      Vector2(250, 465),
      Vector2(550, 465),
      Vector2(950, 520),
      Vector2(1300, 520),
      Vector2(1680, 465),
      Vector2(1950, 465),
    ];

    for (final pos in anchorPositions) {
      final anchor = WebAnchorPoint(position: pos);
      anchors.add(anchor);
      world.add(anchor);
    }
  }

  void _spawnFloorEnemies() {
    guards.clear();
    gunMinions.clear();

    // --- FLOOR 3 ENEMIES ---
    // 1 Marksman with Gun on middle catwalk: moved down around 15px (50px offset)
    g3Gun = MinionWithGun(
      position: Vector2(1330, floor3CatwalkY + floor3EnemyStandingOffsetY),
      minPatrolX: 1330.0 - 50.0,
      maxPatrolX: 1330.0 + 50.0,
      groundLevel: floor3CatwalkY,
      standingOffsetY: floor3EnemyStandingOffsetY,
      hasShield: false,
      onDefeated: _onEnemyDefeated,
    );
    g3Gun.currentPlatform = platforms.firstWhere((p) => p.position.x == 1040 && p.position.y == floor3CatwalkY);
    _registerGunMinion(g3Gun);

    // 2 Guards: under crane and upper top-right (all moved down around 15px, 50px offset)
    g3_1 = ViperGuard(
      position: Vector2(770, floor3CraneY + floor3EnemyStandingOffsetY),
      patrolRange: 40.0,
      groundLevel: floor3CraneY,
      standingOffsetY: floor3EnemyStandingOffsetY,
      onDefeated: _onEnemyDefeated,
    );
    g3_1.currentPlatform = platforms.firstWhere((p) => p.position.x == 565);
    _registerGuard(g3_1);

    g3_2 = ViperGuard(
      position: Vector2(1980, floor3TopY + floor3EnemyStandingOffsetY),
      patrolRange: 35.0,
      groundLevel: floor3TopY,
      standingOffsetY: floor3EnemyStandingOffsetY,
      onDefeated: _onEnemyDefeated,
    );
    g3_2.currentPlatform = platforms.firstWhere((p) => p.position.x == 1718);
    _registerGuard(g3_2);

    // --- FLOOR 2 ENEMIES (All moved down around 25px (60px offset), no shields) ---
    // 1 Marksman with Gun in middle basin
    g2Gun = MinionWithGun(
      position: Vector2(976, floor2BasinY + floor2EnemyStandingOffsetY),
      minPatrolX: 976.0 - 60.0,
      maxPatrolX: 976.0 + 60.0,
      groundLevel: floor2BasinY,
      standingOffsetY: floor2EnemyStandingOffsetY,
      hasShield: false,
      onDefeated: _onEnemyDefeated,
    );
    g2Gun.currentPlatform = platforms.firstWhere((p) => p.position.x == 760);
    _registerGunMinion(g2Gun);

    // 2 Guards on Floor 2 left and middle
    g2_1 = ViperGuard(
      position: Vector2(306, floor2LeftY + floor2EnemyStandingOffsetY),
      patrolRange: 50.0,
      groundLevel: floor2LeftY,
      standingOffsetY: floor2EnemyStandingOffsetY,
      onDefeated: _onEnemyDefeated,
    );
    g2_1.currentPlatform = platforms.firstWhere((p) => p.position.x == 0 && p.position.y == floor2LeftY);
    _registerGuard(g2_1);

    g2_2 = ViperGuard(
      position: Vector2(1269, floor2BasinY + floor2EnemyStandingOffsetY),
      patrolRange: 45.0,
      groundLevel: floor2BasinY,
      standingOffsetY: floor2EnemyStandingOffsetY,
      onDefeated: _onEnemyDefeated,
    );
    g2_2.currentPlatform = platforms.firstWhere((p) => p.position.x == 760);
    _registerGuard(g2_2);

    // --- FLOOR 1 PATROLS (Wave 1 of weapon defense, 3 enemies) ---
    // 1 Marksman with Gun patrolling mid Floor 1
    g1Gun = MinionWithGun(
      position: Vector2(580, floor1Y + enemyStandingOffsetY),
      minPatrolX: 450.0,
      maxPatrolX: 720.0,
      groundLevel: floor1Y,
      standingOffsetY: enemyStandingOffsetY,
      hasShield: false,
      onDefeated: () => _onWeaponDefenderDefeated(g1Gun),
    );
    g1Gun.currentPlatform = platforms.first;
    _registerGunMinion(g1Gun);
    activeWeaponDefenders.add(g1Gun);

    // 2 Guards on Floor 1 left/middle
    g1_1 = ViperGuard(
      position: Vector2(380, floor1Y + enemyStandingOffsetY),
      patrolRange: 50.0,
      groundLevel: floor1Y,
      standingOffsetY: enemyStandingOffsetY,
      onDefeated: () => _onWeaponDefenderDefeated(g1_1),
    );
    g1_1.currentPlatform = platforms.first;
    _registerGuard(g1_1);
    activeWeaponDefenders.add(g1_1);

    g1_2 = ViperGuard(
      position: Vector2(780, floor1Y + enemyStandingOffsetY),
      patrolRange: 50.0,
      groundLevel: floor1Y,
      standingOffsetY: enemyStandingOffsetY,
      onDefeated: () => _onWeaponDefenderDefeated(g1_2),
    );
    g1_2.currentPlatform = platforms.first;
    _registerGuard(g1_2);
    activeWeaponDefenders.add(g1_2);
  }

  void _registerGuard(ViperGuard guard) {
    guards.add(guard);
    world.add(guard);
  }

  void _registerGunMinion(MinionWithGun minion) {
    gunMinions.add(minion);
    world.add(minion);
  }

  void _spawnBossEncounter() {
    bigMinions.clear();
    bm1 = null;
    bm2 = null;

    final playerFloorY = floor1Y + characterStandingOffsetY;

    // Viper Warlord Boss stationed on Floor 1 at X ≈ 1900 on exact player floor level
    // Starts with isAggroEnabled = false, does not attack or approach hero until Part 5
    boss = ViperBoss(
      position: Vector2(1900, playerFloorY),
      groundLevel: playerFloorY,
      standingOffsetY: characterStandingOffsetY,
      initialBossState: BossState.combat,
      escapesAtLowHealth: false,
      isAggroEnabled: false,
      onDefeated: _onBossDefeated,
    );
    boss.currentPlatform = platforms.first;
    world.add(boss);

    // Missile Weapon stationed on Floor 1 on the left side, resting at the top of Floor 1 platform
    missileWeapon = MissileWeapon(
      position: Vector2(160, floor1Y + missileWeaponStandingOffsetY),
      onHealthChanged: _onMissileWeaponHealthChanged,
      onDestroyed: _onMissileWeaponDestroyed,
    );
    world.add(missileWeapon);
  }

  void _spawnDropAt(Vector2 pos, DropType type, {bool hasInfiniteLife = false}) {
    final drop = PickupDrop(
      position: pos,
      type: type,
      groundLevel: pos.y,
      startGrounded: true,
      hasInfiniteLife: hasInfiniteLife,
    );
    world.add(drop);
  }

  void _onWeaponDefenderDefeated(PositionComponent defender) {
    defeatedEnemies++;
    activeWeaponDefenders.remove(defender);

    // As requested: instead of spawning 3 at a time after all are killed,
    // as soon as any one enemy is killed, immediately spawn a single new reinforcement!
    if (!missileWeapon.isDestroyed && isWeaponDefensePhase) {
      showMissionNotice('REINFORCEMENT INCOMING!', 1.5);
      Future.delayed(const Duration(milliseconds: 700), () {
        if (!missileWeapon.isDestroyed && isWeaponDefensePhase) {
          _spawnSingleDefenderReplacement(defender is MinionWithGun);
        }
      });
    }
  }

  void _spawnSingleDefenderReplacement(bool isGunner) {
    if (missileWeapon.isDestroyed) return;
    final spawnX = 700.0 + ((guards.length + gunMinions.length) % 2) * 80.0;
    if (isGunner) {
      late final MinionWithGun newGunner;
      newGunner = MinionWithGun(
        position: Vector2(spawnX, floor1Y + enemyStandingOffsetY),
        minPatrolX: 450.0,
        maxPatrolX: 800.0,
        groundLevel: floor1Y,
        standingOffsetY: enemyStandingOffsetY,
        hasShield: false,
        onDefeated: () => _onWeaponDefenderDefeated(newGunner),
      );
      newGunner.currentPlatform = platforms.first;
      gunMinions.add(newGunner);
      activeWeaponDefenders.add(newGunner);
      world.add(newGunner);
    } else {
      late final ViperGuard newGuard;
      newGuard = ViperGuard(
        position: Vector2(spawnX, floor1Y + enemyStandingOffsetY),
        patrolRange: 50.0,
        groundLevel: floor1Y,
        standingOffsetY: enemyStandingOffsetY,
        onDefeated: () => _onWeaponDefenderDefeated(newGuard),
      );
      newGuard.currentPlatform = platforms.first;
      guards.add(newGuard);
      activeWeaponDefenders.add(newGuard);
      world.add(newGuard);
    }
  }

  void _onMissileWeaponHealthChanged(int currentHp, double pct) {
    if (pct <= 0.30 && !hasWeaponShieldTriggered && !missileWeapon.isDestroyed) {
      hasWeaponShieldTriggered = true;
      missileWeapon.isImmune = true;

      final playerFloorY = floor1Y + characterStandingOffsetY;
      shieldGuardian = BigMinion(
        position: Vector2(360, playerFloorY),
        patrolRange: 50.0,
        groundLevel: floor1Y,
        standingOffsetY: characterStandingOffsetY,
        isAggroEnabled: true,
        onDefeated: () {
          defeatedEnemies++;
          missileWeapon.isImmune = false;
          showMissionNotice('WEAPON SHIELD BROKEN! DESTROY THE WEAPON NOW!', 4.0);
          AudioManager.instance.playPunch();
        },
      );
      shieldGuardian!.currentPlatform = platforms.first;
      bigMinions.add(shieldGuardian!);
      world.add(shieldGuardian!);

      showMissionNotice('WEAPON SHIELD ACTIVATED! DEFEAT THE BIG MINION TO DROP SHIELD!', 5.0);
      AudioManager.instance.playWebShoot();
    }
  }

  void _onMissileWeaponDestroyed() {
    isWeaponDefensePhase = false;
    for (final e in activeWeaponDefenders) {
      if (e.isMounted) {
        if (e is ViperGuard && !e.isDefeated) e.takeDamage(1000);
        if (e is MinionWithGun && !e.isDefeated) e.takeDamage(1000);
      }
    }

    // Reposition Viper Warlord right near the destroyed weapon (X = 360) on exact player floor level
    final playerFloorY = floor1Y + characterStandingOffsetY;
    boss.position.setValues(360.0, playerFloorY);
    boss.patrolDirection = -1.0;

    triggerStoryPart5();
  }

  void triggerStoryPart4() {
    if (hasTriggeredStoryPart4) return;
    hasTriggeredStoryPart4 = true;
    paused = true;
    try {
      overlays.add('StoryPart4');
    } catch (_) {}
  }

  void onStoryPart4Complete() {
    try {
      overlays.remove('StoryPart4');
    } catch (_) {}
    paused = false;
    isWeaponDefensePhase = true;
    showMissionNotice('MISSION: DESTROY THE WEAPON', 5.0);
  }

  void triggerStoryPart5() {
    if (hasTriggeredStoryPart5) return;
    hasTriggeredStoryPart5 = true;
    paused = true;
    try {
      overlays.add('StoryPart5');
    } catch (_) {}
  }

  void onStoryPart5Complete() {
    try {
      overlays.remove('StoryPart5');
    } catch (_) {}
    paused = false;
    isBossFighting = true;
    boss.isAggroEnabled = true;
    boss.showBuffEffect = true;
    boss.bossState = BossState.combat;

    // Ensure boss is right near the destroyed weapon (X = 360) on player floor level
    final playerFloorY = floor1Y + characterStandingOffsetY;
    boss.position.setValues(360.0, playerFloorY);
    boss.patrolDirection = -1.0;

    showMissionNotice('MISSION: DEFEAT VIPER WARLORD!', 5.0);
  }

  void triggerStoryPart6() {
    if (hasTriggeredStoryPart6) return;
    hasTriggeredStoryPart6 = true;
    paused = true;
    try {
      overlays.add('StoryPart6');
    } catch (_) {}
  }

  void onStoryPart6Complete() {
    try {
      overlays.remove('StoryPart6');
    } catch (_) {}
    paused = false;
    if (boss.isMounted) {
      boss.removeFromParent();
    }
    // As requested: the 2 Big Minions spawn AFTER Part 6 story appears
    _spawnPart6Enforcers();
    areEnforcersAggroed = true;
    showMissionNotice('MISSION: DEFEAT THE 2 ENFORCERS!', 5.0);
  }

  void _spawnPart6Enforcers() {
    final playerFloorY = floor1Y + characterStandingOffsetY;

    bm1 = BigMinion(
      position: Vector2(500, playerFloorY),
      patrolRange: 50.0,
      groundLevel: floor1Y,
      standingOffsetY: characterStandingOffsetY,
      isAggroEnabled: true,
      onDefeated: _onEnforcerDefeated,
    );
    bm1!.currentPlatform = platforms.first;
    bigMinions.add(bm1!);
    world.add(bm1!);

    bm2 = BigMinion(
      position: Vector2(660, playerFloorY),
      patrolRange: 50.0,
      groundLevel: floor1Y,
      standingOffsetY: characterStandingOffsetY,
      isAggroEnabled: true,
      onDefeated: _onEnforcerDefeated,
    );
    bm2!.currentPlatform = platforms.first;
    bigMinions.add(bm2!);
    world.add(bm2!);
  }

  void _onEnforcerDefeated() {
    defeatedEnemies++;
    if (areFloor1EnforcersDefeated) {
      doorExitGuide.show('FOLLOW THE BOSS ➡');
      showMissionNotice('ENFORCERS DEFEATED! FOLLOW THE BOSS TO THE SURFACE ➡', 6.0);
      AudioManager.instance.playWebShoot();
    }
  }

  void _onEnemyDefeated() {
    defeatedEnemies++;

    // Guide Spidey down to Floor 2 once Floor 3 enemies are defeated
    if (areFloor3EnemiesDefeated && !ladder2Guide.isGuideActive && player.position.y <= 400.0) {
      ladder2Guide.show('FLOOR 2 LADDER ⬇');
      showMissionNotice('FLOOR 3 CLEARED! PROCEED TO LADDER ⬇');
      AudioManager.instance.playWebShoot();
    }

    // Guide Spidey down to Floor 1 once Floor 2 enemies are defeated
    if (areFloor2EnemiesDefeated && !ladder1Guide.isGuideActive && player.position.y > 400.0 && player.position.y <= 580.0) {
      ladder1Guide.show('FLOOR 1 LADDER ⬇');
      showMissionNotice('FLOOR 2 CLEARED! PROCEED TO LADDER ⬇');
      AudioManager.instance.playWebShoot();
    }

    _checkMissionComplete();
  }

  void _onBossDefeated() {
    _checkMissionComplete();
  }

  void _checkMissionComplete() {
    if (hasCompleted) return;
    if (boss.health <= 0 && bigMinions.every((m) => m.isDefeated)) {
      if (!missileWeapon.isDestroyed) {
        missileWeapon.destroy();
      }
      hasCompleted = true;
      AudioManager.instance.playWebShoot();
      Future.delayed(const Duration(milliseconds: 1500), () {
        onMissionComplete?.call();
      });
    }
  }

  @override
  void update(double dt) {
    super.update(dt);

    // Track floor progression (strictly one-way facility descent)
    if (player.position.y > 580.0) {
      lowestFloorReached = 1;
    } else if (player.position.y >= 440.0) {
      if (lowestFloorReached > 2) lowestFloorReached = 2;
    }

    // Ensure ladder guides point at the exact ladder location once floor enemies are cleared
    if (areFloor3EnemiesDefeated && lowestFloorReached == 3 && !ladder2Guide.isGuideActive) {
      ladder2Guide.show('FLOOR 2 LADDER ⬇');
    }
    if (areFloor2EnemiesDefeated && lowestFloorReached == 2 && !ladder1Guide.isGuideActive) {
      ladder1Guide.show('FLOOR 1 LADDER ⬇');
    }

    if (missionNoticeTimer > 0) {
      missionNoticeTimer -= dt;
      if (missionNoticeTimer <= 0) {
        missionNotice = null;
      }
    }

    // Emergency Health Drop when player health drops to 50% or below (User requested)
    if (player.health > 0 && player.health <= (player.effectiveMaxHealth * 0.5)) {
      if (!hasHealth50DropTriggered) {
        hasHealth50DropTriggered = true;
        final dropX = (player.position.x + (player.isFacingRight ? 40.0 : -40.0)).clamp(60.0, mapWidth - 60.0);
        final currentPlat = player.currentPlatform ?? platforms.first;
        final dropY = currentPlat.getYAt(dropX) + 5.0;
        _spawnDropAt(Vector2(dropX, dropY), DropType.heal);
        showMissionNotice('EMERGENCY HEALTH DROP RECEIVED! HEAL UP!', 4.0);
      }
    } else if (player.health > (player.effectiveMaxHealth * 0.5) + 0.5) {
      // Allow trigger again if player has recovered well above 50%
      hasHealth50DropTriggered = false;
    }

    if (player.isDefeated && !hasCompleted) {
      onPlayerDefeated?.call();
      return;
    }

    // Milestone A: Spidey reaches bottom floor (Floor 1) after defeating Floor 2 enemies -> Story Part 4 triggers
    if (areFloor2EnemiesDefeated && player.position.y >= (floor1Y - 10.0) && !hasTriggeredStoryPart4) {
      triggerStoryPart4();
      return;
    }

    // Milestone B: Boss health <= 30% -> Boss flees and Story Part 6 triggers
    if (isBossFighting && !hasTriggeredBossFlee && boss.health <= (ViperBoss.maxHp * 0.30)) {
      hasTriggeredBossFlee = true;
      boss.isAggroEnabled = false;
      boss.bossState = BossState.escaping;
      boss.patrolDirection = 1.0;
      boss.velocity.x = 280.0;
      triggerStoryPart6();
      return;
    }

    // Milestone C: Both enforcers defeated -> Spidey enters right door to follow boss to surface
    if (areFloor1EnforcersDefeated && player.position.x >= 2110.0 && player.position.y > 540.0) {
      if (!hasExitedToSurface) {
        hasExitedToSurface = true;
        showMissionNotice('PURSUING VIPER TO THE HARBOR SURFACE...', 3.0);
        Future.delayed(const Duration(milliseconds: 600), () {
          onExitToSurface?.call();
        });
      }
    }

    // Track floor progression (strictly one-way facility descent)
    if (player.position.y > 580.0) {
      lowestFloorReached = 1;
    } else if (player.position.y >= 440.0) {
      if (lowestFloorReached > 2) lowestFloorReached = 2;
    }

    // Ensure ladder guides point at the exact ladder location once floor enemies are cleared
    if (areFloor3EnemiesDefeated && lowestFloorReached == 3 && !ladder2Guide.isGuideActive) {
      ladder2Guide.show('FLOOR 2 LADDER ⬇');
    }
    if (areFloor2EnemiesDefeated && lowestFloorReached == 2 && !ladder1Guide.isGuideActive) {
      ladder1Guide.show('FLOOR 1 LADDER ⬇');
    }

    _handlePlayerPlatformCollisions(dt);
    _handleEnemyPlatformCollisions(dt);
    _handlePlayerLadderInteractions();
    _handlePlayerCombatInteractions();
    _updateCamera(dt);
  }

  void _handlePlayerPlatformCollisions(double dt) {
    final playerFeet = player.position.y;
    final playerX = player.position.x;

    // Strict ceiling containment based on current lowest reached floor
    // Prevents Spidey from swinging or jumping upwards into previous/higher floors
    if (lowestFloorReached == 1) {
      // Floor 1 ceiling: Spidey can never swing or jump up into Floor 2 / Floor 3
      if (playerFeet < 545.0) {
        player.position.y = 545.0;
        if (player.velocity.y < 0) player.velocity.y = 0;
        if (player.state == SpideyState.swinging) {
          player.releaseWeb();
        }
      }
    } else if (lowestFloorReached == 2) {
      // Floor 2 ceiling: Spidey can never swing or jump up into Floor 3
      if (playerFeet < 420.0) {
        player.position.y = 420.0;
        if (player.velocity.y < 0) player.velocity.y = 0;
        if (player.state == SpideyState.swinging) {
          player.releaseWeb();
        }
      }
    }

    // Web swinging collision with platforms: land on platform surface cleanly
    if (player.state == SpideyState.swinging) {
      for (final plat in platforms) {
        // Floor containment: on Floor 1, only land on Floor 1 platform
        if (lowestFloorReached == 1 && plat.isElevated) continue;
        // Floor containment: on Floor 2, only land on Floor 2 platforms
        if (lowestFloorReached == 2 && (!plat.isElevated || plat.position.y <= 350.0)) continue;

        final platLeft = plat.position.x;
        final platRight = platLeft + plat.size.x;
        final platSurface = plat.getYAt(playerX) + player.standingOffsetY;
        if (playerX >= platLeft - 8.0 && playerX <= platRight + 8.0) {
          if (playerFeet >= platSurface - 6.0 && playerFeet <= platSurface + 26.0) {
            player.position.y = platSurface;
            player.currentPlatform = plat;
            player.isGrounded = true;
            player.velocity.setZero();
            player.releaseWeb();
            player.state = SpideyState.idle;
            return;
          }
        }
      }
      player.currentPlatform = null;
      return;
    }

    // Elevated platforms collision
    WarehousePlatform? landedPlatform;
    for (final plat in platforms) {
      if (!plat.isElevated) continue;
      // Floor containment: on Floor 1, never land on elevated platforms (Floor 2/3)
      if (lowestFloorReached == 1) continue;
      // Floor containment: on Floor 2, never land on Floor 3 platforms
      if (lowestFloorReached == 2 && plat.position.y <= 350.0) continue;

      final platLeft = plat.position.x;
      final platRight = plat.position.x + plat.size.x;
      final platSurface = plat.getYAt(playerX) + player.standingOffsetY;

      if (playerX >= platLeft && playerX <= platRight) {
        if (playerFeet >= platSurface - 16.0 && playerFeet <= platSurface + 20.0 && player.velocity.y >= 0) {
          landedPlatform = plat;
          break;
        }
      }
    }

    if (landedPlatform != null) {
      player.position.y = landedPlatform.getYAt(playerX) + player.standingOffsetY;
      player.velocity.y = 0;
      player.isGrounded = true;
      player.currentPlatform = landedPlatform;
      player.ignorePlatformLanding = false;
      if (player.state == SpideyState.jumping) {
        player.state = (isLeftPressed || isRightPressed) ? SpideyState.running : SpideyState.idle;
      }
    } else {
      // Floor containment: catch Spidey on Floor 3 if Floor 3 enemies are alive and Spidey is on Floor 3
      // Strictly catches on Floor 3 lower tier / catwalk (240..350), never teleports to top catwalk (180.0)
      if (!areFloor3EnemiesDefeated && lowestFloorReached == 3 && playerFeet > 400.0) {
        final f3Plat = platforms.firstWhere(
          (p) => p.isElevated && p.position.y >= 240.0 && p.position.y <= 350.0 && playerX >= p.position.x && playerX <= p.position.x + p.size.x,
          orElse: () => platforms.firstWhere((p) => p.label == (playerX >= 1800.0 ? 'FLOOR 3 LOWER' : 'FLOOR 3 CATWALK')),
        );
        player.position.y = f3Plat.getYAt(playerX) + player.standingOffsetY;
        player.velocity.y = 0;
        player.isGrounded = true;
        player.currentPlatform = f3Plat;
        return;
      }

      // Floor containment: catch Spidey on Floor 2 if Floor 2 enemies are alive
      if (!areFloor2EnemiesDefeated && playerFeet > 550.0 && playerFeet < 640.0) {
        final f2Plat = platforms.firstWhere(
          (p) => p.isElevated && p.position.y >= 420.0 && p.position.y <= 520.0 && playerX >= p.position.x && playerX <= p.position.x + p.size.x,
          orElse: () => platforms.firstWhere((p) => p.position.y == floor2BasinY),
        );
        player.position.y = f2Plat.getYAt(playerX) + player.standingOffsetY;
        player.velocity.y = 0;
        player.isGrounded = true;
        player.currentPlatform = f2Plat;
        return;
      }

      // Ground level fallback
      final groundSurface = floor1Y + player.standingOffsetY;
      if (playerFeet >= groundSurface) {
        player.position.y = groundSurface;
        player.velocity.y = 0;
        player.isGrounded = true;
        player.currentPlatform = platforms.first;
        if (player.state == SpideyState.jumping) {
          player.state = (isLeftPressed || isRightPressed) ? SpideyState.running : SpideyState.idle;
        }
      } else {
        if (player.currentPlatform != null && player.isGrounded) {
          final cur = player.currentPlatform!;
          if (playerX >= cur.position.x && playerX <= (cur.position.x + cur.size.x)) {
            player.position.y = cur.getYAt(playerX) + player.standingOffsetY;
          } else {
            // Check if stepped onto adjacent ramp or platform
            WarehousePlatform? nextPlat;
            for (final p in platforms) {
              if (playerX >= p.position.x && playerX <= (p.position.x + p.size.x)) {
                final diff = (p.getYAt(playerX) + player.standingOffsetY - playerFeet).abs();
                if (diff < 26.0) {
                  nextPlat = p;
                  break;
                }
              }
            }
            if (nextPlat != null) {
              player.currentPlatform = nextPlat;
              player.position.y = nextPlat.getYAt(playerX) + player.standingOffsetY;
            } else {
              player.isGrounded = false;
              player.currentPlatform = null;
              player.state = SpideyState.jumping;
            }
          }
        }
      }
    }
  }

  void _handleEnemyPlatformCollisions(double dt) {
    // Guards
    for (final g in guards) {
      if (g.isDefeated) continue;
      _updatePlatformForEnemy(g, g.standingOffsetY);

      // Jumping logic when moving towards an upper platform or when player is on upper catwalk
      if (g.isGrounded) {
        final dir = g.patrolDirection;
        bool shouldJump = false;

        if (dir != 0) {
          final aheadX = g.position.x + (dir * 30.0);
          for (final plat in platforms) {
            final platLeft = plat.position.x;
            final platRight = platLeft + plat.size.x;
            if (aheadX >= platLeft && aheadX <= platRight) {
              final aheadSurface = plat.getYAt(aheadX) + g.standingOffsetY;
              // Upper platform ahead by > 16px (and jumpable < 120px)
              if (aheadSurface < (g.position.y - 16.0) && aheadSurface > (g.position.y - 120.0)) {
                shouldJump = true;
                break;
              }
            }
          }
        }

        // Chasing player on an upper tier / catwalk
        final dx = player.position.x - g.position.x;
        final dy = player.position.y - g.position.y;
        if (dy < -18.0 && dy > -130.0 && dx.abs() < 240.0) {
          shouldJump = true;
        }

        if (shouldJump) {
          g.jumpUp(-520.0, 160.0);
        }
      }
    }

    // Gun Minions
    for (final gm in gunMinions) {
      if (gm.isDefeated) continue;
      _updatePlatformForEnemy(gm, gm.standingOffsetY);
    }

    // Big Minions
    for (final bm in bigMinions) {
      if (bm.isDefeated) continue;
      _updatePlatformForEnemy(bm, bm.standingOffsetY);
    }

    // Boss
    if (boss.health > 0) {
      _updatePlatformForEnemy(boss, boss.standingOffsetY);
    }
  }

  void _updatePlatformForEnemy(dynamic enemy, double standingOffsetY) {
    final enemyX = enemy.position.x as double;
    final enemyY = enemy.position.y as double;
    final velY = enemy.velocity.y as double;

    // Floor 1 (bottom ground): firmly ground to Floor 1 platform so enemies never hover/float
    if (enemyY > 540.0) {
      final floor1Plat = platforms.first;
      final surfaceY = floor1Plat.getYAt(enemyX) + standingOffsetY;
      enemy.currentPlatform = floor1Plat;
      enemy.position.y = surfaceY;
      enemy.velocity.y = 0.0;
      try {
        enemy.isGrounded = true;
      } catch (_) {}
      return;
    }

    // 1. Detect platform surface at enemy's current horizontal position
    WarehousePlatform? matchedPlat;
    double minSurfaceDiff = double.infinity;

    for (final plat in platforms) {
      final platLeft = plat.position.x;
      final platRight = platLeft + plat.size.x;
      if (enemyX >= platLeft - 8.0 && enemyX <= platRight + 8.0) {
        final surfaceY = plat.getYAt(enemyX) + standingOffsetY;
        final diff = (enemyY - surfaceY).abs();
        if (diff < 40.0 || (velY >= 0 && enemyY >= surfaceY - 20.0 && enemyY <= surfaceY + 45.0)) {
          if (diff < minSurfaceDiff) {
            minSurfaceDiff = diff;
            matchedPlat = plat;
          }
        }
      }
    }

    if (matchedPlat != null) {
      enemy.currentPlatform = matchedPlat;
      if (velY >= 0) {
        enemy.position.y = matchedPlat.getYAt(enemyX) + standingOffsetY;
        enemy.velocity.y = 0.0;
        try {
          enemy.isGrounded = true;
        } catch (_) {}
      }
    } else {
      // Stepping off / descending: catch on lower platform directly below
      WarehousePlatform? platformBelow;
      double minDropDist = double.infinity;
      for (final plat in platforms) {
        final platLeft = plat.position.x;
        final platRight = platLeft + plat.size.x;
        if (enemyX >= platLeft - 4.0 && enemyX <= platRight + 4.0) {
          final surfaceY = plat.getYAt(enemyX) + standingOffsetY;
          if (surfaceY >= enemyY - 6.0 && (surfaceY - enemyY) < minDropDist) {
            minDropDist = surfaceY - enemyY;
            platformBelow = plat;
          }
        }
      }

      if (platformBelow != null && velY >= 0 && minDropDist <= 60.0) {
        enemy.currentPlatform = platformBelow;
        enemy.position.y = platformBelow.getYAt(enemyX) + standingOffsetY;
        enemy.velocity.y = 0.0;
        try {
          enemy.isGrounded = true;
        } catch (_) {}
      }
    }
  }

  void _handlePlayerLadderInteractions() {
    // Check if player is near any ladder
    final playerX = player.position.x;
    final playerY = player.position.y;

    for (final l in ladders) {
      final ladderLeft = l.position.x - 16.0;
      final ladderRight = l.position.x + l.size.x + 16.0;
      if (playerX >= ladderLeft && playerX <= ladderRight) {
        if (playerY >= l.topFloorY - 10.0 && playerY <= l.bottomFloorY + 10.0) {
          break;
        }
      }
    }
  }

  void _handlePlayerCombatInteractions() {
    final isPunch = player.state == SpideyState.attacking;
    final isKick = player.state == SpideyState.kicking;
    if (!isPunch && !isKick) return;

    final hitRange = isKick ? 70.0 : 60.0;
    final attackDmg = isKick ? 32 : 18;

    // Check guards
    for (final g in guards) {
      if (!g.isDefeated && (g.position.x - player.position.x).abs() < hitRange && (g.position.y - player.position.y).abs() < 50.0) {
        g.takeDamage(attackDmg);
      }
    }

    // Check gun minions
    for (final gm in gunMinions) {
      if (!gm.isDefeated && (gm.position.x - player.position.x).abs() < hitRange && (gm.position.y - player.position.y).abs() < 50.0) {
        gm.takeDamage(attackDmg);
      }
    }

    // Check big minions
    for (final bm in bigMinions) {
      if (!bm.isDefeated && (bm.position.x - player.position.x).abs() < hitRange + 15.0 && (bm.position.y - player.position.y).abs() < 55.0) {
        bm.takeDamage(attackDmg);
      }
    }

    // Check boss
    if (boss.health > 0 && (boss.position.x - player.position.x).abs() < hitRange + 20.0 && (boss.position.y - player.position.y).abs() < 60.0) {
      boss.takeDamage(attackDmg);
    }

    // Check missile weapon (generous hit box so any punch or kick while facing weapon registers!)
    if (!missileWeapon.isDestroyed) {
      final dx = (missileWeapon.position.x - player.position.x).abs();
      final dy = (missileWeapon.position.y - player.position.y).abs();
      if (dx < hitRange + 50.0 && dy < 160.0) {
        missileWeapon.takeDamage(attackDmg);
      }
    }
  }

  // --- CONTROLS ---

  void startMoveLeft() {
    isLeftPressed = true;
    player.isFacingRight = false;
    player.move(-1.0);
  }

  void stopMoveLeft() {
    isLeftPressed = false;
    player.move(isRightPressed ? 1.0 : 0.0);
  }

  void startMoveRight() {
    isRightPressed = true;
    player.isFacingRight = true;
    player.move(1.0);
  }

  void stopMoveRight() {
    isRightPressed = false;
    player.move(isLeftPressed ? -1.0 : 0.0);
  }

  void jump() {
    // Ladder 3: climbing UP to Floor 3 Upper when near Ladder 3 at lower level
    final isNearLadder3 = (player.position.x - (ladder3.position.x + ladder3.size.x * 0.5)).abs() < 36.0;
    if (isNearLadder3 && player.position.y > ladder3.topFloorY + 20.0 && player.position.y <= ladder3.bottomFloorY + 45.0) {
      player.position.y = ladder3.topFloorY + player.standingOffsetY;
      player.velocity.setZero();
      player.isGrounded = true;
      player.currentPlatform = platforms.firstWhere(
        (p) => p.label == 'FLOOR 3 UPPER',
        orElse: () => platforms.firstWhere((p) => p.position.y == floor3TopY),
      );
      AudioManager.instance.playJump();
      return;
    }

    if (player.isGrounded) {
      player.velocity.y = GameConfig.jumpVelocity;
      player.isGrounded = false;
      player.currentPlatform = null;
      player.state = SpideyState.jumping;
      AudioManager.instance.playJump();
    }
  }

  void dropDownPlatform() {
    final playerX = player.position.x;
    final playerY = player.position.y;

    // Moving between floors is ONLY allowed via ladders!
    Ladder? nearbyLadder;
    for (final l in ladders) {
      if ((playerX - (l.position.x + l.size.x * 0.5)).abs() < 36.0) {
        if (playerY >= l.topFloorY - 15.0 && playerY <= l.bottomFloorY + 45.0) {
          nearbyLadder = l;
          break;
        }
      }
    }

    if (nearbyLadder == null) {
      // Player clicked S or Down but is NOT near a ladder -> Catwalks are solid, no dropping through platforms!
      return;
    }

    // Ladder 2: Descending from Floor 3 to Floor 2
    if (nearbyLadder == ladder2) {
      if (!areFloor3EnemiesDefeated) {
        showMissionNotice('DEFEAT ALL FLOOR 3 ENEMIES FIRST! ($floor3EnemiesRemaining REMAINING)');
        AudioManager.instance.playButtonClick();
        return;
      }
      player.position.y = nearbyLadder.bottomFloorY + player.standingOffsetY;
      player.velocity.setZero();
      player.isGrounded = true;
      player.currentPlatform = platforms.firstWhere(
        (p) => (p.position.y - nearbyLadder!.bottomFloorY).abs() < 6.0 && playerX >= p.position.x && playerX <= p.position.x + p.size.x,
        orElse: () => platforms.first,
      );
      ladder2Guide.hide();
      return;
    }

    // Ladder 1: Descending from Floor 2 to Floor 1
    if (nearbyLadder == ladder1) {
      if (!areFloor2EnemiesDefeated) {
        showMissionNotice('DEFEAT ALL FLOOR 2 ENEMIES FIRST! ($floor2EnemiesRemaining REMAINING)');
        AudioManager.instance.playButtonClick();
        return;
      }
      player.position.y = nearbyLadder.bottomFloorY + player.standingOffsetY;
      player.velocity.setZero();
      player.isGrounded = true;
      player.currentPlatform = platforms.first;
      ladder1Guide.hide();
      return;
    }

    // Ladder 3: Internal Floor 3 ladder descending from upper tier down to lower tier
    if (nearbyLadder == ladder3) {
      if (player.position.y < ladder3.bottomFloorY + 10.0) {
        player.position.y = ladder3.bottomFloorY + player.standingOffsetY;
        player.velocity.setZero();
        player.isGrounded = true;
        player.currentPlatform = platforms.firstWhere(
          (p) => p.label == 'FLOOR 3 LOWER',
          orElse: () => platforms.firstWhere((p) => p.position.y == floor3LowerTierY),
        );
        AudioManager.instance.playButtonClick();
      }
      return;
    }
  }

  void attackPunch() {
    if (player.state == SpideyState.attacking || player.state == SpideyState.skill1) return;
    player.punch();
  }

  void attackKick() {
    if (player.state == SpideyState.attacking || player.state == SpideyState.skill1) return;
    player.kick();
  }

  void useSkill() {
    player.useSkill1();
  }

  void shootWebAtPointer(Vector2 worldPos) {
    final effectiveTarget = worldPos.clone();
    List<WebAnchorPoint> candidateAnchors = anchors;

    final maxReach = player.maxWebDistanceOverride ?? 260.0;
    final playerCenter = player.position - Vector2(0, player.size.y / 2);

    if (lowestFloorReached == 1) {
      // Floor 1 (bottom floor): only Floor 1 anchors (Y >= 450.0)
      candidateAnchors = anchors.where((a) => a.position.y >= 450.0).toList();
      effectiveTarget.y = math.max(465.0, effectiveTarget.y);
      player.maxWebDistanceOverride = 260.0;
    } else if (lowestFloorReached == 2) {
      // Floor 2 (middle floor): only Floor 2 anchors (270.0 <= Y < 450.0)
      candidateAnchors = anchors.where((a) => a.position.y >= 270.0 && a.position.y < 450.0).toList();
      effectiveTarget.y = effectiveTarget.y.clamp(280.0, 440.0);
      player.maxWebDistanceOverride = 260.0;
    } else {
      // Floor 3 (top floor): only Floor 3 anchors (Y < 270.0)
      candidateAnchors = anchors.where((a) => a.position.y < 270.0).toList();
      effectiveTarget.y = math.min(200.0, effectiveTarget.y);
      player.maxWebDistanceOverride = 260.0;
    }

    // Filter to anchors reachable from Spidey's current position to completely prevent teleportation
    final reachableAnchors = candidateAnchors.where((a) => (a.position - playerCenter).length <= maxReach).toList();

    WebAnchorPoint? bestAnchor;
    double bestDist = 200.0;

    for (final a in reachableAnchors) {
      final d = (a.position - effectiveTarget).length;
      if (d < bestDist) {
        bestDist = d;
        bestAnchor = a;
      }
    }

    if (bestAnchor != null) {
      player.shootWeb(bestAnchor.position.clone());
    } else if ((effectiveTarget - playerCenter).length <= maxReach) {
      player.shootWeb(effectiveTarget);
    } else {
      // Out of reach: cut web instead of teleporting
      AudioManager.instance.playButtonClick();
    }
  }

  void releaseWeb() {
    player.releaseWeb();
  }

  void restartMission() {
    hasCompleted = false;
    lowestFloorReached = 3;
    defeatedEnemies = 0;
    player.health = 5.0;
    player.webFluid = 5.0;
    player.position = Vector2(startX, startY);
    player.velocity = Vector2.zero();
    player.isGrounded = true;
    player.currentPlatform = platforms.firstWhere((p) => p.position.y == floor3LeftY);

    onRestartPart?.call();
  }

  void toggleGrid() {
    coordinateGrid.isVisible = !coordinateGrid.isVisible;
  }

  void togglePlatforms() {
    arePlatformsVisible = !arePlatformsVisible;
    for (final p in platforms) {
      p.isVisible = arePlatformsVisible;
    }
  }

  void toggleViewMode() {
    isFullFacilityView = !isFullFacilityView;
  }

  void _updateCamera(double dt) {
    if (size.x <= 0 || size.y <= 0) return;
    try {
      player.position;
    } catch (_) {
      return;
    }

    final double targetZoom;
    if (isFullFacilityView) {
      // Fit full facility height (724px) vertically with 0 black void top or bottom
      targetZoom = size.y / mapHeight;
    } else {
      // Action zoomed view centered around Spidey
      targetZoom = size.y / targetVisibleHeight;
    }

    camera.viewfinder.zoom += (targetZoom - camera.viewfinder.zoom) * (12.0 * dt).clamp(0.0, 1.0);
    final zoom = math.max(0.1, camera.viewfinder.zoom);

    // Visible half-extent in world coordinates
    final halfVisW = (size.x / zoom) * 0.5;
    final halfVisH = (size.y / zoom) * 0.5;

    // Strict boundary clamping: the viewport NEVER peeks past map edges (0..2172, 0..724)
    final minCamX = halfVisW;
    final maxCamX = math.max(minCamX, mapWidth - halfVisW);

    final minCamY = halfVisH;
    final maxCamY = math.max(minCamY, mapHeight - halfVisH);

    final targetX = player.position.x;
    final targetY = isFullFacilityView ? (mapHeight * 0.5) : (player.position.y - 30.0);

    final clampedX = targetX.clamp(minCamX, maxCamX);
    final clampedY = targetY.clamp(minCamY, maxCamY);

    final double newX;
    final double newY;
    if (camera.viewfinder.position.x == 0 && camera.viewfinder.position.y == 0) {
      newX = clampedX;
      newY = clampedY;
    } else {
      newX = camera.viewfinder.position.x + (clampedX - camera.viewfinder.position.x) * (14.0 * dt).clamp(0.0, 1.0);
      newY = camera.viewfinder.position.y + (clampedY - camera.viewfinder.position.y) * (14.0 * dt).clamp(0.0, 1.0);
    }
    camera.viewfinder.position = Vector2(newX, newY);
  }

  @override
  void onGameResize(Vector2 size) {
    super.onGameResize(size);
    if (size.y > 0) {
      final target = isFullFacilityView ? (size.y / mapHeight) : (size.y / targetVisibleHeight);
      camera.viewfinder.zoom = target;
      _updateCamera(0.016);
    }
  }

  @override
  void onPointerMove(PointerMoveEvent event) {
    lastPointerScreenPosition = event.localPosition.clone();
    lastPointerWorldPosition = camera.globalToLocal(event.localPosition);
  }

  @override
  void onTapDown(TapDownEvent event) {
    final worldPos = camera.globalToLocal(event.localPosition);
    shootWebAtPointer(worldPos);
  }

  @override
  void onTapUp(TapUpEvent event) {
    releaseWeb();
  }

  @override
  void onTapCancel(TapCancelEvent event) {
    releaseWeb();
  }

  @override
  KeyEventResult onKeyEvent(KeyEvent event, Set<LogicalKeyboardKey> keysPressed) {
    final isDown = event is KeyDownEvent || event is KeyRepeatEvent;

    if (event.logicalKey == LogicalKeyboardKey.arrowLeft || event.logicalKey == LogicalKeyboardKey.keyA) {
      if (isDown) {
        startMoveLeft();
      } else {
        stopMoveLeft();
      }
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.arrowRight || event.logicalKey == LogicalKeyboardKey.keyD) {
      if (isDown) {
        startMoveRight();
      } else {
        stopMoveRight();
      }
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.arrowUp ||
        event.logicalKey == LogicalKeyboardKey.keyW ||
        event.logicalKey == LogicalKeyboardKey.space) {
      if (isDown) jump();
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.arrowDown || event.logicalKey == LogicalKeyboardKey.keyS) {
      if (isDown) dropDownPlatform();
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.keyJ) {
      if (isDown) attackPunch();
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.keyK) {
      if (isDown) attackKick();
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.keyL) {
      if (isDown) useSkill();
      return KeyEventResult.handled;
    }

    return KeyEventResult.ignored;
  }
}
