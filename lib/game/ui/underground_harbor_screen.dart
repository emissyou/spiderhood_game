import 'package:flame/game.dart';
import 'package:flutter/material.dart';

import 'package:spideyhood/game/services/story_progress_service.dart';
import 'package:spideyhood/game/story/underground_harbor_game.dart';
import 'package:spideyhood/game/ui/harbor_screen.dart';
import 'package:spideyhood/game/ui/mode_select_screen.dart';
import 'package:spideyhood/game/ui/story_intro_screen.dart';
import 'package:spideyhood/game/ui/underground_harbor_hud.dart';

/// Screen hosting Underground Harbor Inner Facility & Boss Showdown (Story Mode Chapter 4).
class UndergroundHarborScreen extends StatefulWidget {
  const UndergroundHarborScreen({super.key});

  @override
  State<UndergroundHarborScreen> createState() => _UndergroundHarborScreenState();
}

class _UndergroundHarborScreenState extends State<UndergroundHarborScreen> {
  late final UndergroundHarborGame _game;

  @override
  void initState() {
    super.initState();
    _game = UndergroundHarborGame();

    _game.onRestartPart = () {
      if (mounted) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => const UndergroundHarborScreen()),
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

    _game.onExitToSurface = () async {
      await StoryProgressService.instance.completePart4();
      if (mounted) {
        Navigator.of(context).pushReplacement(
          PageRouteBuilder(
            pageBuilder: (context, anim1, anim2) => const HarborScreen(isFinalBossShowdown: true),
            transitionsBuilder: (context, anim1, anim2, child) {
              return FadeTransition(opacity: anim1, child: child);
            },
            transitionDuration: const Duration(milliseconds: 500),
          ),
        );
      }
    };

    _game.onMissionComplete = () async {
      await StoryProgressService.instance.completePart4();
      if (mounted) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => const ModeSelectScreen()),
        );
      }
    };
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: GameWidget<UndergroundHarborGame>(
        game: _game,
        overlayBuilderMap: {
          'UndergroundHud': (context, game) => UndergroundHarborHud(game: game),
          'StoryPart4': (context, game) => StoryViewerScreen(
                modeBadgeText: 'STORY MODE: CHAPTER 4 • WEAPON PROTOCOL',
                images: UndergroundHarborGame.part4Images,
                captions: UndergroundHarborGame.part4Captions,
                onComplete: () {
                  game.onStoryPart4Complete();
                },
                onBackToMenu: () {
                  try {
                    game.overlays.remove('StoryPart4');
                  } catch (_) {}
                  game.onExitToMenu?.call();
                },
              ),
          'StoryPart5': (context, game) => StoryViewerScreen(
                modeBadgeText: 'STORY MODE: CHAPTER 4 • FINAL CONFRONTATION',
                images: UndergroundHarborGame.part5Images,
                captions: UndergroundHarborGame.part5Captions,
                onComplete: () {
                  game.onStoryPart5Complete();
                },
                onBackToMenu: () {
                  try {
                    game.overlays.remove('StoryPart5');
                  } catch (_) {}
                  game.onExitToMenu?.call();
                },
              ),
          'StoryPart6': (context, game) => StoryViewerScreen(
                modeBadgeText: 'STORY MODE: CHAPTER 4 • SURFACE PURSUIT',
                images: UndergroundHarborGame.part6Images,
                captions: UndergroundHarborGame.part6Captions,
                onComplete: () {
                  game.onStoryPart6Complete();
                },
                onBackToMenu: () {
                  try {
                    game.overlays.remove('StoryPart6');
                  } catch (_) {}
                  game.onExitToMenu?.call();
                },
              ),
        },
        initialActiveOverlays: const ['UndergroundHud'],
      ),
    );
  }
}
