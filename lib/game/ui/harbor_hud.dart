import 'dart:async';
import 'package:flutter/material.dart';
import 'package:spideyhood/game/actors/enemies/viper_boss.dart';
import 'package:spideyhood/game/services/audio_manager.dart';
import 'package:spideyhood/game/story/harbor_game.dart';
import 'package:spideyhood/game/ui/game_touch_controls.dart';
import 'package:spideyhood/game/ui/mode_select_screen.dart';
import 'package:spideyhood/game/ui/pixel_widgets.dart';

/// Interactive HUD and controls overlay for Harbor Docks (Part 3).
class HarborHud extends StatefulWidget {
  final HarborGame game;

  const HarborHud({super.key, required this.game});

  @override
  State<HarborHud> createState() => _HarborHudState();
}

class _HarborHudState extends State<HarborHud> {
  Timer? _refreshTimer;
  bool _isMenuOpen = false;

  @override
  void initState() {
    super.initState();
    _refreshTimer = Timer.periodic(const Duration(milliseconds: 33), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final game = widget.game;
    final audio = AudioManager.instance;

    return SafeArea(
      child: Stack(
        children: [
          // Top Left: Title -> Mission -> Web Fluid Indicator
          Positioned(
            top: 12,
            left: 14,
            child: PixelContainer(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              backgroundColor: const Color(0xFF0F172A).withValues(alpha: 0.90),
              borderColor: const Color(0xFF38BDF8),
              borderWidth: 1.5,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  // 1. Title
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.directions_boat, color: Color(0xFF38BDF8), size: 12),
                      const SizedBox(width: 4),
                      Text(
                        game.isFinalBossShowdown
                            ? 'CHAPTER 5 • SURFACE SHOWDOWN'
                            : 'CHAPTER 3 • HARBOR DOCKS',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 9.0,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0.6,
                          fontFamily: 'monospace',
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 3),

                  // 2. Mission
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        game.defeatedEnemies >= game.totalEnemies
                            ? Icons.check_circle
                            : Icons.gps_fixed,
                        color: game.defeatedEnemies >= game.totalEnemies
                            ? const Color(0xFF22C55E)
                            : const Color(0xFF38BDF8),
                        size: 11,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        game.isFinalBossShowdown
                            ? 'MISSION: DEFEAT VIPER WARLORD'
                            : 'MISSION: SECURE HARBOR (${game.defeatedEnemies}/${game.totalEnemies})',
                        style: const TextStyle(
                          color: Color(0xFFE2E8F0),
                          fontSize: 8.0,
                          fontWeight: FontWeight.bold,
                          fontFamily: 'monospace',
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),

                  // 3. Web Fluid Indicator
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.blur_on, color: Color(0xFF38BDF8), size: 13),
                      const SizedBox(width: 4),
                      SizedBox(
                        width: 75,
                        height: 7,
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(2),
                          child: LinearProgressIndicator(
                            value: (game.player.webFluid / game.player.effectiveMaxWebFluid).clamp(0.0, 1.0),
                            backgroundColor: Colors.black54,
                            valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFF38BDF8)),
                          ),
                        ),
                      ),
                      const SizedBox(width: 5),
                      Text(
                        '${(game.player.webFluid * 10).toInt()}%',
                        style: const TextStyle(
                          color: Color(0xFF38BDF8),
                          fontSize: 8.5,
                          fontWeight: FontWeight.w900,
                          fontFamily: 'monospace',
                        ),
                      ),
                      if (game.player.shieldTimer > 0) ...[
                        const SizedBox(width: 5),
                        const Icon(Icons.shield, color: Color(0xFF00E5FF), size: 11),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ),

          // Mission / Cinematic Hint Banners
          if (game.isCameraIntroActive)
            Positioned(
              top: 14,
              left: 230,
              right: 170,
              child: Center(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: PixelContainer(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    backgroundColor: const Color(0xFF7F1D1D),
                    borderColor: const Color(0xFFEF4444),
                    borderWidth: 2.0,
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.warning_amber_rounded, color: Color(0xFFFACC15), size: 15),
                        SizedBox(width: 6),
                        Text(
                          'TARGET: VIPER WARLORD IN WAREHOUSE B7',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w900,
                            fontSize: 10.0,
                            fontFamily: 'monospace',
                            letterSpacing: 0.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            )
          else if (game.isBossExitCutsceneActive)
            Positioned(
              top: 14,
              left: 200,
              right: 200,
              child: Center(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: PixelContainer(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    backgroundColor: const Color(0xFF7F1D1D),
                    borderColor: const Color(0xFFEF4444),
                    borderWidth: 2.0,
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.directions_run, color: Color(0xFFFACC15), size: 15),
                        SizedBox(width: 6),
                        Text(
                          'WARLORD VIPER RETREATING INTO WAREHOUSE B7!',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w900,
                            fontSize: 10.0,
                            fontFamily: 'monospace',
                            letterSpacing: 0.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            )
          else if (game.isAwaitingSkillAfterStory2_1)
            Positioned(
              top: 70,
              left: 16,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: PixelContainer(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  backgroundColor: const Color(0xFF4C0519),
                  borderColor: const Color(0xFFF43F5E),
                  borderWidth: 1.5,
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.touch_app, color: Color(0xFFF43F5E), size: 14),
                      SizedBox(width: 6),
                      Text(
                        'GUIDE: USE SKILL (WEB SHOT) TO NEUTRALIZE DOCK SENTRY!',
                        style: TextStyle(
                          color: Color(0xFFFFE4E6),
                          fontWeight: FontWeight.w900,
                          fontSize: 9.0,
                          fontFamily: 'monospace',
                          letterSpacing: 0.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            )
          else if (game.isFinalBossShowdown)
            Positioned(
              top: 14,
              left: 0,
              right: 0,
              child: Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                  decoration: BoxDecoration(
                    color: const Color(0xFF0F172A).withValues(alpha: 0.90),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: const Color(0xFFEF4444), width: 1.5),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text(
                        'VIPER WARLORD • FINAL SHOWDOWN',
                        style: TextStyle(
                          color: Color(0xFFEF4444),
                          fontSize: 10,
                          fontWeight: FontWeight.w900,
                          fontFamily: 'monospace',
                          letterSpacing: 1.0,
                        ),
                      ),
                      const SizedBox(height: 4),
                      SizedBox(
                        width: 140,
                        height: 8,
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(2),
                          child: LinearProgressIndicator(
                            value: (game.boss.health / ViperBoss.maxHp).clamp(0.0, 1.0),
                            backgroundColor: Colors.black45,
                            valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFFEF4444)),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            )
          else if (!game.hasWebbedFirstEnemy)
            Positioned(
              top: 70,
              left: 16,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: PixelContainer(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  backgroundColor: const Color(0xFF0F172A),
                  borderColor: const Color(0xFF38BDF8),
                  borderWidth: 1.5,
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.radar, color: Color(0xFF38BDF8), size: 14),
                      SizedBox(width: 6),
                      Text(
                        'MISSION OBJECTIVE: WEB EITHER SENTRY TO INFILTRATE!',
                        style: TextStyle(
                          color: Color(0xFF38BDF8),
                          fontWeight: FontWeight.w900,
                          fontSize: 9.0,
                          fontFamily: 'monospace',
                          letterSpacing: 0.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            )
          else
            Positioned(
              top: 70,
              left: 16,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: PixelContainer(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  backgroundColor: game.defeatedEnemies >= game.totalEnemiesToDefeat
                      ? const Color(0xFF14532D)
                      : const Color(0xFF0F172A),
                  borderColor: game.defeatedEnemies >= game.totalEnemiesToDefeat
                      ? const Color(0xFF22C55E)
                      : const Color(0xFFF59E0B),
                  borderWidth: 1.5,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        game.defeatedEnemies >= game.totalEnemiesToDefeat
                            ? Icons.arrow_forward_rounded
                            : Icons.gps_fixed,
                        color: game.defeatedEnemies >= game.totalEnemiesToDefeat
                            ? const Color(0xFF22C55E)
                            : const Color(0xFFF59E0B),
                        size: 14,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        game.defeatedEnemies >= game.totalEnemiesToDefeat
                            ? 'ALL GUARDS DEFEATED! FOLLOW THE BOSS INTO WAREHOUSE B7 ▶'
                            : (game.hasSpawnedWave2
                                ? 'WAVE 2: REINFORCEMENTS! DEFEAT GUARDS (${game.defeatedEnemies}/${game.totalEnemiesToDefeat})'
                                : 'MISSION: DEFEAT GUARDS (${game.defeatedEnemies}/${game.totalEnemiesToDefeat}) & FOLLOW THE BOSS!'),
                        style: TextStyle(
                          color: game.defeatedEnemies >= game.totalEnemiesToDefeat
                              ? const Color(0xFF22C55E)
                              : (game.hasSpawnedWave2 ? const Color(0xFFF43F5E) : const Color(0xFFF59E0B)),
                          fontWeight: FontWeight.w900,
                          fontSize: 9.0,
                          fontFamily: 'monospace',
                          letterSpacing: 0.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

          // Top Right: Audio Toggle, Skip Intro, and Exit Button
          Positioned(
            top: 14,
            right: 16,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                InkWell(
                  onTap: () {
                    setState(() {
                      audio.toggleMute();
                    });
                  },
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: const Color(0xFF1E293B),
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: Colors.white, width: 2),
                      boxShadow: const [
                        BoxShadow(color: Colors.black, offset: Offset(2, 2)),
                      ],
                    ),
                    child: Icon(
                      audio.isMuted ? Icons.volume_off : Icons.volume_up,
                      color: audio.isMuted ? Colors.white54 : Colors.yellowAccent,
                      size: 16,
                    ),
                  ),
                ),
                if (game.isCameraIntroActive || game.isBossExitCutsceneActive) ...[
                  const SizedBox(width: 8),
                  InkWell(
                    onTap: () {
                      setState(() {
                        if (game.isCameraIntroActive) {
                          game.skipIntro();
                        } else if (game.isBossExitCutsceneActive) {
                          game.skipBossExitCutscene();
                        }
                      });
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: const Color(0xFF0284C7),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: Colors.white, width: 2),
                        boxShadow: const [
                          BoxShadow(color: Colors.black, offset: Offset(2, 2)),
                        ],
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.skip_next, color: Colors.white, size: 16),
                          SizedBox(width: 4),
                          Text(
                            'SKIP',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w900,
                              fontSize: 12,
                              letterSpacing: 1.0,
                              fontFamily: 'monospace',
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
                const SizedBox(width: 8),
                InkWell(
                  onTap: () {
                    setState(() {
                      game.player.isGodMode = !game.player.activeGodMode;
                    });
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                    decoration: BoxDecoration(
                      color: game.player.activeGodMode ? const Color(0xFFF59E0B) : const Color(0xFF1E293B),
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(
                        color: game.player.activeGodMode ? const Color(0xFFFDE047) : Colors.white70,
                        width: 2,
                      ),
                      boxShadow: const [
                        BoxShadow(color: Colors.black, offset: Offset(2, 2)),
                      ],
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.bolt,
                          color: game.player.activeGodMode ? Colors.black : const Color(0xFFFACC15),
                          size: 16,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          game.player.activeGodMode ? 'GOD: ON' : 'GOD: OFF',
                          style: TextStyle(
                            color: game.player.activeGodMode ? Colors.black : Colors.white,
                            fontWeight: FontWeight.w900,
                            fontSize: 11,
                            letterSpacing: 0.5,
                            fontFamily: 'monospace',
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                InkWell(
                  onTap: () {
                    setState(() {
                      _isMenuOpen = !_isMenuOpen;
                    });
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: const Color(0xFFD62828),
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: Colors.white, width: 2),
                      boxShadow: const [
                        BoxShadow(color: Colors.black, offset: Offset(2, 2)),
                      ],
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.arrow_back, color: Colors.white, size: 16),
                        SizedBox(width: 6),
                        Text(
                          'MENU',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w900,
                            fontSize: 12,
                            letterSpacing: 1.0,
                            fontFamily: 'monospace',
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Controls (Bottom Left: Horizontal Movement - LEFT & RIGHT black circles with white arrows)
          Positioned(
            bottom: 24,
            left: 20,
            child: GameMovementControls(
              onLeftDown: () => game.startMoveLeft(),
              onLeftUp: () => game.stopMove(),
              onRightDown: () => game.startMoveRight(),
              onRightUp: () => game.stopMove(),
            ),
          ),

          // Controls (Bottom Right: Diamond Layout - JUMP [▲], DROP [▼], Punch, Kick, Skill)
          Positioned(
            bottom: 16,
            right: 16,
            child: GameActionControls(
              onJump: () => game.jump(),
              onDown: () => game.dropDownPlatform(),
              onPunch: () => game.punch(),
              onKick: () => game.kick(),
              onSkill: () => game.useSkill(),
              skillCooldown: game.player.skill1Cooldown,
              webFluid: game.player.webFluid,
              isSkillAlert: game.isMovementLockedAwaitingSkill1,
            ),
          ),

          // Mission Pop-Up ("for a quick second") right after boss exits
          if (game.isMissionPopupActive)
            Positioned.fill(
              child: GestureDetector(
                onTap: () {
                  setState(() {
                    game.finishMissionPopup();
                  });
                },
                behavior: HitTestBehavior.opaque,
                child: Container(
                  color: Colors.black54,
                  child: Center(
                    child: TweenAnimationBuilder<double>(
                      tween: Tween<double>(begin: 0.85, end: 1.0),
                      duration: const Duration(milliseconds: 250),
                      curve: Curves.easeOutBack,
                      builder: (context, scale, child) {
                        return Transform.scale(
                          scale: scale,
                          child: child,
                        );
                      },
                      child: PixelContainer(
                        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                        backgroundColor: const Color(0xFF0F172A),
                        borderColor: const Color(0xFFF59E0B),
                        borderWidth: 3.0,
                        elevation: 6.0,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: const [
                                Icon(Icons.warning_amber_rounded, color: Color(0xFFF59E0B), size: 24),
                                SizedBox(width: 8),
                                Text(
                                  'MISSION OBJECTIVE',
                                  style: TextStyle(
                                    color: Color(0xFFF59E0B),
                                    fontSize: 16,
                                    fontWeight: FontWeight.w900,
                                    fontFamily: 'monospace',
                                    letterSpacing: 1.5,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Text(
                              game.isFinalBossShowdown
                                  ? 'DEFEAT VIPER WARLORD!\nEND THE THREAT ONCE AND FOR ALL!'
                                  : 'DEFEAT ALL REMAINING GUARDS\nAND FOLLOW THE BOSS!',
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                                fontFamily: 'monospace',
                                height: 1.4,
                                letterSpacing: 0.5,
                              ),
                            ),
                            const SizedBox(height: 12),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                              decoration: BoxDecoration(
                                color: const Color(0xFF7F1D1D),
                                borderRadius: BorderRadius.circular(3),
                                border: Border.all(color: const Color(0xFFEF4444)),
                              ),
                              child: const Text(
                                'ENEMIES INCOMING!',
                                style: TextStyle(
                                  color: Color(0xFFFCA5A5),
                                  fontSize: 10,
                                  fontWeight: FontWeight.w900,
                                  fontFamily: 'monospace',
                                  letterSpacing: 1.0,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),

          // Pause / Story Menu Overlay
          if (_isMenuOpen || game.player.health <= 0)
            Positioned.fill(
              child: Container(
                color: Colors.black87,
                child: Center(
                  child: PixelContainer(
                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
                    backgroundColor: const Color(0xFF0F172A),
                    borderColor: game.player.health <= 0 ? const Color(0xFFEF4444) : const Color(0xFF38BDF8),
                    borderWidth: 3,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          game.player.health <= 0 ? 'MISSION FAILED' : 'STORY PAUSED',
                          style: TextStyle(
                            color: game.player.health <= 0 ? const Color(0xFFEF4444) : const Color(0xFF38BDF8),
                            fontWeight: FontWeight.w900,
                            fontSize: 18,
                            letterSpacing: 2.0,
                            fontFamily: 'monospace',
                          ),
                        ),
                        const SizedBox(height: 16),
                        PixelButton(
                          text: 'RESTART MISSION ↺',
                          color: const Color(0xFF0284C7),
                          onPressed: () {
                            if (game.onRestartPart != null) {
                              game.onRestartPart!();
                            }
                          },
                        ),
                        const SizedBox(height: 10),
                        PixelButton(
                          text: 'RESTART STORY ↺',
                          color: const Color(0xFFEA580C),
                          onPressed: () {
                            if (game.onRestartStory != null) {
                              game.onRestartStory!();
                            }
                          },
                        ),
                        const SizedBox(height: 10),
                        if (game.player.health > 0) ...[
                          PixelButton(
                            text: 'RESUME GAME ▶',
                            color: const Color(0xFF16A34A),
                            onPressed: () {
                              setState(() {
                                _isMenuOpen = false;
                              });
                            },
                          ),
                          const SizedBox(height: 10),
                        ],
                        PixelButton(
                          text: game.player.activeGodMode
                              ? '⚡ GODMODE: ON (IMMORTAL)'
                              : '⚡ GODMODE: OFF',
                          color: game.player.activeGodMode
                              ? const Color(0xFFF59E0B)
                              : Colors.white24,
                          textColor: game.player.activeGodMode ? Colors.black : Colors.white70,
                          fontSize: 11,
                          onPressed: () {
                            setState(() {
                              game.player.isGodMode = !game.player.activeGodMode;
                            });
                          },
                        ),
                        const SizedBox(height: 10),
                        PixelButton(
                          text: 'MAIN MENU ❖',
                          color: const Color(0xFFD62828),
                          onPressed: () {
                            if (game.onExitToMenu != null) {
                              game.onExitToMenu!();
                            } else {
                              Navigator.of(context).pushReplacement(
                                MaterialPageRoute(builder: (_) => const ModeSelectScreen()),
                              );
                            }
                          },
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
