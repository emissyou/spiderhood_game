import 'dart:async';
import 'package:flutter/material.dart';
import 'package:spideyhood/game/actors/player/spidey.dart';
import 'package:spideyhood/game/services/audio_manager.dart';
import 'package:spideyhood/game/story/moonlit_rooftop_game.dart';
import 'package:spideyhood/game/ui/game_touch_controls.dart';
import 'package:spideyhood/game/ui/pixel_widgets.dart';

/// Interactive HUD and controls overlay for Moonlit Rooftop Cityscape.
class MoonlitRooftopHud extends StatefulWidget {
  final MoonlitRooftopGame game;

  const MoonlitRooftopHud({super.key, required this.game});

  @override
  State<MoonlitRooftopHud> createState() => _MoonlitRooftopHudState();
}

class _MoonlitRooftopHudState extends State<MoonlitRooftopHud> {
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
                  const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.nightlight_round, color: Color(0xFF38BDF8), size: 12),
                      SizedBox(width: 4),
                      Text(
                        'CHAPTER 2 • MOONLIT ROOFTOP',
                        style: TextStyle(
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
                            : const Color(0xFFA855F7),
                        size: 11,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        'MISSION: DEFEAT ALL (${game.defeatedEnemies}/${game.totalEnemies})',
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
                            value: (game.player.webFluid / Spidey.maxWebFluid).clamp(0.0, 1.0),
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

          // Top Right: Audio Toggle & Exit Button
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

          // Controls (Bottom Left: Horizontal Movement - ONLY LEFT & RIGHT)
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
            ),
          ),

          // Story Menu & Game Over Dialog
          if (_isMenuOpen || game.player.health <= 0)
            Positioned.fill(
              child: Container(
                color: Colors.black87,
                child: Center(
                  child: SingleChildScrollView(
                    child: PixelContainer(
                      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
                      backgroundColor: const Color(0xFF0F172A),
                      borderColor: game.player.health <= 0
                          ? const Color(0xFFEF4444)
                          : const Color(0xFF38BDF8),
                      borderWidth: 2.5,
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 380),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              game.player.health <= 0 ? 'MISSION FAILED' : 'PAUSED',
                              style: TextStyle(
                                color: game.player.health <= 0
                                    ? const Color(0xFFEF4444)
                                    : Colors.white,
                                fontSize: 20,
                                fontWeight: FontWeight.w900,
                                fontFamily: 'monospace',
                                letterSpacing: 1.5,
                              ),
                            ),
                            const SizedBox(height: 6),
                            const Text(
                              'STORY MODE • PART 2: MOONLIT ROOFTOP',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: Color(0xFF94A3B8),
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                fontFamily: 'monospace',
                                letterSpacing: 0.8,
                              ),
                            ),
                            const SizedBox(height: 18),
                            if (game.player.health > 0) ...[
                              PixelButton(
                                text: 'RESUME MISSION ▶',
                                color: const Color(0xFF38BDF8),
                                textColor: Colors.black,
                                fontSize: 12,
                                onPressed: () {
                                  setState(() {
                                    _isMenuOpen = false;
                                  });
                                },
                              ),
                              const SizedBox(height: 10),
                            ],
                            PixelButton(
                              text: 'RESTART THIS PART ↺',
                              color: const Color(0xFFF59E0B),
                              textColor: Colors.black,
                              fontSize: 12,
                              onPressed: () {
                                game.onRestartPart?.call();
                              },
                            ),
                            const SizedBox(height: 10),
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
                              text: 'EXIT TO MAIN MENU ◀',
                              color: Colors.white24,
                              textColor: Colors.white,
                              fontSize: 11,
                              onPressed: () {
                                game.onExitToMenu?.call();
                              },
                            ),
                          ],
                        ),
                      ),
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
