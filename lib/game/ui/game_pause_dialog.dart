import 'package:flutter/material.dart';
import '../services/audio_manager.dart';
import 'pixel_widgets.dart';

/// Unified, pixel-perfect in-game pause and game over dialog.
/// Guarantees exact uniform button dimensions, consistent colors,
/// and arcade styling across ALL story chapters and survival mode.
class GamePauseDialog extends StatelessWidget {
  final String title;
  final String? subtitle;
  final bool isGameOver;
  final VoidCallback? onResume;
  final VoidCallback onRestartMission;
  final VoidCallback? onRestartStory;
  final bool? isGodMode;
  final VoidCallback? onToggleGodMode;
  final VoidCallback onExitToMenu;

  const GamePauseDialog({
    super.key,
    required this.title,
    this.subtitle,
    this.isGameOver = false,
    this.onResume,
    required this.onRestartMission,
    this.onRestartStory,
    this.isGodMode,
    this.onToggleGodMode,
    required this.onExitToMenu,
  });

  @override
  Widget build(BuildContext context) {
    final borderColor = isGameOver ? const Color(0xFFEF4444) : const Color(0xFF38BDF8);

    return Container(
      color: Colors.black.withValues(alpha: 0.82),
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 320),
            child: PixelContainer(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
              backgroundColor: const Color(0xFF0F172A),
              borderColor: borderColor,
              borderWidth: 3.0,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Title
                  Text(
                    title,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: borderColor,
                      fontWeight: FontWeight.w900,
                      fontSize: 18,
                      letterSpacing: 2.0,
                      fontFamily: 'monospace',
                    ),
                  ),

                  // Subtitle
                  if (subtitle != null) ...[
                    const SizedBox(height: 6),
                    Text(
                      subtitle!,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Color(0xFF94A3B8),
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        fontFamily: 'monospace',
                        letterSpacing: 0.8,
                      ),
                    ),
                  ],

                  const SizedBox(height: 18),

                  // 1. Resume Game (Only when alive and callback provided)
                  if (!isGameOver && onResume != null) ...[
                    _buildUniformButton(
                      text: 'RESUME GAME ▶',
                      color: const Color(0xFF16A34A),
                      textColor: Colors.white,
                      onTap: onResume!,
                    ),
                    const SizedBox(height: 10),
                  ],

                  // 2. Restart Mission / Part
                  _buildUniformButton(
                    text: 'RESTART MISSION ↺',
                    color: const Color(0xFF0284C7),
                    textColor: Colors.white,
                    onTap: onRestartMission,
                  ),
                  const SizedBox(height: 10),

                  // 3. Restart Story from Beginning (Story mode only)
                  if (onRestartStory != null) ...[
                    _buildUniformButton(
                      text: 'RESTART STORY ↺',
                      color: const Color(0xFFEA580C),
                      textColor: Colors.white,
                      onTap: onRestartStory!,
                    ),
                    const SizedBox(height: 10),
                  ],

                  // 4. Godmode Toggle (Optional dev/accessibility tool)
                  if (onToggleGodMode != null && isGodMode != null) ...[
                    _buildUniformButton(
                      text: isGodMode!
                          ? '⚡ GODMODE: ON (IMMORTAL)'
                          : '⚡ GODMODE: OFF',
                      color: isGodMode!
                          ? const Color(0xFFF59E0B)
                          : const Color(0xFF334155),
                      textColor: isGodMode! ? Colors.black : Colors.white70,
                      onTap: onToggleGodMode!,
                    ),
                    const SizedBox(height: 10),
                  ],

                  // 5. Main Menu
                  _buildUniformButton(
                    text: 'MAIN MENU ❖',
                    color: const Color(0xFFDC2626),
                    textColor: Colors.white,
                    onTap: onExitToMenu,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildUniformButton({
    required String text,
    required Color color,
    required Color textColor,
    required VoidCallback onTap,
  }) {
    return PixelButton(
      text: text,
      color: color,
      textColor: textColor,
      fontSize: 11.5,
      isFullWidth: true,
      padding: const EdgeInsets.symmetric(vertical: 12),
      onPressed: () {
        AudioManager.instance.playButtonClick();
        onTap();
      },
    );
  }
}
