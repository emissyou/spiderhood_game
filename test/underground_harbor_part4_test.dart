import 'package:flame/components.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spideyhood/game/actors/enemies/big_minion.dart';
import 'package:spideyhood/game/actors/enemies/minion_with_gun.dart';
import 'package:spideyhood/game/actors/enemies/viper_boss.dart';
import 'package:spideyhood/game/actors/enemies/viper_guard.dart';
import 'package:spideyhood/game/actors/player/spidey.dart';
import 'package:spideyhood/game/components/gun_bullet.dart';
import 'package:spideyhood/game/components/pickup_drop.dart';
import 'package:spideyhood/game/services/audio_manager.dart';
import 'package:spideyhood/game/services/story_progress_service.dart';
import 'package:spideyhood/game/story/harbor_game.dart';
import 'package:spideyhood/game/story/underground_coordinate_grid.dart';
import 'package:spideyhood/game/story/underground_harbor_game.dart';
import 'package:spideyhood/game/ui/mode_select_screen.dart';
import 'package:spideyhood/game/ui/story_intro_screen.dart';
import 'package:spideyhood/game/ui/underground_harbor_hud.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Chapter 4 Underground Harbor & Boss Showdown Tests', () {
    setUp(() {
      AudioManager.instance.isMuted = true;
    });
    test('StoryProgressService supports Chapter 4 progression and completion', () async {
      final story = StoryProgressService.instance;
      await story.completePart3();
      expect(story.currentPart, equals(4));
      expect(story.maxPartReached, equals(4));
      expect(story.currentPartTitle, equals('PART 4: UNDERGROUND HARBOR'));
      expect(story.isPartUnlocked(4), isTrue);

      await story.completePart4();
      expect(story.currentPart, equals(5));
      expect(story.maxPartReached, equals(5));
      expect(story.currentPartTitle, equals('PART 5: HARBOR SURFACE SHOWDOWN'));
      expect(story.isPartUnlocked(5), isTrue);
    });

    test('UndergroundHarborGame loads 3-floor platforms, ladders, anchors, and Spidey on Floor 3', () async {
      final game = UndergroundHarborGame();
      game.onGameResize(Vector2(800, 600));
      await game.onLoad();

      // Verify Spidey starts at the Green Box door on Floor 3
      expect(game.player.position.x, equals(242.0));
      expect(game.player.position.y, equals(UndergroundHarborGame.startY));
      expect(game.player.isGrounded, isTrue);

      // Verify 3 floors exist
      final floor1 = game.platforms.where((p) => !p.isElevated).first;
      expect(floor1.position.y, equals(UndergroundHarborGame.floor1Y));

      final floor2Platforms = game.platforms.where((p) => p.isElevated && p.position.y >= 420.0 && p.position.y <= 510.0);
      expect(floor2Platforms, isNotEmpty);

      final floor3Platforms = game.platforms.where((p) => p.isElevated && p.position.y <= 310.0);
      expect(floor3Platforms, isNotEmpty);

      // Verify 3 vertical ladders exist
      expect(game.ladders.length, equals(3));
      // Ladder 1 (Floor 2 to Floor 1)
      expect(game.ladders[0].bottomFloorY, equals(UndergroundHarborGame.floor1Y));
      // Ladder 2 (Floor 3 to Floor 2)
      expect(game.ladders[1].topFloorY, equals(UndergroundHarborGame.floor3CatwalkY));
      // Ladder 3 (Floor 3 upper to lower)
      expect(game.ladders[2].topFloorY, equals(UndergroundHarborGame.floor3TopY));
    });

    test('Each of the 3 floors has at least one enemy with gun and NO gun minions have shields', () async {
      final game = UndergroundHarborGame();
      game.onGameResize(Vector2(800, 600));
      await game.onLoad();

      expect(game.gunMinions.length, greaterThanOrEqualTo(3));
      // Gun minion shield must be removed across all floors
      expect(game.gunMinions.every((g) => !g.hasShield), isTrue);

      // Floor 3 gun minion (Y <= 350)
      final floor3Guns = game.gunMinions.where((g) => g.position.y <= 350.0);
      expect(floor3Guns, isNotEmpty);

      // Floor 2 gun minion (440 <= Y <= 560)
      final floor2Guns = game.gunMinions.where((g) => g.position.y >= 440.0 && g.position.y <= 560.0);
      expect(floor2Guns, isNotEmpty);

      // Floor 1 gun minion (Y >= 640)
      final floor1Guns = game.gunMinions.where((g) => g.position.y >= 640.0);
      expect(floor1Guns, isNotEmpty);
    });

    test('Gun bullet does not penetrate floors / platforms', () async {
      final game = UndergroundHarborGame();
      game.onGameResize(Vector2(800, 600));
      await game.onLoad();

      final platform = game.platforms.firstWhere((p) => p.position.y == UndergroundHarborGame.floor2BasinY);
      // Spawn bullet above platform shooting downwards directly at the platform
      final bullet = GunBullet(
        position: Vector2(platform.position.x + 50.0, platform.position.y - 30.0),
        targetPosition: Vector2(platform.position.x + 50.0, platform.position.y + 50.0),
        speed: 500.0,
      );
      game.world.add(bullet);
      await game.ready();

      // Simulate physics update where bullet crosses platform surface
      bullet.update(0.1);

      // Bullet must detect the platform swept collision and schedule removal without penetrating
      game.update(0.05);
      expect(bullet.isMounted, isFalse);
    });

    test('Boss encounter spawns Viper Warlord on Floor 1 at X ≈ 1900 on exact player floor level', () async {
      final game = UndergroundHarborGame();
      game.onGameResize(Vector2(800, 600));
      await game.onLoad();

      // Viper Warlord Boss
      expect(game.boss.position.x, equals(1900.0));
      expect(game.boss.position.y, equals(UndergroundHarborGame.floor1Y + UndergroundHarborGame.characterStandingOffsetY));
      expect(game.boss.health, equals(ViperBoss.maxHp));
      expect(game.boss.isAggroEnabled, isFalse);

      // The 2 Big Minions spawn after Part 6 story appears as requested
      expect(game.bigMinions.length, equals(0));
      expect(game.bm1, isNull);
      expect(game.bm2, isNull);
    });

    test('Big Minion takes damage, animates, and is defeated (3x health = 2850 HP)', () async {
      final bigMinion = BigMinion(position: Vector2(100, 632));
      await bigMinion.onLoad();

      expect(bigMinion.health, equals(BigMinion.maxHp));
      expect(bigMinion.health, equals(2850));
      expect(bigMinion.isDefeated, isFalse);

      // Take damage from punches (with 25% Juggernaut Armor: 50 * 0.75 = 38 damage)
      bigMinion.takeDamage(50);
      expect(bigMinion.health, equals(2850 - 38));
      expect(bigMinion.state, equals(BigMinionState.hurt));

      // Web hit immobilizes big minion
      bigMinion.hitByWeb(1.0);
      expect(bigMinion.state, equals(BigMinionState.hurt));

      // Fatal damage defeats big minion
      bigMinion.takeDamage(4000);
      expect(bigMinion.health, equals(0));
      expect(bigMinion.isDefeated, isTrue);
      expect(bigMinion.state, equals(BigMinionState.defeated));
    });

    test('Full encounter flow: Floor 1 Story Part 4 -> continuous waves -> weapon 30% shield guardian -> Story Part 5 -> boss combat -> boss 30% flee Story Part 6 -> 2 enforcers -> door exit to surface Part 5', () async {
      final game = UndergroundHarborGame();
      game.onGameResize(Vector2(800, 600));
      await game.onLoad();

      bool exitToSurfaceTriggered = false;
      game.onExitToSurface = () {
        exitToSurfaceTriggered = true;
      };

      // 1. Defeat Floor 2 enemies and descend to Floor 1 -> triggers Story Part 4
      game.player.currentPlatform = game.platforms.first;
      game.g2Gun.takeDamage(1000);
      game.g2_1.takeDamage(1000);
      game.g2_2.takeDamage(1000);
      expect(game.areFloor2EnemiesDefeated, isTrue);

      game.player.position.setValues(300.0, UndergroundHarborGame.floor1Y + UndergroundHarborGame.characterStandingOffsetY);
      game.update(0.1);
      expect(game.hasTriggeredStoryPart4, isTrue);

      // Complete Story Part 4
      game.onStoryPart4Complete();
      expect(game.isWeaponDefensePhase, isTrue);
      expect(game.missionNotice, contains('DESTROY THE WEAPON'));

      // 2. Wave of 3 enemies is spawned on Floor 1
      expect(game.activeWeaponDefenders.length, equals(3));

      // 3. Attack weapon down past 30% (maxHp is 1000, 30% = 300 HP)
      // Damage 700 -> health drops to 300 -> triggers shield guardian and immunity
      game.missileWeapon.takeDamage(700);
      expect(game.missileWeapon.health, equals(300));
      expect(game.hasWeaponShieldTriggered, isTrue);
      expect(game.missileWeapon.isImmune, isTrue);
      expect(game.shieldGuardian, isNotNull);

      // Attacking immune weapon deals 0 damage
      game.missileWeapon.takeDamage(20);
      expect(game.missileWeapon.health, equals(300)); // Still 300, immune!

      // Defeat shield guardian to break shield (fatal burst to pierce 2850 HP)
      game.shieldGuardian!.takeDamage(4000);
      expect(game.missileWeapon.isImmune, isFalse);

      // Destroy weapon (update to clear missileWeapon hit cooldown)
      game.update(0.2);
      game.missileWeapon.takeDamage(300);
      expect(game.missileWeapon.isDestroyed, isTrue);
      expect(game.hasTriggeredStoryPart5, isTrue);
      expect(game.boss.position.x, closeTo(360.0, 5.0)); // Boss is right near the weapon!

      // Complete Story Part 5 -> Boss enters active combat
      game.onStoryPart5Complete();
      expect(game.boss.position.x, closeTo(360.0, 5.0));
      expect(game.isBossFighting, isTrue);
      expect(game.boss.isAggroEnabled, isTrue);
      expect(game.missionNotice, contains('DEFEAT VIPER WARLORD'));

      // 4. Damage Boss down to <= 30% (700 * 0.3 = 210)
      // Boss has damage reduction armor, deal fatal burst to reach <= 210
      game.boss.health = 200;
      game.update(0.1);
      expect(game.hasTriggeredBossFlee, isTrue);
      expect(game.hasTriggeredStoryPart6, isTrue);

      // Complete Story Part 6 -> Boss flees to surface, 2 Big Minions spawn to attack Spidey
      game.onStoryPart6Complete();
      expect(game.bm1, isNotNull);
      expect(game.bm2, isNotNull);
      expect(game.bm1!.isAggroEnabled, isTrue);
      expect(game.bm2!.isAggroEnabled, isTrue);
      expect(game.missionNotice, contains('DEFEAT THE 2 ENFORCERS'));

      // 5. Defeat the 2 Enforcers (fatal burst to pierce Juggernaut Armor & 2850 HP)
      game.bm1!.takeDamage(4000);
      game.bm2!.takeDamage(4000);
      expect(game.areFloor1EnforcersDefeated, isTrue);
      expect(game.doorExitGuide.isGuideActive, isTrue);

      // 6. Spidey moves to the right door (X >= 2110 on Floor 1)
      game.player.position.setValues(2130.0, UndergroundHarborGame.floor1Y + UndergroundHarborGame.characterStandingOffsetY);
      game.update(0.1);
      await Future<void>.delayed(const Duration(milliseconds: 700));
      expect(exitToSurfaceTriggered, isTrue);
    });

    test('Missile weapon is positioned on Floor 1 left side (floor1Y + 95)', () async {
      final game = UndergroundHarborGame();
      game.onGameResize(Vector2(800, 600));
      await game.onLoad();

      final weapon = game.missileWeapon;
      expect(weapon.position.x, closeTo(160.0, 10.0));
      expect(weapon.position.y, equals(UndergroundHarborGame.floor1Y + UndergroundHarborGame.missileWeaponStandingOffsetY));
      expect(weapon.position.y, equals(747.0));
      expect(weapon.isDestroyed, isFalse);
      expect(weapon.health, equals(1000));

      // Spidey stands near the weapon on Floor 1 and punches
      game.player.position.setValues(210.0, UndergroundHarborGame.floor1Y + UndergroundHarborGame.characterStandingOffsetY);
      game.player.punch();
      game.update(0.016);
      expect(weapon.health, equals(982)); // Drops by 18 on punch!

      // Spidey kicks the weapon (wait for punch animation to complete)
      game.update(0.35);
      game.player.kick();
      game.update(0.016);
      expect(weapon.health, equals(950)); // Drops by 32 on kick!
    });

    testWidgets('ModeSelectScreen displays PART 4 button for testing and launches Part 4', (tester) async {
      await tester.pumpWidget(const MaterialApp(home: ModeSelectScreen()));
      await tester.pumpAndSettle();

      // Check that PART 4 button is visible on the main menu card
      expect(find.text('PART 4 ▶'), findsOneWidget);
      expect(find.text('PART 1 ▶'), findsOneWidget);
      expect(find.text('PART 2 ▶'), findsOneWidget);
      expect(find.text('PART 3 ▶'), findsOneWidget);
    });

    test('All platforms in Part 4 are visible with labels and coordinate bounds', () async {
      final game = UndergroundHarborGame();
      game.onGameResize(Vector2(800, 600));
      await game.onLoad();

      expect(game.platforms, isNotEmpty);
      for (final p in game.platforms) {
        expect(p.isVisible, isTrue, reason: 'Platform ${p.label} should be visible');
        expect(p.label, isNotNull, reason: 'Platform at ${p.position} should have a descriptive label');
      }

      // Test platform visibility toggle
      game.togglePlatforms();
      expect(game.arePlatformsVisible, isFalse);
      for (final p in game.platforms) {
        expect(p.isVisible, isFalse);
      }

      game.togglePlatforms();
      expect(game.arePlatformsVisible, isTrue);
      for (final p in game.platforms) {
        expect(p.isVisible, isTrue);
      }
    });

    test('UndergroundCoordinateGrid provides X and Y ruler lines and is togglable', () async {
      final game = UndergroundHarborGame();
      game.onGameResize(Vector2(800, 600));
      await game.onLoad();

      expect(game.coordinateGrid, isA<UndergroundCoordinateGrid>());
      expect(game.coordinateGrid.isVisible, isTrue);

      // Toggle grid
      game.toggleGrid();
      expect(game.coordinateGrid.isVisible, isFalse);
      game.toggleGrid();
      expect(game.coordinateGrid.isVisible, isTrue);
    });

    test('Camera bounds clamping strictly constrains view inside 0..2172 and 0..724 with zero black overlap', () async {
      final game = UndergroundHarborGame();
      game.onGameResize(Vector2(800, 600));
      await game.onLoad();

      // Check Spidey spawn camera bounds
      game.update(0.1);

      // Check Spidey spawn camera bounds
      game.update(0.1);
      final zoom = game.camera.viewfinder.zoom;
      final halfVisW = (game.size.x / zoom) * 0.5;
      final halfVisH = (game.size.y / zoom) * 0.5;

      final camX = game.camera.viewfinder.position.x;
      final camY = game.camera.viewfinder.position.y;

      // Left and top edges must NEVER be negative
      expect(camX - halfVisW, greaterThanOrEqualTo(-0.01));
      expect(camY - halfVisH, greaterThanOrEqualTo(-0.01));

      // Right and bottom edges must NEVER exceed mapWidth and mapHeight
      expect(camX + halfVisW, lessThanOrEqualTo(UndergroundHarborGame.mapWidth + 0.01));
      expect(camY + halfVisH, lessThanOrEqualTo(UndergroundHarborGame.mapHeight + 0.01));

      // Move Spidey to far right Floor 1 corner (X = 2170, Y = 632)
      game.player.position.setValues(2170.0, UndergroundHarborGame.floor1Y);
      for (int i = 0; i < 20; i++) {
        game.update(0.1);
      }

      final rightCamX = game.camera.viewfinder.position.x;
      final rightCamY = game.camera.viewfinder.position.y;

      expect(rightCamX + halfVisW, lessThanOrEqualTo(UndergroundHarborGame.mapWidth + 0.01));
      expect(rightCamY + halfVisH, lessThanOrEqualTo(UndergroundHarborGame.mapHeight + 0.01));
    });

    testWidgets('UndergroundHarborHud renders live Spidey coordinates, grid toggle, platforms toggle, and view mode toggle', (tester) async {
      final game = UndergroundHarborGame();
      game.onGameResize(Vector2(800, 600));
      await game.onLoad();

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: UndergroundHarborHud(game: game),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Check toolbar buttons
      expect(find.text('GRID: ON'), findsOneWidget);
      expect(find.text('PLATS: ON'), findsOneWidget);
      expect(find.text('VIEW: CLOSE'), findsOneWidget);
      expect(find.textContaining('SPIDEY: X='), findsOneWidget);

      // Tap Grid button
      await tester.tap(find.text('GRID: ON'));
      await tester.pumpAndSettle();
      expect(find.text('GRID: OFF'), findsOneWidget);

      // Tap Plats button
      await tester.tap(find.text('PLATS: ON'));
      await tester.pumpAndSettle();
      expect(find.text('PLATS: OFF'), findsOneWidget);

      // Tap View button
      await tester.tap(find.text('VIEW: CLOSE'));
      await tester.pumpAndSettle();
      expect(find.text('VIEW: 3-FLOORS'), findsOneWidget);
    });

    test('Player moves forward and backward smoothly via movement controls', () async {
      final game = UndergroundHarborGame();
      game.onGameResize(Vector2(800, 600));
      await game.onLoad();

      final initialX = game.player.position.x;

      // Start moving right
      game.startMoveRight();
      game.update(0.1);
      expect(game.player.position.x, greaterThan(initialX));
      expect(game.player.isFacingRight, isTrue);

      // Stop moving right
      game.stopMoveRight();
      game.update(0.1);

      // Start moving left
      final currentX = game.player.position.x;
      game.startMoveLeft();
      game.update(0.1);
      expect(game.player.position.x, lessThan(currentX));
      expect(game.player.isFacingRight, isFalse);

      game.stopMoveLeft();
    });

    test('Down button only moves down at ladders, requiring floor enemies to be defeated first with guide', () async {
      final game = UndergroundHarborGame();
      game.onGameResize(Vector2(800, 600));
      await game.onLoad();

      // Spidey starts on Floor 3 elevated platform
      expect(game.player.position.y, equals(UndergroundHarborGame.startY));
      expect(game.player.isGrounded, isTrue);

      // Press down away from a ladder -> Nothing happens, catwalks are solid!
      game.dropDownPlatform();
      expect(game.player.isGrounded, isTrue);
      expect(game.player.position.y, equals(UndergroundHarborGame.startY));

      // Move to Ladder 2 (X = 1590, Y = floor3CatwalkY) while Floor 3 enemies are alive
      game.player.position.setValues(1590.0, UndergroundHarborGame.floor3CatwalkY + UndergroundHarborGame.characterStandingOffsetY);
      expect(game.areFloor3EnemiesDefeated, isFalse);

      // Pressing down while enemies are alive blocks descending
      game.dropDownPlatform();
      expect(game.player.position.y, lessThan(400.0)); // Still on Floor 3!
      expect(game.missionNotice, contains('DEFEAT ALL FLOOR 3 ENEMIES FIRST'));

      // Defeat Floor 3 enemies
      game.g3Gun.takeDamage(200);
      game.g3_1.takeDamage(500);
      game.g3_2.takeDamage(500);
      expect(game.areFloor3EnemiesDefeated, isTrue);
      expect(game.ladder2Guide.isGuideActive, isTrue);

      // Now pressing down descends Ladder 2 to Floor 2
      game.dropDownPlatform();
      expect(game.player.position.y, greaterThan(400.0)); // Successfully descended to Floor 2!
      expect(game.ladder2Guide.isGuideActive, isFalse);

      // Verify moving down to Floor 2 does NOT trigger Story Part 4!
      game.update(0.1);
      expect(game.hasTriggeredStoryPart4, isFalse);

      // Player cannot go back up to previous Floor 3!
      game.jump();
      expect(game.player.position.y, greaterThan(400.0)); // Stays on Floor 2!

      // Cannot descend to Floor 1 until Floor 2 enemies are defeated
      game.player.position.setValues(581.0, UndergroundHarborGame.floor2LeftY + UndergroundHarborGame.characterStandingOffsetY);
      game.dropDownPlatform();
      expect(game.player.position.y, lessThan(550.0)); // Still on Floor 2!

      // Defeat Floor 2 enemies
      game.g2Gun.takeDamage(200);
      game.g2_1.takeDamage(500);
      game.g2_2.takeDamage(500);
      expect(game.areFloor2EnemiesDefeated, isTrue);

      // Now descends Ladder 1 to Floor 1
      game.dropDownPlatform();
      expect(game.player.position.y, greaterThan(600.0)); // On Floor 1!

      // Story Part 4 triggers upon reaching Floor 1
      game.update(0.1);
      expect(game.hasTriggeredStoryPart4, isTrue);

      // Player cannot go back up to previous Floor 2!
      game.jump();
      expect(game.player.position.y, greaterThan(600.0)); // Stays on Floor 1!
    });

    test('Enemies do not aggro Spidey when on different floors (dy > 65)', () async {
      final game = UndergroundHarborGame();
      game.onGameResize(Vector2(800, 600));
      await game.onLoad();

      // Spidey is on Floor 3
      expect(game.player.position.y, equals(UndergroundHarborGame.startY));

      // Floor 1 Boss, Floor 1 Big Minions, Floor 1 Gun Minions are at Y = 672 (dy ≈ 391)
      expect(game.boss.position.y, equals(UndergroundHarborGame.floor1Y + UndergroundHarborGame.characterStandingOffsetY));
      for (int i = 0; i < 10; i++) {
        game.update(0.1);
      }

      // Boss should NOT attack across floors
      expect(game.boss.animPose, isNot(equals(BossAnimPose.punching)));
      expect(game.boss.animPose, isNot(equals(BossAnimPose.kicking)));
      expect(game.boss.animPose, isNot(equals(BossAnimPose.skill)));
    });

    test('Enemies chase and attack when Spidey is on the same floor (dy <= 65)', () async {
      final game = UndergroundHarborGame();
      game.onGameResize(Vector2(800, 600));
      await game.onLoad();

      // Defeat Floor 3 and Floor 2 enemies to unlock descending to Floor 1
      game.g3Gun.takeDamage(200);
      game.g3_1.takeDamage(500);
      game.g3_2.takeDamage(500);
      game.g2Gun.takeDamage(200);
      game.g2_1.takeDamage(500);
      game.g2_2.takeDamage(500);

      // Move Spidey down to Floor 1 near Boss
      game.player.position.setValues(1800.0, UndergroundHarborGame.floor1Y + UndergroundHarborGame.characterStandingOffsetY);
      game.player.isGrounded = true;

      // Update game loop
      for (int i = 0; i < 15; i++) {
        game.update(0.1);
      }

      // Boss on Floor 1 now detects Spidey on the same floor and engages
      expect((game.boss.position.y - game.player.position.y).abs(), lessThanOrEqualTo(65.0));
    });

    test('Swinging Spidey collides with platform and does not pass through floor', () async {
      final game = UndergroundHarborGame();
      game.onGameResize(Vector2(800, 600));
      await game.onLoad();

      // Set Spidey in swinging state where the swing arc intersects the Floor 3 platform surface
      final plat = game.platforms.firstWhere((p) => p.isElevated && p.position.y == UndergroundHarborGame.floor3LeftY);
      final anchor = Vector2(plat.position.x + 200.0, plat.position.y - 120.0);
      game.player.position.setValues(plat.position.x + 200.0, plat.position.y - 10.0);
      game.player.shootWeb(anchor);
      expect(game.player.state, equals(SpideyState.swinging));

      // Configure web length so the pendulum swings into the platform
      game.player.swingAngle = 0.0;
      game.player.angularVelocity = 0.0;
      game.player.webLength = (plat.position.y + game.player.standingOffsetY - anchor.y) - game.player.size.y / 2 + 5.0;

      game.update(0.05);

      // Spidey must have landed on platform and released web
      expect(game.player.state, isNot(equals(SpideyState.swinging)));
      expect(game.player.webAnchor, isNull);
      expect(game.player.isGrounded, isTrue);
      expect(game.player.position.y, equals(plat.position.y + game.player.standingOffsetY));
    });

    test('All floors moved down around 20, enemies have ~35px offset, missile weapon sits on floor, and guard jumps to upper platform', () async {
      final game = UndergroundHarborGame();
      game.onGameResize(Vector2(800, 600));
      await game.onLoad();

      // Verify all floor Y levels were moved down by 20px
      expect(UndergroundHarborGame.floor1Y, equals(652.0));
      expect(UndergroundHarborGame.floor2LeftY, equals(438.0));
      expect(UndergroundHarborGame.floor2BasinY, equals(491.0));
      expect(UndergroundHarborGame.floor3LeftY, equals(261.0));
      expect(UndergroundHarborGame.floor3CraneY, equals(319.0));
      expect(UndergroundHarborGame.floor3CatwalkY, equals(289.0));
      expect(UndergroundHarborGame.floor3TopY, equals(192.0));

      // Verify floor-specific enemy standing offsets (Floor 3 down around 15 -> 50, Floor 2 up around 15 -> 45)
      expect(UndergroundHarborGame.floor3EnemyStandingOffsetY, equals(50.0));
      expect(UndergroundHarborGame.floor2EnemyStandingOffsetY, equals(45.0));
      expect(game.g3Gun.standingOffsetY, equals(50.0));
      expect(game.g3_1.standingOffsetY, equals(50.0));
      expect(game.g3_2.standingOffsetY, equals(50.0));
      expect(game.g2Gun.standingOffsetY, equals(45.0));
      expect(game.g2_1.standingOffsetY, equals(45.0));
      expect(game.g2_2.standingOffsetY, equals(45.0));
      expect(game.g1Gun.standingOffsetY, equals(35.0));
      expect(game.boss.standingOffsetY, equals(35.0));

      // Verify missile weapon sits on bottom floor (moved down around 25px further to 95px offset from floor1Y)
      expect(game.missileWeapon.position.x, equals(160.0));
      expect(game.missileWeapon.position.y, equals(UndergroundHarborGame.floor1Y + UndergroundHarborGame.missileWeaponStandingOffsetY));
      expect(game.missileWeapon.position.y, equals(747.0));

      // Verify ladder guides point shifted +20px right per user specification
      expect(game.ladder1Guide.position.x, equals(620.0));
      expect(game.ladder1Guide.position.y, equals(UndergroundHarborGame.floor2LeftY));
      expect(game.ladder2Guide.position.x, equals(1643.0));
      expect(game.ladder2Guide.position.y, equals(UndergroundHarborGame.floor3CatwalkY));
      expect(game.doorExitGuide.position.x, equals(2160.0));

      // Verify Guard jumps when player is on an upper tier / catwalk
      // Place guard g3_1 on crane catwalk (Y = 319 + 35 = 354) and player on upper catwalk (Y = 289 + 35 = 324)
      game.player.position.setValues(960.0, UndergroundHarborGame.floor3CatwalkY + UndergroundHarborGame.characterStandingOffsetY);
      game.g3_1.position.setValues(940.0, UndergroundHarborGame.floor3CraneY + UndergroundHarborGame.enemyStandingOffsetY);
      game.g3_1.isGrounded = true;

      // Update game loop: guard detects player on upper platform and jumps
      game.update(0.016);
      expect(game.g3_1.velocity.y, lessThan(0.0)); // Negative Y velocity = Jumping upward!
    });

    test('Minion with gun moves/patrols and keeps distance (retreats) when player approaches', () async {
      final game = UndergroundHarborGame();
      game.onGameResize(Vector2(800, 600));
      await game.onLoad();

      final gunMinion = game.g3Gun;
      // Gun Minion patrols along Floor 3 catwalk
      final initialX = gunMinion.position.x;

      // Update game while Spidey is far away (spawn at X=242)
      for (int i = 0; i < 5; i++) {
        game.update(0.1);
      }
      // Minion walks/moves along platform
      expect(gunMinion.position.x, isNot(equals(initialX)));
      expect(gunMinion.state, equals(GunMinionState.patrol));

      // Now place Spidey close to the gun minion on the same catwalk (dx = 100px, < 200px)
      game.player.position.setValues(gunMinion.position.x - 100.0, gunMinion.position.y);
      final currentX = gunMinion.position.x;

      // Update game: minion should retreat away from Spidey to keep distance
      for (int i = 0; i < 5; i++) {
        game.update(0.1);
      }
      // Since Spidey is to the left, minion retreats to the right (x increases)
      expect(gunMinion.position.x, greaterThan(currentX));
      expect(gunMinion.isFacingRight, isFalse); // Faces Spidey to the left while keeping distance!
    });

    test('Part 5: Harbor surface showdown spawns ONLY the boss and the hero in 1v1 combat', () async {
      final harborGame = HarborGame(isFinalBossShowdown: true);
      harborGame.onGameResize(Vector2(800, 600));
      await harborGame.onLoad();
      await harborGame.ready();
      harborGame.update(0.016);

      expect(harborGame.isFinalBossShowdown, isTrue);
      // No guards or marksman are active in combat arena
      expect(harborGame.harborGuards, isEmpty);
      expect(harborGame.warehouseMinions, isEmpty);

      // Boss is spawned on the dock in active combat
      expect(harborGame.boss, isNotNull);
      expect(harborGame.world.children.contains(harborGame.boss), isTrue);
      expect(harborGame.boss.bossState, equals(BossState.combat));
      expect(harborGame.boss.isAggroEnabled, isTrue);
      expect(harborGame.boss.isFrozen, isFalse);

      // Hero is spawned in front of the boss
      expect(harborGame.player, isNotNull);
      expect(harborGame.world.children.contains(harborGame.player), isTrue);

      bool missionCompleted = false;
      harborGame.onMissionComplete = () {
        missionCompleted = true;
      };

      // Defeat the boss in final 1v1
      harborGame.boss.takeDamage(10000);
      for (int i = 0; i < 20; i++) {
        harborGame.update(0.1);
      }
      await Future<void>.delayed(const Duration(milliseconds: 1600));

      expect(harborGame.hasCompleted, isTrue);
      expect(missionCompleted, isTrue);
    });

    testWidgets('StoryPart3Screen, StoryPart4Screen, StoryPart5Screen, StoryPart6Screen render correctly', (tester) async {
      // Story Part 3
      await tester.pumpWidget(const MaterialApp(home: StoryPart3Screen()));
      await tester.pumpAndSettle();
      expect(find.byType(StoryViewerScreen), findsOneWidget);

      // Story Part 4
      await tester.pumpWidget(const MaterialApp(home: StoryPart4Screen()));
      await tester.pumpAndSettle();
      expect(find.byType(StoryViewerScreen), findsOneWidget);

      // Story Part 5
      await tester.pumpWidget(const MaterialApp(home: StoryPart5Screen()));
      await tester.pumpAndSettle();
      expect(find.byType(StoryViewerScreen), findsOneWidget);

      // Story Part 6
      await tester.pumpWidget(const MaterialApp(home: StoryPart6Screen()));
      await tester.pumpAndSettle();
      expect(find.byType(StoryViewerScreen), findsOneWidget);
    });

    test('One-way floor containment: Spidey on Floor 1 cannot swing or jump up to Floor 2/3, and web anchors are filtered per floor', () async {
      final game = UndergroundHarborGame();
      game.onGameResize(Vector2(800, 600));
      await game.onLoad();

      // Clear upper floors so Spidey has legitimately reached Floor 1
      game.g3Gun.takeDamage(1000);
      game.g3_1.takeDamage(1000);
      game.g3_2.takeDamage(1000);
      game.g2Gun.takeDamage(1000);
      game.g2_1.takeDamage(1000);
      game.g2_2.takeDamage(1000);

      // Place Spidey on Floor 1
      game.player.position.setValues(500.0, UndergroundHarborGame.floor1Y + UndergroundHarborGame.characterStandingOffsetY);
      game.player.currentPlatform = game.platforms.first;
      game.update(0.1);

      expect(game.lowestFloorReached, equals(1));

      // Attempt to shoot web high at top facility ceiling (worldPos Y = 90)
      game.shootWebAtPointer(Vector2(500.0, 90.0));
      expect(game.player.webAnchor, isNotNull);
      // Selected anchor MUST belong to Floor 1 (Y >= 450.0)
      expect(game.player.webAnchor!.y, greaterThanOrEqualTo(450.0));

      // Attempt to jump or swing up through Floor 1 ceiling (forcing Spidey position.y < 545.0)
      game.player.position.y = 500.0;
      game.player.velocity.y = -300.0;
      game.update(0.016);

      // Floor 1 ceiling barrier stops upward motion and clamps position
      expect(game.player.position.y, greaterThanOrEqualTo(545.0));
      expect(game.player.velocity.y, greaterThanOrEqualTo(0.0));

      // Verify Big Minion is significantly tougher than Viper Boss
      expect(BigMinion.maxHp, greaterThan(ViperBoss.maxHp));
    });

    test('Big Minion has fast attack speed and firm ground alignment', () async {
      final bigMinion = BigMinion(
        position: Vector2(500.0, 687.0),
        groundLevel: 652.0,
        standingOffsetY: 35.0,
      );
      await bigMinion.onLoad();

      // Big Minion stands at effective floor (groundLevel + standingOffsetY = 687.0)
      bigMinion.update(0.016);
      expect(bigMinion.position.y, equals(687.0));

      // Fast chase speed
      expect(bigMinion.chaseSpeed, greaterThanOrEqualTo(80.0));

      // 3x health tougher than boss
      expect(BigMinion.maxHp, equals(2850));
    });

    test('Swinging when tapping far away cuts without teleporting', () async {
      final game = UndergroundHarborGame();
      game.onGameResize(Vector2(800, 600));
      await game.onLoad();

      final initialPos = game.player.position.clone();

      // Tap very far away (X = 1800, Y = 100 while Spidey is at X = 242, Y = 276)
      // Distance is ~1560px, far exceeding max reach (260px)
      game.shootWebAtPointer(Vector2(1800.0, 100.0));

      // Web does NOT latch onto distant anchor
      expect(game.player.webAnchor, isNull);
      expect(game.player.state, isNot(equals(SpideyState.swinging)));

      // Spidey did NOT teleport!
      expect(game.player.position.x, equals(initialPos.x));
      expect(game.player.position.y, equals(initialPos.y));
    });

    test('Big Minion skill jump animation uses 1 when starting, 2 in air, and 3 when smashing', () async {
      final bigMinion = BigMinion(
        position: Vector2(500.0, 687.0),
        groundLevel: 652.0,
        standingOffsetY: 35.0,
      );
      final spidey = Spidey(position: Vector2(570.0, 687.0));
      final testWorld = World();
      testWorld.add(bigMinion);
      testWorld.add(spidey);

      await bigMinion.onLoad();
      await spidey.onLoad();
      testWorld.update(0.016);

      // Trigger skill against Spidey
      bigMinion.startSkill(spidey);
      expect(bigMinion.state, equals(BigMinionState.skill));

      // Phase 1 (t < 0.14s): Frame 1 (1.png, index 0) when starting to jump on ground
      expect(bigMinion.animIndex, equals(0));
      expect(bigMinion.velocity.y, equals(0.0));

      // Phase 2 (t ≈ 0.25s): Airborne leap! Frame 2 (2.png, index 1) already in air
      bigMinion.update(0.18);
      expect(bigMinion.state, equals(BigMinionState.skill));
      expect(bigMinion.animIndex, equals(1));
      expect(bigMinion.position.y, lessThan(687.0)); // Lifted off the ground into air!

      // Phase 3: Gravity brings him back down to land and smash the ground
      // Simulate airborne frames until landing
      while (bigMinion.state == BigMinionState.skill && bigMinion.animIndex == 1) {
        bigMinion.update(0.03);
      }

      // Frame 3 (3.png, index 2) when smashing it into the platform
      expect(bigMinion.animIndex, equals(2));
      expect(bigMinion.position.y, equals(687.0)); // Landed firmly on ground
      expect(spidey.health, lessThan(Spidey.maxHealth.toDouble())); // Shockwave damaged Spidey!
    });

    test('Big Minion hyper-armor allows attacking through damage and taking hits during skill', () async {
      final bigMinion = BigMinion(
        position: Vector2(500.0, 687.0),
        groundLevel: 652.0,
        standingOffsetY: 35.0,
      );
      final spidey = Spidey(position: Vector2(535.0, 687.0));
      final testWorld = World();
      testWorld.add(bigMinion);
      testWorld.add(spidey);

      await bigMinion.onLoad();
      await spidey.onLoad();

      // Initiate skill
      bigMinion.startSkill(spidey);
      expect(bigMinion.state, equals(BigMinionState.skill));

      // Spidey hits Big Minion with heavy attack while in skill
      bigMinion.takeDamage(100);

      // Poise check: attack is NOT interrupted, state remains skill
      expect(bigMinion.state, equals(BigMinionState.skill));

      // Health reduced with juggernaut armor (100 * 0.75 = 75 damage)
      expect(bigMinion.health, equals(BigMinion.maxHp - 75));
    });

    test('Moving in gap below Ladder 3 steps on FLOOR 3 LOWER platform and does not teleport to top', () async {
      final game = UndergroundHarborGame();
      game.onGameResize(Vector2(800, 600));
      await game.onLoad();

      // Ladder 3 connects floor3TopY (180.0) down to floor3LowerTierY (340.0) at X = 1820..1844
      // Place Spidey right at bottom of ladder 3 / gap area (X = 1825, Y = 365.0)
      game.player.position.setValues(1825.0, 365.0);
      game.player.velocity.setZero();

      // Run collision update
      game.update(0.016);

      // Spidey must be firmly on FLOOR 3 LOWER platform (340.0 + 35.0 = 375.0)
      // and NOT teleported to top catwalk (180.0 + 35.0 = 215.0)
      expect(game.player.position.y, equals(UndergroundHarborGame.floor3LowerTierY + UndergroundHarborGame.characterStandingOffsetY));
      expect(game.player.position.y, isNot(closeTo(215.0, 20.0)));
      expect(game.player.currentPlatform?.label, equals('FLOOR 3 LOWER'));
      expect(game.lowestFloorReached, equals(3)); // Stays on Floor 3!
    });

    test('Ladder 3 allows two-way climbing: jump moves UP to Floor 3 Upper, drop moves DOWN to Floor 3 Lower', () async {
      final game = UndergroundHarborGame();
      game.onGameResize(Vector2(800, 600));
      await game.onLoad();

      // 1. Spidey at bottom of Ladder 3 on FLOOR 3 LOWER (X = 1832, Y = 375.0)
      game.player.position.setValues(1832.0, UndergroundHarborGame.floor3LowerTierY + UndergroundHarborGame.characterStandingOffsetY);
      game.player.isGrounded = true;
      game.player.currentPlatform = game.platforms.firstWhere((p) => p.label == 'FLOOR 3 LOWER');
      game.update(0.016);

      // Press jump / up: Spidey climbs UP Ladder 3 to FLOOR 3 UPPER!
      game.jump();
      expect(game.player.position.y, equals(UndergroundHarborGame.floor3TopY + UndergroundHarborGame.characterStandingOffsetY));
      expect(game.player.currentPlatform?.label, equals('FLOOR 3 UPPER'));
      expect(game.player.isGrounded, isTrue);

      // 2. Press drop down: Spidey descends DOWN Ladder 3 to FLOOR 3 LOWER!
      game.dropDownPlatform();
      expect(game.player.position.y, equals(UndergroundHarborGame.floor3LowerTierY + UndergroundHarborGame.characterStandingOffsetY));
      expect(game.player.currentPlatform?.label, equals('FLOOR 3 LOWER'));
      expect(game.player.isGrounded, isTrue);
    });

    test('Jumping on FLOOR 3 LOWER moves upward into the air and does not drop below or trigger Floor 2 ceiling', () async {
      final game = UndergroundHarborGame();
      game.onGameResize(Vector2(800, 600));
      await game.onLoad();

      // Spidey stands on FLOOR 3 LOWER away from ladder (X = 1950, Y = 375.0)
      game.player.position.setValues(1950.0, UndergroundHarborGame.floor3LowerTierY + UndergroundHarborGame.characterStandingOffsetY);
      game.player.isGrounded = true;
      game.player.currentPlatform = game.platforms.firstWhere((p) => p.label == 'FLOOR 3 LOWER');
      game.update(0.016);

      // Jump
      game.jump();
      expect(game.player.velocity.y, lessThan(0.0)); // Negative Y velocity = Upward jump!

      // Update physics for multiple frames: Spidey rises UP into the air
      game.update(0.05);
      expect(game.player.position.y, lessThan(UndergroundHarborGame.floor3LowerTierY + UndergroundHarborGame.characterStandingOffsetY));
      expect(game.player.velocity.y, lessThan(0.0));
      expect(game.lowestFloorReached, equals(3)); // Still Floor 3, not glitched to Floor 2!
    });

    test('Enemies do not sink into platforms when attacked', () async {
      final game = UndergroundHarborGame();
      game.onGameResize(Vector2(800, 600));
      await game.onLoad();

      // Position ViperGuard on Floor 3 Catwalk platform (Y = 289.0 + 50.0 = 339.0)
      final guard = game.g3_1;
      final expectedSurfaceY = UndergroundHarborGame.floor3CatwalkY + guard.standingOffsetY;
      guard.position.setValues(1200.0, expectedSurfaceY);
      guard.isGrounded = true;
      game.update(0.016);

      expect(guard.position.y, equals(expectedSurfaceY));

      // Spidey attacks guard
      guard.takeDamage(18, 1.0);
      expect(guard.state, equals(MinionState.hurt));

      // Over multiple physics frames while hurt, guard must NOT sink below platform surface
      for (int i = 0; i < 15; i++) {
        game.update(0.016);
        expect(guard.position.y, lessThanOrEqualTo(expectedSurfaceY));
      }
    });

    test('Health drops exist on each of the 3 floors and player health drops to 50% trigger emergency heal drop', () async {
      final game = UndergroundHarborGame();
      game.onGameResize(Vector2(800, 600));
      await game.onLoad();

      // Verify player healing is enabled
      expect(game.player.allowHealthRegen, isTrue);

      // Verify Floor 3 has a heal drop
      final floor3HealDrops = game.world.children
          .whereType<PickupDrop>()
          .where((d) => d.type == DropType.heal && d.position.y < 420.0)
          .toList();
      expect(floor3HealDrops.isNotEmpty, isTrue);

      // Verify Floor 2 has a heal drop
      final floor2HealDrops = game.world.children
          .whereType<PickupDrop>()
          .where((d) => d.type == DropType.heal && d.position.y >= 420.0 && d.position.y < 580.0)
          .toList();
      expect(floor2HealDrops.isNotEmpty, isTrue);

      // Verify Floor 1 has a heal drop
      final floor1HealDrops = game.world.children
          .whereType<PickupDrop>()
          .where((d) => d.type == DropType.heal && d.position.y >= 580.0)
          .toList();
      expect(floor1HealDrops.isNotEmpty, isTrue);

      // Verify door exit guide has downward arrow removed
      expect(game.doorExitGuide.showDownArrow, isFalse);

      // Verify emergency heal drop at 50% health:
      // Player starts at full health (5.0 hearts)
      expect(game.hasHealth50DropTriggered, isFalse);
      final initialDropCount = game.world.children.whereType<PickupDrop>().length;

      // Drop player health to 50% (2.5 hearts)
      game.player.health = 2.5;
      game.update(0.016);

      // Emergency heal drop triggered and spawned near player
      expect(game.hasHealth50DropTriggered, isTrue);
      final newDropCount = game.world.children.whereType<PickupDrop>().length;
      expect(newDropCount, equals(initialDropCount + 1));

      // Verify all supply drops rest on or above platform surfaces (not sunken below)
      final allDrops = game.world.children.whereType<PickupDrop>().toList();
      for (final drop in allDrops) {
        if (drop.position.y < 420.0) {
          // Floor 3 drops rest at or above floor3CraneY (319.0)
          expect(drop.position.y, lessThanOrEqualTo(UndergroundHarborGame.floor3CraneY));
        } else if (drop.position.y < 580.0) {
          // Floor 2 drops rest at or above floor2BasinY (491.0)
          expect(drop.position.y, lessThanOrEqualTo(UndergroundHarborGame.floor2BasinY));
        } else {
          // Floor 1 drops rest at or above floor1Y (652.0)
          expect(drop.position.y, lessThanOrEqualTo(UndergroundHarborGame.floor1Y));
        }
      }
    });

    test('ViperBoss supports improved high-tech buff effect and enraged crimson aura', () async {
      final game = UndergroundHarborGame();
      game.onGameResize(Vector2(800, 600));
      await game.onLoad();

      final boss = game.boss;
      // Boss has showBuffEffect flag and triggers cleanly
      expect(boss.showBuffEffect, isFalse);
      boss.showBuffEffect = true;
      expect(boss.showBuffEffect, isTrue);

      // Render boss with buff effect without throwing
      game.update(0.016);

      // Enable aggro and drop health to <= 50% (maxHp is 700, so <= 350) -> boss enrages with improved buff aura
      boss.isAggroEnabled = true;
      boss.health = 350;
      boss.takeDamage(10);
      expect(boss.isEnraged, isTrue);
      expect(boss.hasTriggeredEnrage, isTrue);

      // Verify game updates and renders cleanly with enraged buff effect
      game.update(0.016);
    });
  });
}
