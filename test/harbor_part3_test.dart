import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spideyhood/game/actors/enemies/viper_guard.dart';
import 'package:spideyhood/game/actors/player/spidey.dart';
import 'package:spideyhood/game/services/story_progress_service.dart';
import 'package:spideyhood/game/story/harbor_background.dart';
import 'package:spideyhood/game/story/harbor_game.dart';
import 'package:spideyhood/game/story/spidey_speech_bubble.dart';
import 'package:spideyhood/game/ui/game_touch_controls.dart';
import 'package:spideyhood/game/ui/harbor_hud.dart';
import 'package:spideyhood/game/ui/harbor_loading_screen.dart';
import 'package:spideyhood/game/ui/story_intro_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Part 2 to Part 3 Transition & Harbor Mission Tests', () {
    test('StoryProgressService supports Chapter 3 Manhattan Harbor progression', () async {
      final story = StoryProgressService.instance;
      await story.completePart2();
      expect(story.currentPart, equals(3));
      expect(story.maxPartReached, greaterThanOrEqualTo(3));
      expect(story.currentPartTitle, equals('PART 3: MANHATTAN HARBOR'));
      expect(story.isPartUnlocked(3), isTrue);

      // Can switch between unlocked parts
      await story.setPart(2);
      expect(story.currentPart, equals(2));
      await story.setPart(3);
      expect(story.currentPart, equals(3));
    });

    testWidgets('StoryPart2Screen displays comic slides and completes to Chapter 3', (tester) async {
      final story = StoryProgressService.instance;
      await story.setPart(2);

      await tester.pumpWidget(
        const MaterialApp(
          home: StoryPart2Screen(),
        ),
      );
      await tester.pump();

      expect(find.textContaining('CHAPTER 2'), findsWidgets);
      expect(StoryPart2Screen.part2Images.length, equals(5));
      expect(StoryPart2Screen.part2Images[0], equals('assets/images/story/part_2/1.png'));
      expect(StoryPart2Screen.part2Images[1], equals('assets/images/story/part_2/2.png'));
      expect(StoryPart2Screen.part2Images[2], equals('assets/images/story/part_2/3.png'));
      expect(StoryPart2Screen.part2Images[3], equals('assets/images/story/part_2/4.png'));
      expect(StoryPart2Screen.part2Images[4], equals('assets/images/story/part_2/5.png'));

      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('HarborLoadingScreen renders Chapter 3 badge, title and progress', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: HarborLoadingScreen(),
        ),
      );
      await tester.pump();

      expect(find.text('STORY MODE • CHAPTER 3'), findsOneWidget);
      expect(find.textContaining('MANHATTAN HARBOR'), findsWidgets);

      await tester.pumpWidget(const SizedBox());
    });

    test('HarborGame loads lowered platforms, bigger hero, stationary minions, and camera intro', () async {
      final game = HarborGame();
      game.onGameResize(Vector2(800, 600));
      await game.onLoad();

      // Map dimensions (2172 x 724)
      expect(HarborGame.mapWidth, equals(2172.0));
      expect(HarborGame.mapHeight, equals(724.0));
      expect(HarborBackground.mapWidth, equals(2172.0));
      expect(HarborBackground.mapHeight, equals(724.0));

      // Spidey initial spawn at Green Arrow on dock (x = 62, y = 631 - moved down 31)
      expect(game.player, isNotNull);
      expect(game.player.position.x, equals(62.0));
      expect(game.player.position.y, equals(631.0));

      // Hero dimensions: scaled bigger to balanced proportions
      expect(game.player.size.x, equals(28.0));
      expect(game.player.size.y, equals(48.0));

      // Platforms matching dock and merged 2-layer container stacks
      expect(game.platforms.length, equals(9));
      // Ground dock platform (y = 580)
      expect(game.platforms[0].position.x, equals(0.0));
      expect(game.platforms[0].position.y, equals(580.0));
      expect(game.platforms[0].size.x, equals(2172.0));

      // Container 1 (surface y = 518)
      expect(game.platforms[1].position.x, equals(513.0));
      expect(game.platforms[1].position.y, equals(518.0));
      expect(game.platforms[1].size.x, equals(166.0));

      // Container 2 (surface y = 520)
      expect(game.platforms[2].position.x, equals(965.0));
      expect(game.platforms[2].position.y, equals(520.0));
      expect(game.platforms[2].size.x, equals(119.0));

      // Highest platform Layer 2 (surface y = 471) - merged into 390.0 width
      final highestPlatform = game.platforms.firstWhere((p) => p.position.y == 471.0);
      expect(highestPlatform.position.x, equals(1194.0));
      expect(highestPlatform.size.x, equals(390.0));

      // Hero and enemies are immediately visible on start (no off-screen camera wander)
      expect(game.isCameraIntroActive, isFalse);

      // All minions are frozen / stationary during intro
      final guards = game.world.children.whereType<ViperGuard>().toList();
      expect(guards.length, equals(7));
      for (final guard in guards) {
        expect(guard.isFrozen, isTrue);
      }
      expect(game.boss.isFrozen, isTrue);

      // Marksman on highest platform Layer 2 (x = 1315, y = 529 - moved down 7px lower to eliminate floating)
      expect(game.marksman.position.x, equals(1315.0));
      expect(game.marksman.position.y, equals(529.0));

      // Boss in Warehouse B7 on dock floor (x = 1911, y = 638 - moved down 7px lower to eliminate floating)
      expect(game.boss.position.x, equals(1911.0));
      expect(game.boss.position.y, equals(638.0));
    });

    test('Harbor player and enemies can pass through freely without wall blocking', () async {
      final game = HarborGame();
      game.onGameResize(Vector2(800, 600));
      await game.onLoad();

      expect(game.isCameraIntroActive, isFalse);

      // Player moves to trigger Story 2.1
      game.startMoveRight();
      expect(game.hasTriggeredStory2_1, isTrue);
      expect(game.isStory2_1Active, isTrue);

      // Complete Story 2.1: player movement is now limited and guide appears
      game.onStory2_1Complete();
      expect(game.isStory2_1Active, isFalse);
      expect(game.isAwaitingSkillAfterStory2_1, isTrue);
      expect(game.hasWebbedFirstEnemy, isFalse);

      // Guard 1 and Guard 2 are stationary sentries
      expect(game.firstGuard.isFrozen, isTrue);
      expect(game.secondGuard.isFrozen, isTrue);

      // Attempting to move forward while awaiting skill is blocked and clamped
      game.startMoveRight();
      expect(game.isRightPressed, isFalse);
      game.player.position.x = 200.0;
      game.update(0.1);
      expect(game.player.position.x, lessThanOrEqualTo(132.0));

      // Player uses skill to web the sentry -> does not trigger Story 2.2 until hitting enemy 1
      game.useSkill();
      expect(game.hasTriggeredStory2_2, isFalse);

      // Web shot strikes first guard -> triggers Story 2.2!
      game.firstGuard.hitByWeb(1.0);
      expect(game.hasTriggeredStory2_2, isTrue);
      expect(game.isStory2_2Active, isTrue);

      // Complete Story 2.2: Camera cutscene to boss walking out
      game.onStory2_2Complete();
      expect(game.isBossExitCutsceneActive, isTrue);
      expect(game.boss.isWalkingOut, isTrue);
      for (final m in game.warehouseMinions) {
        expect(m.isWalkingOut, isTrue);
      }
      // Harbor enemies remain frozen during boss exit cutscene
      expect(game.firstGuard.isFrozen, isTrue);

      // Finish boss exit cutscene -> Mission popup appears for a quick second
      game.skipBossExitCutscene();
      expect(game.isBossExitCutsceneActive, isFalse);
      expect(game.isMissionPopupActive, isTrue);
      expect(game.firstGuard.isFrozen, isTrue);

      // Finish mission popup -> Mission starts! Enemies unfreeze and player movement is unlocked
      game.finishMissionPopup();
      expect(game.isMissionPopupActive, isFalse);
      expect(game.hasWebbedFirstEnemy, isTrue);
      expect(game.isAwaitingSkillAfterStory2_1, isFalse);
      expect(game.firstGuard.isFrozen, isFalse);
      expect(game.secondGuard.isFrozen, isFalse);

      // Player can now run past 132 freely into the harbor
      game.player.position.x = 200.0;
      game.player.velocity.x = 200.0;
      game.update(0.1);
      expect(game.player.position.x, greaterThan(132.0));

      // Player and enemies can pass through containers without wall collision
      game.player.position = Vector2(513.0, 560.0); // Inside Container 1 (x: 513..679, y: 518..580)
      game.player.velocity = Vector2(200.0, 0.0);
      game.update(0.05);
      expect(game.player.position.x, greaterThan(513.0)); // Passes right through!
    });

    test('Camera pans towards boss during intro and skipIntro resumes normal tracking', () async {
      final game = HarborGame();
      game.onGameResize(Vector2(800, 600));
      await game.onLoad();

      game.isCameraIntroActive = true;
      expect(game.isCameraIntroActive, isTrue);

      // Advance intro halfway through pan to boss
      game.update(1.2);
      expect(game.camera.viewfinder.position.x, greaterThan(200.0));

      // Skip intro
      game.skipIntro();
      game.triggerStory2_1();
      game.onStory2_1Complete();
      expect(game.isCameraIntroActive, isFalse);
    });

    testWidgets('HarborHud renders HUD controls, skip button during intro, and perimeter lock banner', (tester) async {
      final game = HarborGame();
      game.onGameResize(Vector2(800, 600));
      await game.onLoad();
      game.isCameraIntroActive = true;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: HarborHud(game: game),
          ),
        ),
      );
      await tester.pump();

      expect(find.byType(GameMovementControls), findsOneWidget);
      expect(find.byType(GameActionControls), findsOneWidget);
      expect(find.byType(FrameActionButton), findsNWidgets(2)); // Punch & Kick
      expect(find.text('Skil'), findsOneWidget);
      expect(find.text('SWING'), findsNothing);
      expect(find.text('SKIP'), findsOneWidget);
      expect(find.textContaining('TARGET: VIPER WARLORD'), findsOneWidget);

      // Tap skip intro
      await tester.tap(find.text('SKIP'));
      await tester.pump();

      expect(find.textContaining('MISSION OBJECTIVE'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
    });

    test('Harbor mission completes when all initial and respawned Wave 2 enemies are defeated and Spidey follows boss into Warehouse B7', () async {
      final game = HarborGame();
      bool missionDone = false;
      game.onMissionComplete = () {
        missionDone = true;
      };
      game.onGameResize(Vector2(800, 600));
      await game.onLoad();
      game.skipIntro();
      game.triggerStory2_1();
      game.onStory2_1Complete();
      game.useSkill();
      game.firstGuard.hitByWeb(1.0);
      game.onStory2_2Complete();
      game.skipBossExitCutscene();
      game.finishMissionPopup();
      game.update(0.3); // Allow firstGuard hit cooldown to expire after Story 2.2 completes

      // Boss and 2 warehouse minions walked out, and boss cannot be damaged
      final initialBossHp = game.boss.health;
      game.boss.takeDamage(100, 1.0);
      expect(game.boss.health, equals(initialBossHp));

      // Defeat the 5 initial harbor guards
      for (final guard in game.harborGuards) {
        guard.takeDamage(200, 1.0);
      }
      expect(game.defeatedEnemies, equals(5));

      // Defeat initial marksman -> all 6 initial enemies dead -> triggers Wave 2 respawn!
      game.marksman.takeDamage(200);
      expect(game.defeatedEnemies, equals(6));
      expect(game.hasSpawnedWave2, isTrue);
      expect(game.wave2Gunners.length, equals(2));
      expect(game.wave2Guards.length, equals(3));

      // Defeat Wave 2: 2 with gun
      for (final gunner in game.wave2Gunners) {
        gunner.takeDamage(200);
      }
      expect(game.defeatedEnemies, equals(8));

      // Defeat Wave 2: 3 without gun
      for (final guard in game.wave2Guards) {
        guard.takeDamage(200, 1.0);
      }
      expect(game.defeatedEnemies, equals(11));

      // Player follows boss into Warehouse B7 (x >= 2040)
      game.player.position.x = 2050.0;
      game.update(0.1);

      await Future<void>.delayed(const Duration(milliseconds: 1300));
      expect(missionDone, isTrue);
    });

    test('Part 3 mechanics: 5 swings max before recharge, 5.0s/fluid regen, 1.8s Skill 1 cooldown, and 0.7s enemy web stun', () async {
      final game = HarborGame();
      game.onGameResize(Vector2(800, 600));
      await game.onLoad();
      game.player.isGodMode = false; // Test normal gameplay mechanics without godmode override

      // 1. Web Fluid: maximum 5 swings before recharge
      expect(game.player.effectiveMaxWebFluid, equals(5));
      expect(game.player.webFluid, equals(5.0));

      // Consume all 5 swings
      for (int i = 0; i < 5; i++) {
        expect(game.player.webFluid >= 1.0, isTrue);
        game.player.shootWeb(Vector2(300, 100));
        game.player.swingCooldown = 0.0; // reset cooldown for next test swing
      }
      expect(game.player.webFluid, lessThan(1.0));

      // Release web from 5th swing
      game.player.releaseWeb();
      expect(game.player.state, isNot(equals(SpideyState.swinging)));

      // 6th swing is blocked because out of fluid
      game.player.shootWeb(Vector2(300, 100));
      expect(game.player.state, isNot(equals(SpideyState.swinging)));

      // Recharge rate: 5.0s per fluid (1.0 / 5.0 fluid/sec)
      expect(game.player.effectiveWebFluidRegenRate, closeTo(1.0 / 5.0, 0.001));
      // After 5.0 seconds, exactly ~1.0 fluid is recharged
      game.player.update(5.0);
      expect(game.player.webFluid, greaterThanOrEqualTo(0.99));

      // 2. Skill 1: 1.8s cooldown and costs 1 web fluid
      expect(game.player.effectiveSkill1CooldownMax, equals(1.8));
      final fluidBeforeSkill = game.player.webFluid;
      game.player.useSkill1();
      expect(game.player.skill1Cooldown, closeTo(1.8, 0.01));
      expect(game.player.webFluid, closeTo(fluidBeforeSkill - 1.0, 0.05));

      // 3. Web hit immobilizes enemy for 0.7s
      final guard = game.firstGuard;
      guard.hitByWeb(1.0);
      // Enemy speed factor is 0.0 and unable to move
      guard.update(0.3);
      expect(guard.velocity.x, equals(0.0));
      expect(guard.state, isNot(equals(MinionState.running)));
      // Still immobilized at 0.5s
      guard.update(0.2);
      expect(guard.velocity.x, equals(0.0));
      // After 0.7s expires, web slow timer wears off
      guard.update(0.3);
    });

    test('Part 3 swing mechanics: instant swing on release, spam swings, long swing hold & reach, mouse click/tap anchor', () async {
      final game = HarborGame();
      game.onGameResize(Vector2(800, 600));
      await game.onLoad();
      game.skipIntro();
      game.triggerStory2_1();
      game.onStory2_1Complete();
      game.useSkill();
      game.firstGuard.hitByWeb(1.0);
      game.onStory2_2Complete();
      game.skipBossExitCutscene();
      game.finishMissionPopup();

      // 1. Long swing reach & unlimited swing hold duration
      expect(game.player.maxWebDistanceOverride, equals(850.0));
      expect(game.player.maxSwingDuration, isNull);
      expect(game.player.swingCooldownMax, equals(0.0));

      // 2. Click / Tap anchor targeting: wherever clicked is where the swing hold attaches
      final clickTarget = Vector2(400.0, 150.0);
      game.player.shootWeb(clickTarget);
      expect(game.player.state, equals(SpideyState.swinging));
      expect(game.player.webAnchor, equals(clickTarget));

      // Swing persists past 1.0 second without forced auto-release
      game.player.update(1.2);
      expect(game.player.state, equals(SpideyState.swinging));
      expect(game.player.webAnchor, equals(clickTarget));

      // 3. The moment released from swing, player can immediately swing another (zero cooldown)
      game.player.releaseWeb(withBoost: true);
      expect(game.player.state, isNot(equals(SpideyState.swinging)));
      expect(game.player.swingCooldown, equals(0.0));

      // Immediately shoot another web without delay
      final nextTarget = Vector2(550.0, 120.0);
      game.player.shootWeb(nextTarget);
      expect(game.player.state, equals(SpideyState.swinging));
      expect(game.player.webAnchor, equals(nextTarget));

      // 4. Spam swings: shooting web while already swinging releases old swing with boost and latches onto new anchor
      final spamTarget = Vector2(700.0, 100.0);
      game.player.shootWeb(spamTarget);
      expect(game.player.state, equals(SpideyState.swinging));
      expect(game.player.webAnchor, equals(spamTarget));
    });

    test('Pressing down button on dock ground does not drop player through floor or respawn', () async {
      final game = HarborGame();
      game.onGameResize(Vector2(800, 600));
      await game.onLoad();
      game.skipIntro();
      game.triggerStory2_1();
      game.onStory2_1Complete();
      game.useSkill();
      game.firstGuard.hitByWeb(1.0);
      game.onStory2_2Complete();
      game.skipBossExitCutscene();
      game.finishMissionPopup();

      // Spidey starts grounded on the dock at x = 62, y = 631
      expect(game.player.position.y, equals(631.0));
      expect(game.player.health, equals(5.0));

      // Player advances to x = 100 on the dock
      game.player.position.x = 100.0;
      game.player.position.y = 631.0;

      // Tap / trigger dropDownPlatform while on dock floor
      game.dropDownPlatform();
      game.update(0.1);
      game.update(0.3);
      game.update(0.5);

      // Player must stay grounded on dock floor at y = 631, NOT fall to water or respawn to x = 62
      expect(game.player.position.y, equals(631.0));
      expect(game.player.position.x, equals(100.0));
      expect(game.player.health, equals(5.0));
    });

    test('Pressing down on elevated container drops player to land safely on dock floor', () async {
      final game = HarborGame();
      game.onGameResize(Vector2(800, 600));
      await game.onLoad();
      game.skipIntro();
      game.triggerStory2_1();
      game.onStory2_1Complete();
      game.useSkill();
      game.firstGuard.hitByWeb(1.0);
      game.onStory2_2Complete();
      game.skipBossExitCutscene();
      game.finishMissionPopup();

      // Place Spidey on Container 1 at (600, 569)
      game.player.position = Vector2(600, 569);
      game.player.currentPlatform = game.platforms[1]; // Container 1 at y = 518
      game.player.isGrounded = true;

      // Drop down from container
      game.dropDownPlatform();
      expect(game.player.ignorePlatformLanding, isTrue);

      // Simulate physics falling downwards
      for (int i = 0; i < 20; i++) {
        game.update(0.025);
      }

      // Player lands firmly on the dock floor at y = 631 without water fall respawn
      expect(game.player.position.y, equals(631.0));
      expect(game.player.isGrounded, isTrue);
      expect(game.player.health, equals(5.0));
    });

    test('Post Part 2.2 camera pans to boss moving right and disappearing, pop-up appears, then enemies attack', () async {
      final game = HarborGame();
      game.onGameResize(Vector2(800, 600));
      await game.onLoad();
      game.skipIntro();
      game.triggerStory2_1();
      game.onStory2_1Complete();

      // Web the first guard by using skill and striking enemy 1
      game.useSkill();
      expect(game.hasTriggeredStory2_2, isFalse);
      game.firstGuard.hitByWeb(1.0);
      expect(game.hasTriggeredStory2_2, isTrue);

      // Part 2.2 completes
      game.onStory2_2Complete();

      // 1. Cutscene active: camera moves towards boss, boss & warehouse minions move right
      expect(game.isBossExitCutsceneActive, isTrue);
      expect(game.boss.isWalkingOut, isTrue);
      expect(game.firstGuard.isFrozen, isTrue);
      expect(game.secondGuard.isFrozen, isTrue);
      expect(game.harborGuards[2].isFrozen, isTrue);
      expect(game.marksman.isFrozen, isTrue);

      final initialBossX = game.boss.position.x;
      // Advance cutscene by 1.5 seconds (boss moving right)
      game.update(1.5);
      expect(game.boss.position.x, greaterThan(initialBossX));
      expect(game.camera.viewfinder.position.x, greaterThan(300.0)); // Camera panned towards boss area

      // Advance remaining cutscene time until boss disappears and cutscene concludes
      game.update(3.5);
      expect(game.isBossExitCutsceneActive, isFalse);

      // 2. Mission pop-up appears for a quick second
      expect(game.isMissionPopupActive, isTrue);
      // Enemies still do NOT attack while pop-up is active
      expect(game.firstGuard.isFrozen, isTrue);
      expect(game.marksman.isFrozen, isTrue);

      // Advance 1.0 second (pop-up still showing)
      game.update(1.0);
      expect(game.isMissionPopupActive, isTrue);

      // Advance past popup duration (2.0s total)
      game.update(1.1);
      expect(game.isMissionPopupActive, isFalse);

      // 3. Enemies now start attacking the player!
      expect(game.hasWebbedFirstEnemy, isTrue);
      expect(game.firstGuard.isFrozen, isFalse);
      expect(game.secondGuard.isFrozen, isFalse);
      expect(game.harborGuards[2].isFrozen, isFalse);
      expect(game.marksman.isFrozen, isFalse);
    });

    test('After Story 2.1 player movement is limited awaiting skill, guide appears, using skill triggers Story 2.2, then mission starts', () async {
      final game = HarborGame();
      game.onGameResize(Vector2(800, 600));
      await game.onLoad();
      game.skipIntro();

      // Trigger & finish Story 2.1
      game.triggerStory2_1();
      game.onStory2_1Complete();

      // Verify movement limit & guide condition is active right after Story 2.1
      expect(game.isAwaitingSkillAfterStory2_1, isTrue);
      expect(game.isMovementLockedAwaitingSkill1, isTrue);
      expect(game.hasUsedSkillToTriggerStory2_2, isFalse);

      // Attempting to move forward or jump while awaiting skill is blocked
      game.startMoveRight();
      expect(game.isRightPressed, isFalse);
      game.startMoveLeft();
      expect(game.isLeftPressed, isFalse);
      game.jump();
      expect(game.player.velocity.y, equals(0.0));

      // Spidey speech bubble guide component exists in world
      final bubbles = game.world.children.whereType<SpideySpeechBubble>();
      expect(bubbles, isNotEmpty);

      // Using Skill launches web shot; Story 2.2 triggers when projectile strikes enemy 1
      game.useSkill();
      expect(game.hasUsedSkillToTriggerStory2_2, isTrue);
      expect(game.hasTriggeredStory2_2, isFalse);

      // Web projectile strikes enemy 1
      game.firstGuard.hitByWeb(1.0);
      expect(game.hasTriggeredStory2_2, isTrue);
      expect(game.isStory2_2Active, isTrue);

      // Finish Story 2.2 dialogue
      game.onStory2_2Complete();
      expect(game.isBossExitCutsceneActive, isTrue);

      // Finish cutscene & popup
      game.skipBossExitCutscene();
      expect(game.isMissionPopupActive, isTrue);
      game.finishMissionPopup();

      // Mission officially starts: enemies unfreeze and Spidey can move freely
      expect(game.hasWebbedFirstEnemy, isTrue);
      expect(game.isAwaitingSkillAfterStory2_1, isFalse);
      expect(game.firstGuard.isFrozen, isFalse);
      expect(game.secondGuard.isFrozen, isFalse);

      // Spidey can now move freely
      game.startMoveRight();
      expect(game.isRightPressed, isTrue);
    });

    test('Part 3 initializes Spidey with 5 lives (hearts) and 0.5 damage per hit', () async {
      final game = HarborGame();
      game.onGameResize(Vector2(800, 600));
      await game.onLoad();

      expect(game.player.maxHearts, equals(5));
      expect(game.player.health, equals(5.0));
      expect(game.player.damagePerHitOverride, equals(0.5));

      // Taking a normal hit deals half a life (0.5 heart damage)
      game.player.takeDamage(10);
      expect(game.player.health, equals(4.5));

      // Wait for invulnerability frames to expire (0.8s)
      game.update(1.0);

      // Taking another hit deals another 0.5 heart damage
      game.player.takeDamage(20);
      expect(game.player.health, equals(4.0));
    });

    test('Restarting Part 3 with startAfterStory2_2 skips intro directly to post-Story-2.2 combat', () async {
      final game = HarborGame(startAfterStory2_2: true);
      game.onGameResize(Vector2(800, 600));
      await game.onLoad();

      // Intro, Story 2.1, Story 2.2, cutscenes, and popups should all be cleared
      expect(game.isCameraIntroActive, isFalse);
      expect(game.isStory2_1Active, isFalse);
      expect(game.isAwaitingSkillAfterStory2_1, isFalse);
      expect(game.hasWebbedFirstEnemy, isTrue);
      expect(game.hasTriggeredStory2_2, isTrue);
      expect(game.isStory2_2Active, isFalse);
      expect(game.isBossExitCutsceneActive, isFalse);
      expect(game.isMissionPopupActive, isFalse);

      // Spidey should be spawned at dock start position with 5 lives
      expect(game.player.position.x, equals(62.0));
      expect(game.player.position.y, equals(631.0));
      expect(game.player.health, equals(5.0));
      expect(game.player.maxHearts, equals(5));

      // Harbor guards should be unfrozen and active in combat
      expect(game.firstGuard.isFrozen, isFalse);
      expect(game.secondGuard.isFrozen, isFalse);

      // Player can move immediately
      game.startMoveRight();
      expect(game.isRightPressed, isTrue);
    });

    test('Godmode toggle protects Spidey from damage and keeps web fluid full', () async {
      final game = HarborGame();
      game.onGameResize(Vector2(800, 600));
      await game.onLoad();

      expect(game.player.isGodMode, isFalse);

      // Enable Godmode
      game.player.toggleGodMode();
      expect(game.player.isGodMode, isTrue);

      // Taking damage with godmode does not deduct health
      game.player.takeDamage(50);
      expect(game.player.health, equals(5.0));

      // Toggle Godmode off
      game.player.toggleGodMode();
      expect(game.player.isGodMode, isFalse);

      // Damage applies normally when Godmode is disabled
      game.player.takeDamage(10);
      expect(game.player.health, equals(4.5));
    });
  });
}
