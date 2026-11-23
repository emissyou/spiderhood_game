import 'dart:async';
import 'package:flutter/material.dart';
import 'package:spideyhood/game/actors/player/spidey.dart';
import 'package:spideyhood/game/services/audio_manager.dart';
import 'package:spideyhood/game/story/moonlit_rooftop_game.dart';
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
          // Top Left: Map title, Health Hearts, Web Fluid
          Positioned(
            top: 14,
            left: 16,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                // Map Title Banner (Compact for Mobile)
                PixelContainer(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  backgroundColor: const Color(0xFF0F172A),
                  borderColor: const Color(0xFF38BDF8),
                  borderWidth: 1.5,
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.nightlight_round, color: Color(0xFF38BDF8), size: 12),
                      SizedBox(width: 5),
                      Text(
                        'MOONLIT ROOFTOP CITYSCAPE',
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
                ),
                const SizedBox(height: 4),

                // Mission Objective Banner: Defeat All Enemies (Smaller text for mobile)
                PixelContainer(
                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
                  backgroundColor: const Color(0xFF1E1B4B),
                  borderColor: game.defeatedEnemies >= game.totalEnemies
                      ? const Color(0xFF22C55E)
                      : const Color(0xFFA855F7),
                  borderWidth: 1.2,
                  child: Row(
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
                        'OBJECTIVE: DEFEAT ALL (${game.defeatedEnemies}/${game.totalEnemies})',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 8.5,
                          fontWeight: FontWeight.w900,
                          fontFamily: 'monospace',
                          letterSpacing: 0.4,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 4),

                // Health Percent Bar (100% System)
                _buildPlayerHealthPercent(game.player),
                const SizedBox(height: 4),

                // Web Fluid Gauge
                PixelContainer(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  backgroundColor: const Color(0xFF1E293B),
                  borderColor: const Color(0xFF64748B),
                  borderWidth: 1.5,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.blur_on, color: Color(0xFF38BDF8), size: 14),
                      const SizedBox(width: 4),
                      SizedBox(
                        width: 80,
                        height: 8,
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(2),
                          child: LinearProgressIndicator(
                            value: (game.player.webFluid / Spidey.maxWebFluid).clamp(0.0, 1.0),
                            backgroundColor: Colors.black45,
                            valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFF38BDF8)),
                          ),
                        ),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        '${game.player.webFluid.toInt()}',
                        style: const TextStyle(
                          color: Color(0xFF38BDF8),
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          fontFamily: 'monospace',
                        ),
                      ),
                    ],
                  ),
                ),
              ],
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
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _buildControlButton(
                  icon: Icons.arrow_back,
                  onDown: () => game.startMoveLeft(),
                  onUp: () => game.stopMove(),
                ),
                const SizedBox(width: 14),
                _buildControlButton(
                  icon: Icons.arrow_forward,
                  onDown: () => game.startMoveRight(),
                  onUp: () => game.stopMove(),
                ),
              ],
            ),
          ),

          // Controls (Bottom Right: Actions - DROP, JUMP, PUNCH, KICK, SKILL, SWING)
          Positioned(
            bottom: 24,
            right: 16,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _buildActionButton(
                  label: 'DROP',
                  subtitle: 'DOWN',
                  color: const Color(0xFF64748B),
                  onTap: () => game.dropDownPlatform(),
                ),
                const SizedBox(width: 8),
                _buildActionButton(
                  label: 'JUMP',
                  subtitle: 'AIR LEAP',
                  color: const Color(0xFF003049),
                  onTap: () => game.jump(),
                ),
                const SizedBox(width: 8),
                _buildActionButton(
                  label: 'PUNCH',
                  subtitle: '18 DMG',
                  color: const Color(0xFFD62828),
                  onTap: () => game.punch(),
                ),
                const SizedBox(width: 8),
                _buildActionButton(
                  label: 'KICK',
                  subtitle: '32 DMG',
                  color: const Color(0xFFF77F00),
                  onTap: () => game.kick(),
                ),
                const SizedBox(width: 8),
                _buildActionButton(
                  label: 'SKILL',
                  subtitle: game.player.skill1Cooldown > 0
                      ? '${game.player.skill1Cooldown.toStringAsFixed(1)}s'
                      : 'WEB SHOT',
                  color: game.player.skill1Cooldown > 0 ? const Color(0xFF4A148C) : const Color(0xFF7209B7),
                  onTap: game.player.skill1Cooldown > 0 ? null : () => game.useSkill(),
                ),
                const SizedBox(width: 8),
                _buildActionButton(
                  label: 'SWING',
                  subtitle: game.player.swingCooldown > 0
                      ? '${game.player.swingCooldown.toStringAsFixed(1)}s'
                      : '${game.player.webFluid.clamp(0, 10).toInt()}/10',
                  color: (game.player.webFluid < 1.0 || game.player.swingCooldown > 0)
                      ? const Color(0xFF374151)
                      : const Color(0xFF028090),
                  onTap: game.player.swingCooldown > 0 ? null : () => game.shootWebAhead(),
                ),
              ],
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

  Widget _buildPlayerHealthPercent(Spidey player) {
    final pct = (player.health / player.effectiveMaxHealth).clamp(0.0, 1.0);
    final percentInt = (pct * 100).round();
    final hpColor = pct > 0.5
        ? const Color(0xFF10B981)
        : (pct > 0.25 ? const Color(0xFFF59E0B) : const Color(0xFFEF4444));

    return PixelContainer(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      backgroundColor: const Color(0xFF0F172A),
      borderColor: hpColor.withValues(alpha: 0.7),
      borderWidth: 1.5,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.shield_outlined, color: hpColor, size: 14),
          const SizedBox(width: 4),
          Text(
            'HP',
            style: TextStyle(
              color: hpColor,
              fontSize: 10,
              fontWeight: FontWeight.w900,
              fontFamily: 'monospace',
            ),
          ),
          const SizedBox(width: 6),
          SizedBox(
            width: 58,
            height: 7,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(2),
              child: Stack(
                children: [
                  Container(color: Colors.white12),
                  FractionallySizedBox(
                    alignment: Alignment.centerLeft,
                    widthFactor: pct,
                    child: Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [hpColor.withValues(alpha: 0.8), hpColor],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 6),
          Text(
            '$percentInt%',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 10,
              fontWeight: FontWeight.w900,
              fontFamily: 'monospace',
            ),
          ),
          if (player.shieldTimer > 0) ...[
            const SizedBox(width: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
              decoration: BoxDecoration(
                color: const Color(0xFF00E5FF),
                borderRadius: BorderRadius.circular(2),
              ),
              child: const Text(
                'SHIELD',
                style: TextStyle(color: Colors.black, fontSize: 8, fontWeight: FontWeight.w900),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildControlButton({
    required IconData icon,
    required VoidCallback onDown,
    required VoidCallback onUp,
  }) {
    return GestureDetector(
      onTapDown: (_) => onDown(),
      onTapUp: (_) => onUp(),
      onTapCancel: () => onUp(),
      child: Container(
        width: 52,
        height: 52,
        decoration: BoxDecoration(
          color: const Color(0xFF0F172A).withValues(alpha: 0.88),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: const Color(0xFF38BDF8), width: 2),
          boxShadow: const [
            BoxShadow(color: Colors.black54, offset: Offset(2, 2)),
          ],
        ),
        child: Icon(icon, color: Colors.white, size: 28),
      ),
    );
  }

  Widget _buildActionButton({
    required String label,
    required String subtitle,
    required Color color,
    required VoidCallback? onTap,
  }) {
    final isEnabled = onTap != null;
    return GestureDetector(
      onTap: onTap,
      child: Opacity(
        opacity: isEnabled ? 1.0 : 0.55,
        child: Container(
          width: 62,
          height: 62,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: Colors.white, width: 2.5),
            boxShadow: const [
              BoxShadow(color: Colors.black, offset: Offset(3, 3)),
            ],
          ),
          child: Center(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    label,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w900,
                      fontSize: 10,
                      fontFamily: 'monospace',
                    ),
                  ),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 7.5,
                      fontFamily: 'monospace',
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
