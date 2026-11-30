import 'package:flutter/material.dart';
import 'package:spideyhood/game/services/story_progress_service.dart';
import 'package:spideyhood/game/survival/endless_survival_game.dart';
import 'package:spideyhood/game/ui/game_touch_controls.dart';
import 'package:spideyhood/game/ui/pixel_widgets.dart';

/// In-game HUD for Endless Wave Survival Mode.
/// Displays Wave indicator, mission objectives, web fluid, controls, pause & game over dialogs.
class EndlessSurvivalHud extends StatefulWidget {
  final EndlessSurvivalGame game;
  final VoidCallback? onRetry;
  final VoidCallback? onExit;

  const EndlessSurvivalHud({
    super.key,
    required this.game,
    this.onRetry,
    this.onExit,
  });

  @override
  State<EndlessSurvivalHud> createState() => _EndlessSurvivalHudState();
}

class _EndlessSurvivalHudState extends State<EndlessSurvivalHud> {
  bool _isMenuOpen = false;

  @override
  void initState() {
    super.initState();
    widget.game.onWaveChanged = () {
      if (mounted) setState(() {});
    };
    widget.game.onGameOver = () {
      StoryProgressService.instance.saveEndlessWave(widget.game.currentWave);
      if (mounted) setState(() {});
    };
  }

  @override
  Widget build(BuildContext context) {
    final game = widget.game;
    final bestWave = StoryProgressService.instance.bestEndlessWave;
    final mapName = game.currentMap == EndlessMapType.warehouse
        ? 'ABANDONED WAREHOUSE'
        : 'MANHATTAN HARBOR';

    return Stack(
      children: [
        // Top Left: Title -> Wave -> Mission -> Web Fluid Indicator
        Positioned(
          top: 12,
          left: 14,
          child: PixelContainer(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            backgroundColor: const Color(0xFF0F172A).withValues(alpha: 0.85),
            borderColor: const Color(0xFF38BDF8),
            borderWidth: 1.5,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                // 1. Title & Wave
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 5,
                      height: 5,
                      decoration: const BoxDecoration(
                        color: Color(0xFF22C55E),
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      'ENDLESS MODE • WAVE ${game.currentWave}',
                      style: const TextStyle(
                        color: Color(0xFF38BDF8),
                        fontSize: 9.5,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.8,
                        fontFamily: 'monospace',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 1),
                Text(
                  'ARENA: $mapName',
                  style: const TextStyle(
                    color: Color(0xFF94A3B8),
                    fontSize: 7.5,
                    fontWeight: FontWeight.bold,
                    fontFamily: 'monospace',
                  ),
                ),
                const SizedBox(height: 1),
                Text(
                  game.currentStage == EndlessWaveStage.skirmish
                      ? 'STAGE: SKIRMISH'
                      : (game.currentStage == EndlessWaveStage.gunnerTactical
                          ? 'STAGE: GUNNER TACTICAL'
                          : (game.currentStage == EndlessWaveStage.ambush
                              ? 'STAGE: AMBUSH'
                              : 'FINAL: VIPER BOSS')),
                  style: const TextStyle(
                    color: Color(0xFF38BDF8),
                    fontSize: 7.5,
                    fontWeight: FontWeight.bold,
                    fontFamily: 'monospace',
                  ),
                ),
                const SizedBox(height: 3),

                // 2. Mission
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      game.defeatedEnemiesInWave >= game.totalEnemiesInWave
                          ? Icons.check_circle
                          : Icons.gps_fixed,
                      color: game.defeatedEnemiesInWave >= game.totalEnemiesInWave
                          ? const Color(0xFF22C55E)
                          : const Color(0xFFF59E0B),
                      size: 11,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      'ENEMIES: ${game.defeatedEnemiesInWave}/${game.totalEnemiesInWave}',
                      style: const TextStyle(
                        color: Color(0xFFE2E8F0),
                        fontSize: 8.0,
                        fontWeight: FontWeight.bold,
                        fontFamily: 'monospace',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 3),

                // 3. Web Fluid Indicator
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.blur_on, color: Color(0xFF38BDF8), size: 12),
                    const SizedBox(width: 4),
                    Container(
                      width: 72,
                      height: 6,
                      decoration: BoxDecoration(
                        color: Colors.black,
                        borderRadius: BorderRadius.circular(2),
                        border: Border.all(
                          color: const Color(0xFF38BDF8).withValues(alpha: 0.6),
                          width: 1,
                        ),
                      ),
                      child: FractionallySizedBox(
                        alignment: Alignment.centerLeft,
                        widthFactor: (game.player.webFluid / 10.0).clamp(0.0, 1.0),
                        child: Container(
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [Color(0xFF0284C7), Color(0xFF38BDF8)],
                            ),
                            borderRadius: BorderRadius.circular(1),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      '${game.player.webFluid.toInt()}',
                      style: const TextStyle(
                        color: Color(0xFF38BDF8),
                        fontSize: 8.0,
                        fontWeight: FontWeight.w900,
                        fontFamily: 'monospace',
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),

        // Top Right Stats: Best Wave, Kills, God Mode, Pause
        Positioned(
          top: 12,
          right: 14,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Best Wave Badge
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFF1E293B).withValues(alpha: 0.9),
                  borderRadius: BorderRadius.circular(4),
                  border: Border.all(color: const Color(0xFFF59E0B), width: 1.5),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.star, color: Color(0xFFFACC15), size: 13),
                    const SizedBox(width: 4),
                    Text(
                      'BEST: W$bestWave',
                      style: const TextStyle(
                        color: Color(0xFFFACC15),
                        fontWeight: FontWeight.w900,
                        fontSize: 9.5,
                        fontFamily: 'monospace',
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),

              // Total Kills
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFF1E293B).withValues(alpha: 0.9),
                  borderRadius: BorderRadius.circular(4),
                  border: Border.all(color: const Color(0xFF38BDF8), width: 1.5),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.shield, color: Color(0xFF38BDF8), size: 13),
                    const SizedBox(width: 4),
                    Text(
                      'KILLS: ${game.totalEnemiesDefeated}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w900,
                        fontSize: 9.5,
                        fontFamily: 'monospace',
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),

              // Pause Menu Button
              InkWell(
                onTap: () {
                  setState(() {
                    _isMenuOpen = !_isMenuOpen;
                  });
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: const Color(0xFFDC2626),
                    borderRadius: BorderRadius.circular(4),
                    border: Border.all(color: Colors.white, width: 1.5),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.pause, color: Colors.white, size: 13),
                      SizedBox(width: 3),
                      Text(
                        'PAUSE',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w900,
                          fontSize: 10,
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

        // Controls (Bottom Left: Horizontal Movement)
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

        // Controls (Bottom Right: Diamond Layout)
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

        // Pause Menu Dialog
        if (_isMenuOpen)
          Positioned.fill(
            child: Container(
              color: Colors.black.withValues(alpha: 0.8),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 340),
                  child: PixelContainer(
                    backgroundColor: const Color(0xFF0F172A),
                    borderColor: const Color(0xFF38BDF8),
                    borderWidth: 3,
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text(
                          'SURVIVAL PAUSED',
                          style: TextStyle(
                            color: Color(0xFF38BDF8),
                            fontWeight: FontWeight.w900,
                            fontSize: 18,
                            letterSpacing: 2.0,
                            fontFamily: 'monospace',
                          ),
                        ),
                        const SizedBox(height: 16),
                        PixelButton(
                          text: 'RESUME SURVIVAL ▶',
                          color: const Color(0xFF16A34A),
                          isFullWidth: true,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          onPressed: () {
                            setState(() {
                              _isMenuOpen = false;
                            });
                          },
                        ),
                        const SizedBox(height: 10),
                        PixelButton(
                          text: 'RESTART SURVIVAL ↺',
                          color: const Color(0xFF0284C7),
                          isFullWidth: true,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          onPressed: () {
                            widget.onRetry?.call();
                          },
                        ),
                        const SizedBox(height: 10),
                        PixelButton(
                          text: 'MAIN MENU ❖',
                          color: const Color(0xFFDC2626),
                          isFullWidth: true,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          onPressed: () {
                            widget.onExit?.call();
                          },
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),

        // Game Over Dialog
        if (game.isGameOver)
          Positioned.fill(
            child: Container(
              color: Colors.black.withValues(alpha: 0.85),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 360),
                  child: PixelContainer(
                    backgroundColor: const Color(0xFF0F172A),
                    borderColor: const Color(0xFFEF4444),
                    borderWidth: 3.5,
                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.dangerous, color: Color(0xFFEF4444), size: 28),
                            SizedBox(width: 8),
                            Text(
                              'SURVIVAL OVER',
                              style: TextStyle(
                                color: Color(0xFFEF4444),
                                fontWeight: FontWeight.w900,
                                fontSize: 20,
                                letterSpacing: 2.0,
                                fontFamily: 'monospace',
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        Container(height: 2, color: const Color(0xFFEF4444).withValues(alpha: 0.5)),
                        const SizedBox(height: 14),
                        Text(
                          'WAVE REACHED: ${game.currentWave}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            fontFamily: 'monospace',
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'TOTAL DEFEATED: ${game.totalEnemiesDefeated}',
                          style: const TextStyle(
                            color: Color(0xFF94A3B8),
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            fontFamily: 'monospace',
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          game.currentWave >= bestWave && game.currentWave > 1
                              ? '★ NEW BEST RECORD! ★'
                              : 'BEST RECORD: WAVE $bestWave',
                          style: TextStyle(
                            color: game.currentWave >= bestWave && game.currentWave > 1
                                ? const Color(0xFFFACC15)
                                : const Color(0xFF38BDF8),
                            fontSize: 13,
                            fontWeight: FontWeight.w900,
                            fontFamily: 'monospace',
                          ),
                        ),
                        const SizedBox(height: 18),
                        PixelButton(
                          text: 'PLAY AGAIN ↺',
                          color: const Color(0xFF0284C7),
                          isFullWidth: true,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          onPressed: () {
                            widget.onRetry?.call();
                          },
                        ),
                        const SizedBox(height: 10),
                        PixelButton(
                          text: 'MAIN MENU ❖',
                          color: const Color(0xFFDC2626),
                          isFullWidth: true,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          onPressed: () {
                            widget.onExit?.call();
                          },
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
