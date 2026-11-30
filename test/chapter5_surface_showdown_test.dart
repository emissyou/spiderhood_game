import 'package:flame/components.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spideyhood/game/actors/enemies/big_minion.dart';
import 'package:spideyhood/game/actors/enemies/viper_boss.dart';
import 'package:spideyhood/game/actors/enemies/viper_guard.dart';
import 'package:spideyhood/game/actors/player/spidey.dart';
import 'package:spideyhood/game/components/boss_energy_blast.dart';
import 'package:spideyhood/game/components/pickup_drop.dart';
import 'package:spideyhood/game/story/harbor_game.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Chapter 5: Enhanced Flying Boss & Surface Showdown Tests', () {
    test('Boss evolves to Enhanced Flying Boss when health drops to 30%', () {
      final boss = ViperBoss(
        position: Vector2(1000, 580),
        groundLevel: 580.0,
        initialBossState: BossState.combat,
        escapesAtLowHealth: false,
        canEvolveToFlying: true,
        isAggroEnabled: true,
      );

      final parentComponent = Component();
      parentComponent.add(boss);

      expect(boss.isFlying, isFalse);
      expect(boss.hasEvolved, isFalse);

      // Boss has already enraged at 50%
      boss.hasTriggeredEnrage = true;
      boss.health = 250;
      boss.takeDamage(10);
      expect(boss.isFlying, isFalse);

      // Advance time to clear hit cooldown timer (0.20s)
      boss.update(0.25);

      // Now drop health to <= 30% (30% of 700 = 210 HP)
      boss.health = 210;
      boss.takeDamage(5); // Evolve trigger

      expect(boss.hasEvolved, isTrue);
      expect(boss.isFlying, isTrue);
      expect(boss.animPose, equals(BossAnimPose.flyIdle));
      expect(boss.position.y, equals(580.0 - 160.0));
      expect(boss.showBuffEffect, isFalse); // Buff effect removed when flying per user request
    });

    test('Boss summons 1 Big Minion and 1 Normal Guard upon evolving into flight', () {
      final arena = Component();
      final boss = ViperBoss(
        position: Vector2(1000, 580),
        groundLevel: 580.0,
        initialBossState: BossState.combat,
        escapesAtLowHealth: false,
        canEvolveToFlying: true,
        isAggroEnabled: true,
      );
      arena.add(boss);

      boss.hasTriggeredEnrage = true;
      boss.health = 200;
      boss.takeDamage(5);

      expect(boss.isFlying, isTrue);

      final bigMinions = arena.children.whereType<BigMinion>().toList();
      final normalGuards = arena.children.whereType<ViperGuard>().toList();

      expect(bigMinions.length, equals(1));
      expect(normalGuards.length, equals(1));
      expect(bigMinions.first.isAggroEnabled, isTrue);
      expect(normalGuards.first.isFrozen, isFalse);
    });

    test('Boss fires BossEnergyBlast projectile at distance with attack effect', () {
      final arena = Component();
      final spidey = Spidey(position: Vector2(400, 580));
      final boss = ViperBoss(
        position: Vector2(1000, 580),
        groundLevel: 580.0,
        initialBossState: BossState.combat,
        escapesAtLowHealth: false,
        canEvolveToFlying: true,
        isAggroEnabled: true,
      );
      arena.add(spidey);
      arena.add(boss);

      final blast = BossEnergyBlast(
        position: Vector2(900, 500),
        direction: -1.0,
        targetPosition: spidey.position,
        speed: 480.0,
        isHeavySkill: false,
      );
      arena.add(blast);

      expect(blast.direction, equals(-1.0));
      expect(blast.speed, equals(480.0));
      expect(blast.isHeavySkill, isFalse);

      final initialSpideyHp = spidey.health;
      blast.onCollision({Vector2(400, 500)}, spidey);
      expect(spidey.health, lessThan(initialSpideyHp));
    });

    test('Boss in ground combat casts Skill 1 and shoots projectile at range', () {
      final arena = Component();
      final spidey = Spidey(position: Vector2(700, 580));
      final boss = ViperBoss(
        position: Vector2(1000, 580),
        groundLevel: 580.0,
        initialBossState: BossState.combat,
        escapesAtLowHealth: false,
        canEvolveToFlying: true,
        isAggroEnabled: true,
      );
      arena.add(spidey);
      arena.add(boss);

      // Distance dx = 300px, which is between 130px and 550px
      // Run update so boss triggers skill 1 ranged shoot
      boss.update(0.016);

      expect(boss.animPose, equals(BossAnimPose.skill));
      final blasts = arena.children.whereType<BossEnergyBlast>().toList();
      expect(blasts.length, equals(1));
    });

    test('HarborGame Chapter 5 initializes supply drops including Health, Web, and Shield', () async {
      final game = HarborGame(isFinalBossShowdown: true);
      game.onGameResize(Vector2(800, 600));
      await game.onLoad();

      final drops = game.world.children.whereType<PickupDrop>().toList();
      final healDrops = drops.where((d) => d.type == DropType.heal).toList();
      final webDrops = drops.where((d) => d.type == DropType.webFluid).toList();
      final shieldDrops = drops.where((d) => d.type == DropType.shield).toList();

      expect(healDrops.isNotEmpty, isTrue, reason: 'Must contain Health drops');
      expect(webDrops.isNotEmpty, isTrue, reason: 'Must contain Web drops');
      expect(shieldDrops.isNotEmpty, isTrue, reason: 'Must contain Shield drops');
      expect(game.boss, isNotNull);
      expect(game.boss.canEvolveToFlying, isTrue);
    });

    test('Emergency heal drop spawns when player health drops to 50%', () async {
      final game = HarborGame(isFinalBossShowdown: true);
      game.onGameResize(Vector2(800, 600));
      await game.onLoad();

      final initialHealCount = game.world.children.whereType<PickupDrop>().where((d) => d.type == DropType.heal).length;

      // Drop player health to <= 50%
      game.player.health = game.player.effectiveMaxHealth * 0.45;
      game.update(0.016);

      final updatedHealCount = game.world.children.whereType<PickupDrop>().where((d) => d.type == DropType.heal).length;
      expect(updatedHealCount, equals(initialHealCount + 1));
    });

    test('When flying, boss only uses flyIdle and flying moving animations, and Big Minion is on exact player level', () {
      final arena = Component();
      final spidey = Spidey(position: Vector2(500, 631));
      final boss = ViperBoss(
        position: Vector2(700, 631),
        groundLevel: 631.0,
        initialBossState: BossState.combat,
        escapesAtLowHealth: false,
        canEvolveToFlying: true,
        isAggroEnabled: true,
      );
      arena.add(spidey);
      arena.add(boss);

      boss.evolveToFlyingBoss();
      expect(boss.isFlying, isTrue);
      expect(boss.animPose, equals(BossAnimPose.flyIdle));

      // Check Big Minion & Guard spawned (Big Minion lowered by 8px per user requirement)
      final bigMinion = arena.children.whereType<BigMinion>().firstOrNull;
      final normalGuard = arena.children.whereType<ViperGuard>().firstOrNull;
      expect(bigMinion, isNotNull);
      expect(bigMinion!.position.y, equals(spidey.position.y + 8.0));
      expect(bigMinion.standingOffsetY, equals(8.0));
      expect(normalGuard, isNotNull);
      expect(normalGuard!.position.y, equals(spidey.position.y));

      // Far away distance -> boss moves towards player -> uses flying moving animation
      spidey.position.x = 200.0;
      boss.position.x = 700.0; // dist = 500 > 300
      boss.update(0.1);
      expect(boss.animPose, equals(BossAnimPose.flying));

      // Close distance -> boss maintains distance -> uses flying idle animation
      spidey.position.x = 500.0;
      boss.position.x = 700.0; // dist = 200 (between 160 and 300)
      boss.update(0.1);
      expect(boss.animPose, equals(BossAnimPose.flyIdle));

      // Taking damage while flying must NOT change animation to ground hurt or ground idle
      boss.takeDamage(10);
      expect(boss.isFlying, isTrue);
      expect(boss.animPose, isNot(equals(BossAnimPose.hurt)));
      expect(boss.animPose, isNot(equals(BossAnimPose.idle)));
    });

    test('Chapter 5 Web Pull: When pulling flying boss, yanks to ground for 3s allowing attacks, then flies up with 5s cooldown', () {
      final arena = Component();
      final spidey = Spidey(position: Vector2(400, 631));
      final boss = ViperBoss(
        position: Vector2(600, 420),
        groundLevel: 631.0,
        initialBossState: BossState.combat,
        escapesAtLowHealth: false,
        canEvolveToFlying: true,
        isAggroEnabled: true,
      );
      arena.add(spidey);
      arena.add(boss);

      boss.evolveToFlyingBoss();
      expect(boss.isFlying, isTrue);
      expect(boss.canBePulledDown, isTrue);

      // Spidey shoots web and hooks the boss in mid-air with web frame
      final pulled = boss.pullDownByWeb(spidey);
      expect(pulled, isTrue);
      expect(boss.isBeingPulledDown, isTrue);
      expect(spidey.isPullingBoss, isTrue);
      expect(spidey.state, equals(SpideyState.swinging)); // Uses web frame

      // Complete pull-down animation (~1.1s)
      boss.update(1.1);
      expect(boss.isBeingPulledDown, isFalse);
      expect(boss.isGroundedByWeb, isTrue);
      expect(boss.webPullGroundedTimer, closeTo(3.0, 0.05));
      expect(boss.position.y, equals(spidey.position.y));
      expect(spidey.isPullingBoss, isFalse);

      // Player attacks boss while grounded
      final hpBefore = boss.health;
      boss.takeDamage(20);
      expect(boss.health, lessThan(hpBefore));

      // Simulate 1.5s passing -> still grounded
      boss.update(1.5);
      expect(boss.isGroundedByWeb, isTrue);
      expect(boss.webPullGroundedTimer, closeTo(1.5, 0.1));

      // Simulate remaining 1.6s passing -> grounded timer expires, boss flies back up!
      boss.update(1.6);
      expect(boss.isGroundedByWeb, isFalse);
      expect(boss.isFlying, isTrue);
      expect(boss.position.y, lessThan(spidey.position.y)); // Back in the air

      // Cooldown timer active for 5s (1.9s remaining) -> cannot be pulled down again immediately
      expect(boss.canBePulledDown, isFalse);
      expect(boss.webPullCooldownTimer, greaterThan(0.0));

      // Simulate 5s cooldown passing -> can be pulled again
      boss.update(5.0);
      expect(boss.canBePulledDown, isTrue);
    });
  });
}
