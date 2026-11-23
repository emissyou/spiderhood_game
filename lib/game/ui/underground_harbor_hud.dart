import 'dart:async';
import 'package:flutter/material.dart';

import 'package:spideyhood/game/actors/player/spidey.dart';
import 'package:spideyhood/game/components/missile_weapon.dart';
import 'package:spideyhood/game/story/underground_harbor_game.dart';
import 'package:spideyhood/game/ui/pixel_widgets.dart';

/// HUD for Chapter 4 Underground Harbor Facility.
/// Displays 5 Hearts, Web Fluid bar, Godmode toggle, Floor Level Tracker,
/// Viper Warlord Boss health bar, and on-screen controls (Left, Right, Drop, Jump, Punch, Kick, Skill).
class UndergroundHarborHud extends StatefulWidget {
  final UndergroundHarborGame game;

  const UndergroundHarborHud({super.key, required this.game});

  @override
  State<UndergroundHarborHud> createState() => _UndergroundHarborHudState();
}

class _UndergroundHarborHudState extends State<UndergroundHarborHud> {
  Timer? _refreshTimer;
  bool _isPaused = false;

  UndergroundHarborGame get game => widget.game;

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

  String _getCurrentFloorName() {
    final y = game.player.position.y;
    if (y > 540.0) {
      return 'FLOOR 1: INNER VAULT';
    } else if (y > 350.0) {
      return 'FLOOR 2: CATWALK BASIN';
    } else {
      return 'FLOOR 3: VENTILATION CRANE';
    }
  }

  Color _getCurrentFloorColor() {
    final y = game.player.position.y;
    if (y > 540.0) {
      return const Color(0xFFEF4444); // Red warning for Boss Floor
    } else if (y > 350.0) {
      return const Color(0xFFF59E0B); // Amber
    } else {
      return const Color(0xFF38BDF8); // Cyan
    }
  }

  Widget _buildPlayerHealthPercent(Spidey player) {
    final pct = (player.health / player.effectiveMaxHealth).clamp(0.0, 1.0);
    final percentInt = (pct * 100).round();
    final hpColor = pct > 0.5
        ? const Color(0xFF10B981)
        : (pct > 0.25 ? const Color(0xFFF59E0B) : const Color(0xFFEF4444));

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: hpColor.withValues(alpha: 0.7), width: 1.2),
      ),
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
                style: TextStyle(
                  color: Colors.black,
                  fontSize: 8,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
          ],
          if (player.activeGodMode) ...[
            const SizedBox(width: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
              decoration: BoxDecoration(
                color: const Color(0xFFF59E0B),
                borderRadius: BorderRadius.circular(2),
              ),
              child: const Text(
                'GODMODE',
                style: TextStyle(
                  color: Colors.black,
                  fontSize: 8,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final player = game.player;
    final boss = game.boss;
    final weapon = game.missileWeapon;
    final isNearBoss = player.position.y > 540.0 && player.position.x > 1400.0;
    final isWeaponVisible = !weapon.isDestroyed && (game.isWeaponDefensePhase || (player.position.y > 540.0 && player.position.x < 1100.0));

    return Stack(
      children: [
            // Top Left: Chapter Badge, Spidey Health & Web Fluid
            Positioned(
              top: 14,
              left: 14,
              child: SafeArea(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Chapter Title Badge
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: const Color(0xFF0F172A).withValues(alpha: 0.90),
                        borderRadius: BorderRadius.circular(4),
                        border: Border.all(color: const Color(0xFF38BDF8), width: 1.2),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.flash_on, color: Color(0xFF38BDF8), size: 12),
                          const SizedBox(width: 4),
                          const Text(
                            'CHAPTER 4 • UNDERGROUND FACILITY',
                            style: TextStyle(
                              color: Color(0xFF38BDF8),
                              fontSize: 8.5,
                              fontWeight: FontWeight.w900,
                              fontFamily: 'monospace',
                              letterSpacing: 0.8,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 5),

                    // Health Percent Bar (100% System)
                    _buildPlayerHealthPercent(player),
                    const SizedBox(height: 5),

                    // Web Fluid Bar
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.80),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: const Color(0xFF38BDF8).withValues(alpha: 0.4), width: 1),
                      ),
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
                                value: (player.webFluid / player.effectiveMaxWebFluid).clamp(0.0, 1.0),
                                backgroundColor: Colors.black45,
                                valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFF38BDF8)),
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            '${player.webFluid.toInt()}/${player.effectiveMaxWebFluid}',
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
            ),

            // Top Center: Current Floor Indicator & Live Spidey Coordinates
            Positioned(
              top: 14,
              left: 0,
              right: 0,
              child: SafeArea(
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
                        decoration: BoxDecoration(
                          color: const Color(0xFF0F172A).withValues(alpha: 0.90),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: _getCurrentFloorColor(), width: 1.2),
                        ),
                        child: Text(
                          _getCurrentFloorName(),
                          style: TextStyle(
                            color: _getCurrentFloorColor(),
                            fontSize: 9.0,
                            fontWeight: FontWeight.bold,
                            fontFamily: 'monospace',
                            letterSpacing: 0.8,
                          ),
                        ),
                      ),
                      const SizedBox(height: 2),
                      // Live Coordinates Pill: X and Y
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.85),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: const Color(0xFF00E5FF), width: 0.9),
                        ),
                        child: Text(
                          'SPIDEY: X=${player.position.x.toStringAsFixed(1)} | Y=${player.position.y.toStringAsFixed(1)}',
                          style: const TextStyle(
                            color: Color(0xFF00E5FF),
                            fontSize: 8.0,
                            fontWeight: FontWeight.w900,
                            fontFamily: 'monospace',
                            letterSpacing: 0.5,
                          ),
                        ),
                      ),
                      if (game.missionNotice != null) ...[
                        const SizedBox(height: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                          decoration: BoxDecoration(
                            color: const Color(0xFF0F172A).withValues(alpha: 0.95),
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(color: const Color(0xFFFDE047), width: 1.5),
                            boxShadow: [
                              BoxShadow(
                                color: const Color(0xFFFDE047).withValues(alpha: 0.35),
                                blurRadius: 10,
                              ),
                            ],
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.info_outline, color: Color(0xFFFDE047), size: 14),
                              const SizedBox(width: 6),
                              Text(
                                game.missionNotice!,
                                style: const TextStyle(
                                  color: Color(0xFFFDE047),
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w900,
                                  fontFamily: 'monospace',
                                  letterSpacing: 0.6,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                      // Fixed on-screen objective guide: FOLLOW THE BOSS ➡ (Image 2 without downward arrow)
                      if (game.doorExitGuide.isGuideActive) ...[
                        const SizedBox(height: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                          decoration: BoxDecoration(
                            color: const Color(0xFF0F172A).withValues(alpha: 0.95),
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(color: const Color(0xFFFACC15), width: 1.8),
                            boxShadow: [
                              BoxShadow(
                                color: const Color(0xFFFACC15).withValues(alpha: 0.45),
                                blurRadius: 10,
                                spreadRadius: 1,
                              ),
                            ],
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                'FOLLOW THE BOSS ➡',
                                style: TextStyle(
                                  color: Color(0xFFFACC15),
                                  fontSize: 11,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 0.8,
                                  fontFamily: 'monospace',
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),

            // Top Right: Debug & Testing Toolbar (GRID, PLATS, VIEW, GOD, MENU)
            Positioned(
              top: 14,
              right: 14,
              child: SafeArea(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Grid Toggle
                    GestureDetector(
                      onTap: () {
                        setState(() {
                          game.toggleGrid();
                        });
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 5),
                        decoration: BoxDecoration(
                          color: game.coordinateGrid.isVisible ? const Color(0xFF0891B2) : const Color(0xFF1E293B),
                          borderRadius: BorderRadius.circular(5),
                          border: Border.all(
                            color: game.coordinateGrid.isVisible ? const Color(0xFF00E5FF) : Colors.white24,
                            width: 1.0,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.grid_on,
                              size: 13,
                              color: game.coordinateGrid.isVisible ? Colors.white : Colors.white60,
                            ),
                            const SizedBox(width: 3),
                            Text(
                              game.coordinateGrid.isVisible ? 'GRID: ON' : 'GRID: OFF',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 9,
                                fontWeight: FontWeight.bold,
                                fontFamily: 'monospace',
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),

                    // Platforms Overlay Toggle
                    GestureDetector(
                      onTap: () {
                        setState(() {
                          game.togglePlatforms();
                        });
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 5),
                        decoration: BoxDecoration(
                          color: game.arePlatformsVisible ? const Color(0xFFCA8A04) : const Color(0xFF1E293B),
                          borderRadius: BorderRadius.circular(5),
                          border: Border.all(
                            color: game.arePlatformsVisible ? const Color(0xFFFFEA00) : Colors.white24,
                            width: 1.0,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.layers,
                              size: 13,
                              color: game.arePlatformsVisible ? Colors.black : Colors.white60,
                            ),
                            const SizedBox(width: 3),
                            Text(
                              game.arePlatformsVisible ? 'PLATS: ON' : 'PLATS: OFF',
                              style: TextStyle(
                                color: game.arePlatformsVisible ? Colors.black : Colors.white70,
                                fontSize: 9,
                                fontWeight: FontWeight.bold,
                                fontFamily: 'monospace',
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),

                    // View Mode Toggle (FIT 3-FLOORS vs CLOSE VIEW)
                    GestureDetector(
                      onTap: () {
                        setState(() {
                          game.toggleViewMode();
                        });
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 5),
                        decoration: BoxDecoration(
                          color: game.isFullFacilityView ? const Color(0xFF8B5CF6) : const Color(0xFF1E293B),
                          borderRadius: BorderRadius.circular(5),
                          border: Border.all(
                            color: game.isFullFacilityView ? const Color(0xFFA78BFA) : Colors.white24,
                            width: 1.0,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              game.isFullFacilityView ? Icons.zoom_out_map : Icons.zoom_in,
                              size: 13,
                              color: Colors.white,
                            ),
                            const SizedBox(width: 3),
                            Text(
                              game.isFullFacilityView ? 'VIEW: 3-FLOORS' : 'VIEW: CLOSE',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 9,
                                fontWeight: FontWeight.bold,
                                fontFamily: 'monospace',
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),

                    // Godmode Toggle
                    GestureDetector(
                      onTap: () {
                        setState(() {
                          game.player.toggleGodMode();
                        });
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 5),
                        decoration: BoxDecoration(
                          color: player.activeGodMode ? const Color(0xFFF59E0B) : const Color(0xFF1E293B),
                          borderRadius: BorderRadius.circular(5),
                          border: Border.all(
                            color: player.activeGodMode ? const Color(0xFFFDE047) : Colors.white24,
                            width: 1.0,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.bolt,
                              size: 13,
                              color: player.activeGodMode ? Colors.black : const Color(0xFFFACC15),
                            ),
                            const SizedBox(width: 3),
                            Text(
                              player.activeGodMode ? 'GOD: ON' : 'GOD: OFF',
                              style: TextStyle(
                                color: player.activeGodMode ? Colors.black : Colors.white70,
                                fontSize: 9,
                                fontWeight: FontWeight.w900,
                                fontFamily: 'monospace',
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),

                    // Menu / Pause
                    GestureDetector(
                      onTap: () {
                        setState(() {
                          _isPaused = true;
                          game.paused = true;
                        });
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                        decoration: BoxDecoration(
                          color: const Color(0xFF0F172A).withValues(alpha: 0.90),
                          borderRadius: BorderRadius.circular(5),
                          border: Border.all(color: Colors.white30, width: 1.0),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.pause, color: Colors.white, size: 13),
                            SizedBox(width: 3),
                            Text(
                              'MENU',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 9,
                                fontWeight: FontWeight.w900,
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
            ),

            // Top Center: Syndicate Missile Weapon Health Bar
            if (isWeaponVisible && !isNearBoss)
              Positioned(
                top: 48,
                left: 0,
                right: 0,
                child: SafeArea(
                  child: Center(
                    child: Container(
                      width: 290,
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: const Color(0xFF0F172A).withValues(alpha: 0.95),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(
                          color: weapon.isImmune ? const Color(0xFF00E5FF) : const Color(0xFFEF4444),
                          width: 1.5,
                        ),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                weapon.isImmune ? '🛡️ MISSILE WEAPON (SHIELDED)' : '🚀 MISSILE WEAPON',
                                style: TextStyle(
                                  color: weapon.isImmune ? const Color(0xFF00E5FF) : const Color(0xFFEF4444),
                                  fontSize: 10,
                                  fontWeight: FontWeight.w900,
                                  fontFamily: 'monospace',
                                ),
                              ),
                              Text(
                                '${weapon.health} / ${MissileWeapon.maxHp} HP',
                                style: const TextStyle(
                                  color: Colors.white70,
                                  fontSize: 8.5,
                                  fontWeight: FontWeight.bold,
                                  fontFamily: 'monospace',
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(3),
                            child: LinearProgressIndicator(
                              value: (weapon.health / MissileWeapon.maxHp).clamp(0.0, 1.0),
                              minHeight: 10,
                              backgroundColor: Colors.black54,
                              valueColor: AlwaysStoppedAnimation<Color>(
                                weapon.isImmune ? const Color(0xFF00E5FF) : const Color(0xFFEF4444),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),

            // Top Center (When in Boss arena): Viper Warlord Boss Health Bar
            if (isNearBoss && boss.health > 0)
              Positioned(
                top: 48,
                left: 0,
                right: 0,
                child: SafeArea(
                  child: Center(
                    child: Container(
                      width: 280,
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: const Color(0xFF0F172A).withValues(alpha: 0.95),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: const Color(0xFFEF4444), width: 1.5),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                '💀 VIPER WARLORD (BOSS)',
                                style: TextStyle(
                                  color: Color(0xFFEF4444),
                                  fontSize: 10,
                                  fontWeight: FontWeight.w900,
                                  fontFamily: 'monospace',
                                ),
                              ),
                              Text(
                                'CHAPTER 4 FINALE',
                                style: TextStyle(
                                  color: Colors.white60,
                                  fontSize: 8,
                                  fontWeight: FontWeight.bold,
                                  fontFamily: 'monospace',
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(3),
                            child: LinearProgressIndicator(
                              value: (boss.health / boss.maxHealth).clamp(0.0, 1.0),
                              minHeight: 10,
                              backgroundColor: Colors.black54,
                              valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFFEF4444)),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),

            // Bottom-Left Movement Controls: [◀ LEFT] and [RIGHT ▶]
            Positioned(
              bottom: 24,
              left: 24,
              child: SafeArea(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _buildControlButton(
                      label: '◀',
                      onDown: game.startMoveLeft,
                      onUp: game.stopMoveLeft,
                    ),
                    const SizedBox(width: 14),
                    _buildControlButton(
                      label: '▶',
                      onDown: game.startMoveRight,
                      onUp: game.stopMoveRight,
                    ),
                  ],
                ),
              ),
            ),

            // Bottom-Right Action Buttons: [DROP] [JUMP] [PUNCH] [KICK] [SKILL]
            Positioned(
              bottom: 24,
              right: 24,
              child: SafeArea(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Drop Down Through Platform
                    _buildActionButton(
                      label: 'DROP',
                      subLabel: 'DOWN',
                      color: const Color(0xFF64748B),
                      onTap: game.dropDownPlatform,
                    ),
                    const SizedBox(width: 8),

                    // Jump Button
                    _buildActionButton(
                      label: 'JUMP',
                      color: const Color(0xFF38BDF8),
                      onTap: game.jump,
                    ),
                    const SizedBox(width: 8),

                    // Punch Button
                    _buildActionButton(
                      label: 'PUNCH',
                      color: const Color(0xFFEF4444),
                      onTap: game.attackPunch,
                    ),
                    const SizedBox(width: 8),

                    // Kick Button
                    _buildActionButton(
                      label: 'KICK',
                      color: const Color(0xFFF97316),
                      onTap: game.attackKick,
                    ),
                    const SizedBox(width: 8),

                    // Skill 1 (Web Shot)
                    _buildActionButton(
                      label: 'SKILL',
                      subLabel: player.skill1Cooldown > 0
                          ? '${player.skill1Cooldown.toStringAsFixed(1)}s'
                          : (player.webFluid < 1.0 ? 'EMPTY' : 'WEB'),
                      color: (player.skill1Cooldown > 0 || player.webFluid < 1.0)
                          ? const Color(0xFF475569)
                          : const Color(0xFFA855F7),
                      onTap: (player.skill1Cooldown > 0 || player.webFluid < 1.0)
                          ? null
                          : game.useSkill,
                    ),
                  ],
                ),
              ),
            ),

            // Pause Overlay Menu
            if (_isPaused)
              _buildOverlayMenu(
                title: 'MISSION PAUSED',
                accentColor: const Color(0xFF38BDF8),
                buttons: [
                  _MenuBtn(
                    text: 'RESUME MISSION',
                    color: const Color(0xFF10B981),
                    onTap: () {
                      setState(() {
                        _isPaused = false;
                        game.paused = false;
                      });
                    },
                  ),
                  _MenuBtn(
                    text: 'RETRY CHAPTER 4',
                    color: const Color(0xFFF59E0B),
                    onTap: () {
                      setState(() {
                        _isPaused = false;
                        game.paused = false;
                        game.restartMission();
                      });
                    },
                  ),
                  _MenuBtn(
                    text: 'EXIT TO MAIN MENU',
                    color: const Color(0xFFEF4444),
                    onTap: () {
                      game.onExitToMenu?.call();
                    },
                  ),
                ],
              ),

            // Defeated Overlay Menu
            if (player.isDefeated && !game.hasCompleted)
              _buildOverlayMenu(
                title: 'SPIDER-MAN DEFEATED',
                accentColor: const Color(0xFFEF4444),
                buttons: [
                  _MenuBtn(
                    text: 'RETRY CHAPTER 4',
                    color: const Color(0xFFF59E0B),
                    onTap: () {
                      game.restartMission();
                    },
                  ),
                  _MenuBtn(
                    text: 'EXIT TO MAIN MENU',
                    color: const Color(0xFFEF4444),
                    onTap: () {
                      game.onExitToMenu?.call();
                    },
                  ),
                ],
              ),
          ],
        );
  }

  Widget _buildControlButton({
    required String label,
    required VoidCallback onDown,
    required VoidCallback onUp,
  }) {
    return GestureDetector(
      onTapDown: (_) => onDown(),
      onTapUp: (_) => onUp(),
      onTapCancel: () => onUp(),
      child: Container(
        width: 58,
        height: 58,
        decoration: BoxDecoration(
          color: const Color(0xFF0F172A).withValues(alpha: 0.85),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFF38BDF8), width: 2.0),
        ),
        child: Center(
          child: Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 24,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildActionButton({
    required String label,
    String? subLabel,
    required Color color,
    VoidCallback? onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 54,
        height: 54,
        decoration: BoxDecoration(
          color: onTap != null ? color.withValues(alpha: 0.88) : color.withValues(alpha: 0.35),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: Colors.white54, width: 1.5),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              label,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 10,
                fontWeight: FontWeight.w900,
                fontFamily: 'monospace',
              ),
            ),
            if (subLabel != null)
              Text(
                subLabel,
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 8,
                  fontWeight: FontWeight.bold,
                  fontFamily: 'monospace',
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildOverlayMenu({
    required String title,
    required Color accentColor,
    required List<_MenuBtn> buttons,
  }) {
    return Container(
      color: Colors.black87,
      child: Center(
        child: PixelContainer(
          padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
          backgroundColor: const Color(0xFF0F172A),
          borderColor: accentColor,
          borderWidth: 2.5,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 340),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: accentColor,
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                    fontFamily: 'monospace',
                    letterSpacing: 1.2,
                  ),
                ),
                const SizedBox(height: 18),
                for (final btn in buttons) ...[
                  GestureDetector(
                    onTap: btn.onTap,
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      margin: const EdgeInsets.only(bottom: 10),
                      decoration: BoxDecoration(
                        color: btn.color,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Center(
                        child: Text(
                          btn.text,
                          style: const TextStyle(
                            color: Colors.black,
                            fontSize: 12,
                            fontWeight: FontWeight.w900,
                            fontFamily: 'monospace',
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MenuBtn {
  final String text;
  final Color color;
  final VoidCallback onTap;

  _MenuBtn({required this.text, required this.color, required this.onTap});
}
