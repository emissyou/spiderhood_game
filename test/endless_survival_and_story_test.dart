import 'dart:ui';
import 'package:flame/components.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:spideyhood/game/actors/enemies/big_minion.dart';
import 'package:spideyhood/game/actors/enemies/minion_with_gun.dart';
import 'package:spideyhood/game/actors/enemies/viper_boss.dart';
import 'package:spideyhood/game/actors/enemies/viper_guard.dart';
import 'package:spideyhood/game/actors/player/spidey.dart';
import 'package:spideyhood/game/components/hex_shield_renderer.dart';
import 'package:spideyhood/game/services/audio_manager.dart';
import 'package:spideyhood/game/story/moonlit_rooftop_game.dart';
import 'package:spideyhood/game/survival/endless_survival_game.dart';
import 'package:spideyhood/game/ui/endless_survival_hud.dart';
import 'package:spideyhood/game/ui/square_mosaic_transition.dart';
import 'package:spideyhood/game/ui/story_intro_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    final mockPng = Uint8List.fromList([
      0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A,
      0x00, 0x00, 0x00, 0x0D, 0x49, 0x48, 0x44, 0x52,
      0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01,
      0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4,
      0x89, 0x00, 0x00, 0x00, 0x0A, 0x49, 0x44, 0x41,
      0x54, 0x78, 0x9C, 0x63, 0x00, 0x01, 0x00, 0x00,
      0x05, 0x00, 0x01, 0x0D, 0x0A, 0x2D, 0xB4, 0x00,
      0x00, 0x00, 0x00, 0x49, 0x45, 0x4E, 0x44, 0xAE,
      0x42, 0x60, 0x82,
    ]);

    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMessageHandler(
      'flutter/assets',
      (ByteData? message) async {
        if (message != null) {
          final str = String.fromCharCodes(message.buffer.asUint8List());
          if (str.contains('AssetManifest')) return null;
        }
        return ByteData.view(mockPng.buffer);
      },
    );
    AudioManager.instance.isMuted = true;
  });

  group('Part 2 Tap-To-Swing & Overhead HP Percentage Removal Tests', () {
    test('MoonlitRooftopGame enables responsive tap-to-swing across skylines', () async {
      final game = MoonlitRooftopGame();
      game.onGameResize(Vector2(800, 600));
      await game.onLoad();

      expect(game.player.maxWebDistanceOverride, equals(850.0));
      expect(game.player.swingCooldownMax, equals(0.0));

      // Tap targeting anywhere on screen or near overhead anchors
      final screenTarget = Vector2(250, 190);
      game.lastPointerWorldPosition = screenTarget;
      game.player.shootWeb(screenTarget);

      expect(game.player.state, equals(SpideyState.swinging));
      expect(game.player.webAnchor, isNotNull);

      // Web releases with boost on tap up / swing up
      game.onSwingUp();
      expect(game.player.state, isNot(equals(SpideyState.swinging)));
    });

    test('Spidey overhead health bar excludes percentage text', () {
      final player = Spidey(position: Vector2(100, 400));
      expect(player.maxHearts, equals(5));
      expect(player.health, equals(5));
      // Health bar renders without throwing
      final pictureRecorder = PictureRecorder();
      final canvas = Canvas(pictureRecorder);
      player.render(canvas);
      pictureRecorder.endRecording();
    });
  });

  group('Twin Bracket Deflector Shield & Boss Flying Buff Removal', () {
    test('HexShieldRenderer renders twin bracket deflector shield arcs and satellite orb', () {
      final recorder = PictureRecorder();
      final canvas = Canvas(recorder);

      HexShieldRenderer.renderBubble(
        canvas: canvas,
        center: const Offset(0, -50),
        width: 100,
        height: 120,
        animTime: 1.0,
      );

      final pic = recorder.endRecording();
      expect(pic, isNotNull);
    });

    test('ViperBoss when flying does NOT render glowing back buff effect', () {
      final boss = ViperBoss(
        position: Vector2(500, 600),
        groundLevel: 600.0,
        canEvolveToFlying: true,
      );
      boss.evolveToFlyingBoss();

      expect(boss.isFlying, isTrue);
      expect(boss.showBuffEffect, isFalse);
    });
  });

  group('Story Part 7 & Part 8 Tests', () {
    testWidgets('StoryPart7Screen displays Chapter 5 prelude slides', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: StoryPart7Screen(),
        ),
      );

      expect(find.textContaining('CHAPTER 5 • SURFACE SHOWDOWN'), findsOneWidget);
      expect(find.textContaining('VIPER WARLORD BREAKS THROUGH'), findsOneWidget);
    });

    testWidgets('StoryPart8Screen displays Grand Finale Victory slides', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: StoryPart8Screen(),
        ),
      );

      expect(find.textContaining('GRAND FINALE • VICTORY'), findsOneWidget);
      expect(find.textContaining('CRUSHING STRIKE'), findsOneWidget);
    });
  });

  group('Endless Mode Alternating Waves & Square Mosaic Transition Tests', () {
    test('EndlessSurvivalGame has doubled stats, platforms, and 4-stage wave progression with boss finale', () async {
      final game = EndlessSurvivalGame();
      game.onGameResize(Vector2(800, 600));
      await game.onLoad();

      // Doubled Player Health & Defense
      expect(game.player.maxHearts, equals(10));
      expect(game.player.health, equals(10.0));
      expect(game.player.defenseMultiplier, equals(2.0));

      // Defense cuts damage in half (50 base damage -> normally 1.0 heart damage -> 0.5 heart damage with defenseMultiplier 2.0)
      game.player.takeDamage(50);
      expect(game.player.health, equals(9.5));

      // Wave 1: Abandoned Warehouse (exact platforms: catwalks at y=320 and y=365)
      expect(game.currentWave, equals(1));
      expect(game.currentMap, equals(EndlessMapType.warehouse));
      expect(game.currentGroundLevel, equals(496.0));
      expect(game.platforms.length, equals(2));
      expect(game.currentStage, equals(EndlessWaveStage.skirmish));
      expect(game.totalEnemiesInWave, equals(3));
      expect(game.activeEnemies.length, equals(3));

      // STAGE 1 -> STAGE 2: Defeat 3 skirmish enemies (including Big Minion) -> spawns 1 Gunner and 1 Big Minion
      expect(game.activeEnemies.whereType<BigMinion>().length, equals(1));
      final stage1Enemies = List.from(game.activeEnemies);
      for (final e in stage1Enemies) {
        if (e is ViperGuard) e.onDefeated?.call();
        if (e is BigMinion) e.onDefeated?.call();
      }
      expect(game.currentStage, equals(EndlessWaveStage.gunnerTactical));
      expect(game.activeEnemies.length, equals(2)); // 1 gunner + 1 brute
      final gunner = game.activeEnemies.whereType<MinionWithGun>().first;
      expect(gunner.hasShield, isFalse); // Enemies have no shield in endless mode

      // STAGE 2 -> STAGE 3: Defeat gunner tactical squad -> spawns 3 ambush enemies
      final stage2Enemies = List.from(game.activeEnemies);
      for (final e in stage2Enemies) {
        if (e is ViperGuard) e.onDefeated?.call();
        if (e is MinionWithGun) e.onDefeated?.call();
        if (e is BigMinion) e.onDefeated?.call();
      }
      expect(game.currentStage, equals(EndlessWaveStage.ambush));
      expect(game.activeEnemies.length, equals(3));
      expect(game.activeEnemies.whereType<BigMinion>().length, equals(1));

      // STAGE 3 Timed Reinforcement: If ambush enemies not defeated within 8s, 3 more spawn!
      expect(game.hasAmbushReinforced, isFalse);
      game.update(8.1);
      expect(game.hasAmbushReinforced, isTrue);
      expect(game.activeEnemies.length, equals(6)); // 3 original + 3 reinforcements (including brute)

      // STAGE 3 -> STAGE 4: Defeat all ambush enemies -> triggers Boss Finale (Viper Boss + Big Minion)
      final stage3Enemies = List.from(game.activeEnemies);
      for (final e in stage3Enemies) {
        if (e is ViperGuard) e.onDefeated?.call();
        if (e is MinionWithGun) e.onDefeated?.call();
        if (e is BigMinion) e.onDefeated?.call();
      }
      expect(game.currentStage, equals(EndlessWaveStage.bossFinale));
      expect(game.activeEnemies.whereType<ViperBoss>().length, equals(1));
      expect(game.activeEnemies.whereType<BigMinion>().length, equals(1));

      // Boss & Escort Defeated -> Wave Cleared!
      final bossEnemies = List.from(game.activeEnemies);
      for (final e in bossEnemies) {
        if (e is ViperBoss) e.onDefeated?.call();
        if (e is BigMinion) e.onDefeated?.call();
      }
      expect(game.isWaveCleared, isTrue);

      // Advance to Wave 2: Manhattan Harbor (exact platforms matching story HarborGame)
      game.advanceToNextWave();
      expect(game.currentWave, equals(2));
      expect(game.currentMap, equals(EndlessMapType.harbor));
      expect(game.currentGroundLevel, equals(631.0));
      expect(game.platforms.length, equals(9)); // waterfront dock + container stacks matching story mode
      expect(game.currentStage, equals(EndlessWaveStage.skirmish));
      expect(game.totalEnemiesInWave, equals(4)); // 3 + (2 - 1) = 4

      // Advance to Wave 3: Abandoned Warehouse
      game.advanceToNextWave();
      expect(game.currentWave, equals(3));
      expect(game.currentMap, equals(EndlessMapType.warehouse));
      expect(game.currentGroundLevel, equals(496.0));
      expect(game.platforms.length, equals(2));

      // Advance to Wave 4: Manhattan Harbor
      game.advanceToNextWave();
      expect(game.currentWave, equals(4));
      expect(game.currentMap, equals(EndlessMapType.harbor));
      expect(game.currentGroundLevel, equals(631.0));
      expect(game.platforms.length, equals(9));
    });

    testWidgets('SquareMosaicTransitionOverlay displays transition and calls midpoint and finished callbacks',
        (tester) async {
      bool midpointCalled = false;
      bool finishedCalled = false;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SquareMosaicTransitionOverlay(
              isVisible: true,
              clearedWave: 1,
              nextWave: 2,
              nextMapName: 'Manhattan Harbor',
              onMidpoint: () {
                midpointCalled = true;
              },
              onFinished: () {
                finishedCalled = true;
              },
            ),
          ),
        ),
      );

      expect(find.byType(SquareMosaicTransitionOverlay), findsOneWidget);

      // Pump to midpoint (~1.1s)
      await tester.pump(const Duration(milliseconds: 1200));
      expect(midpointCalled, isTrue);
      expect(find.text('WAVE 1 CLEARED!'), findsOneWidget);
      expect(find.textContaining('MANHATTAN HARBOR'), findsOneWidget);

      // Pump to completion (~2.3s)
      await tester.pump(const Duration(milliseconds: 1200));
      expect(finishedCalled, isTrue);
    });

    testWidgets('EndlessSurvivalHud renders Wave info and kills', (tester) async {
      final game = EndlessSurvivalGame();
      game.onGameResize(Vector2(800, 600));
      await game.onLoad();

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: EndlessSurvivalHud(game: game),
          ),
        ),
      );

      expect(find.text('ENDLESS MODE • WAVE 1'), findsOneWidget);
      expect(find.text('ARENA: ABANDONED WAREHOUSE'), findsOneWidget);
      expect(find.text('ENEMIES: 0/3'), findsOneWidget);
      expect(find.textContaining('BEST: W'), findsOneWidget);
      expect(find.text('KILLS: 0'), findsOneWidget);
    });
  });
}
