import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:spideyhood/game/services/story_progress_service.dart';
import 'package:spideyhood/game/story/harbor_game.dart';
import 'package:spideyhood/game/ui/harbor_hud.dart';
import 'package:spideyhood/game/ui/mode_select_screen.dart';
import 'package:spideyhood/game/ui/story_intro_screen.dart';

/// Screen hosting Manhattan Harbor mission (Story Mode Chapter 3).
class HarborScreen extends StatefulWidget {
  final bool startAfterStory2_2;
  final bool isFinalBossShowdown;

  const HarborScreen({
    super.key,
    this.startAfterStory2_2 = false,
    this.isFinalBossShowdown = false,
  });

  @override
  State<HarborScreen> createState() => _HarborScreenState();
}

class _HarborScreenState extends State<HarborScreen> {
  late final HarborGame _game;

  @override
  void initState() {
    super.initState();
    _game = HarborGame(
      startAfterStory2_2: widget.startAfterStory2_2,
      isFinalBossShowdown: widget.isFinalBossShowdown,
    );
    _game.onRestartPart = () {
      if (mounted) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (_) => HarborScreen(
              startAfterStory2_2: true,
              isFinalBossShowdown: widget.isFinalBossShowdown,
            ),
          ),
        );
      }
    };
    _game.onRestartStory = () async {
      await StoryProgressService.instance.resetStory();
      if (mounted) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => const StoryIntroScreen()),
        );
      }
    };
    _game.onExitToMenu = () {
      if (mounted) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => const ModeSelectScreen()),
        );
      }
    };
    _game.onMissionComplete = () async {
      if (widget.isFinalBossShowdown) {
        await StoryProgressService.instance.completePart5();
        if (mounted) {
          Navigator.of(context).pushReplacement(
            MaterialPageRoute(builder: (_) => const ModeSelectScreen()),
          );
        }
      } else {
        await StoryProgressService.instance.completePart3();
        if (mounted) {
          Navigator.of(context).pushReplacement(
            MaterialPageRoute(builder: (_) => const StoryPart3Screen()),
          );
        }
      }
    };
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: GameWidget<HarborGame>(
        game: _game,
        overlayBuilderMap: {
          'HarborHud': (context, game) => HarborHud(game: game),
          'StoryPart2_1': (context, game) => StoryViewerScreen(
                modeBadgeText: 'STORY MODE: CHAPTER 3 • INFILTRATION BRIEFING',
                images: HarborGame.part2_1Images,
                captions: HarborGame.part2_1Captions,
                onComplete: () {
                  game.onStory2_1Complete();
                },
                onBackToMenu: () {
                  try {
                    game.overlays.remove('StoryPart2_1');
                  } catch (_) {}
                  game.onExitToMenu?.call();
                },
              ),
          'StoryPart2_2': (context, game) => StoryViewerScreen(
                modeBadgeText: 'STORY MODE: CHAPTER 3 • SENTRY INTERCEPTION',
                images: HarborGame.part2_2Images,
                captions: HarborGame.part2_2Captions,
                onComplete: () {
                  game.onStory2_2Complete();
                },
                onBackToMenu: () {
                  try {
                    game.overlays.remove('StoryPart2_2');
                  } catch (_) {}
                  game.onExitToMenu?.call();
                },
              ),
        },
        initialActiveOverlays: const ['HarborHud'],
      ),
    );
  }
}
