import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:spideyhood/game/services/story_progress_service.dart';
import 'package:spideyhood/game/survival/endless_survival_game.dart';
import 'package:spideyhood/game/ui/endless_survival_hud.dart';
import 'package:spideyhood/game/ui/mode_select_screen.dart';
import 'package:spideyhood/game/ui/square_mosaic_transition.dart';

/// Screen hosting Endless Survival Mode with alternating Warehouse and Harbor maps,
/// and retro square-mosaic transitions when changing maps between waves.
class EndlessSurvivalScreen extends StatefulWidget {
  const EndlessSurvivalScreen({super.key});

  @override
  State<EndlessSurvivalScreen> createState() => _EndlessSurvivalScreenState();
}

class _EndlessSurvivalScreenState extends State<EndlessSurvivalScreen> {
  late EndlessSurvivalGame _game;
  bool _isTransitionActive = false;
  int _clearedWave = 1;
  int _nextWave = 2;
  String _nextMapName = 'Manhattan Harbor';

  @override
  void initState() {
    super.initState();
    _initGame();
  }

  void _initGame() {
    _game = EndlessSurvivalGame();

    _game.onWaveCleared = () {
      if (!mounted) return;
      setState(() {
        _clearedWave = _game.currentWave;
        _nextWave = _clearedWave + 1;
        _nextMapName = (_nextWave % 2 == 1) ? 'Abandoned Warehouse' : 'Manhattan Harbor';
        _isTransitionActive = true;
        _game.isTransitioningWave = true;
      });
    };

    _game.onExitToMenu = () {
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const ModeSelectScreen()),
      );
    };
  }

  void _retrySurvival() {
    setState(() {
      _isTransitionActive = false;
      _initGame();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          // 1. The Endless Game Widget
          GameWidget<EndlessSurvivalGame>(
            game: _game,
            overlayBuilderMap: {
              'EndlessHud': (context, game) => EndlessSurvivalHud(
                    game: game,
                    onRetry: _retrySurvival,
                    onExit: () {
                      StoryProgressService.instance.saveEndlessWave(_game.currentWave);
                      Navigator.of(context).pushReplacement(
                        MaterialPageRoute(builder: (_) => const ModeSelectScreen()),
                      );
                    },
                  ),
            },
            initialActiveOverlays: const ['EndlessHud'],
          ),

          // 2. Square Mosaic Map Transition Overlay
          SquareMosaicTransitionOverlay(
            isVisible: _isTransitionActive,
            clearedWave: _clearedWave,
            nextWave: _nextWave,
            nextMapName: _nextMapName,
            onMidpoint: () {
              _game.advanceToNextWave();
            },
            onFinished: () {
              if (mounted) {
                setState(() {
                  _isTransitionActive = false;
                  _game.isTransitioningWave = false;
                });
              }
            },
          ),
        ],
      ),
    );
  }
}
