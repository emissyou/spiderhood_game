import 'package:flutter/material.dart';
import '../services/audio_manager.dart';
import '../services/story_progress_service.dart';
import 'harbor_screen.dart';
import 'loading_screen.dart';
import 'moonlit_rooftop_screen.dart';
import 'pixel_widgets.dart';
import 'story_intro_screen.dart';
import 'survival_level_screen.dart';

/// Pixelated Mode Selection Screen (Main Menu) offering Story Mode and Survival Mode.
class ModeSelectScreen extends StatefulWidget {
  const ModeSelectScreen({super.key});

  @override
  State<ModeSelectScreen> createState() => _ModeSelectScreenState();
}

class _ModeSelectScreenState extends State<ModeSelectScreen> {
  @override
  void initState() {
    super.initState();
    // Guarantee background music starts playing as soon as Main Menu opens!
    AudioManager.instance.playBgm();
    // Load checkpoint
    StoryProgressService.instance.loadProgress().then((_) {
      if (mounted) setState(() {});
    });
  }

  Color _getPartColor(int partNumber) {
    switch (partNumber) {
      case 1:
        return const Color(0xFF10B981);
      case 2:
        return const Color(0xFF38BDF8);
      case 3:
        return const Color(0xFFF59E0B);
      case 4:
        return const Color(0xFFEF4444);
      case 5:
        return const Color(0xFFEC4899);
      default:
        return const Color(0xFF00F0FF);
    }
  }

  void _launchPart(BuildContext context, int part) async {
    AudioManager.instance.resumeBgmIfSuspended();
    await StoryProgressService.instance.saveProgress(part);
    if (!context.mounted) return;
    Widget screen;
    switch (part) {
      case 1:
        screen = const StoryIntroScreen();
        break;
      case 2:
        screen = const MoonlitRooftopScreen();
        break;
      case 3:
        screen = const HarborScreen();
        break;
      case 4:
        screen = const StoryPart3Screen();
        break;
      case 5:
        screen = const HarborScreen(isFinalBossShowdown: true);
        break;
      default:
        screen = const StoryIntroScreen();
    }
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => screen),
    );
  }

  void _showStoryOptionsDialog(BuildContext context) {
    final story = StoryProgressService.instance;
    showDialog(
      context: context,
      barrierColor: Colors.black87,
      builder: (ctx) {
        return Center(
          child: SingleChildScrollView(
            child: PixelContainer(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              backgroundColor: const Color(0xFF0F172A),
              borderColor: const Color(0xFF00F0FF),
              borderWidth: 2.5,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      'CHOOSE STORY PART',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                        fontFamily: 'monospace',
                        letterSpacing: 1.2,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'CURRENT PROGRESS: ${story.currentPartTitle}',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Color(0xFF38BDF8),
                        fontSize: 9.5,
                        fontWeight: FontWeight.bold,
                        fontFamily: 'monospace',
                      ),
                    ),
                    const SizedBox(height: 14),

                    // Choice 1: Part 1
                    _buildPartSelectionTile(
                      partNumber: 1,
                      title: 'PART 1: THE ABANDONED WAREHOUSE',
                      subtitle: 'Docklands infiltration, syndicate sentries & Viper Warlord boss',
                      accentColor: const Color(0xFF10B981),
                      isActive: story.currentPart == 1,
                      onTap: () {
                        Navigator.of(ctx).pop();
                        _launchPart(context, 1);
                      },
                    ),
                    const SizedBox(height: 8),

                    // Choice 2: Part 2
                    _buildPartSelectionTile(
                      partNumber: 2,
                      title: 'PART 2: MOONLIT ROOFTOP CITYSCAPE',
                      subtitle: 'Midnight skyline, rooftop marksman minion & city platforming',
                      accentColor: const Color(0xFF38BDF8),
                      isActive: story.currentPart == 2,
                      onTap: () {
                        Navigator.of(ctx).pop();
                        _launchPart(context, 2);
                      },
                    ),
                    const SizedBox(height: 8),

                    // Choice 3: Part 3
                    _buildPartSelectionTile(
                      partNumber: 3,
                      title: 'PART 3: MANHATTAN HARBOR DOCKS',
                      subtitle: 'Waterfront cargo docks, container cranes & ship deck combat',
                      accentColor: const Color(0xFFF59E0B),
                      isActive: story.currentPart == 3,
                      onTap: () {
                        Navigator.of(ctx).pop();
                        _launchPart(context, 3);
                      },
                    ),
                    const SizedBox(height: 8),

                    // Choice 4: Part 4
                    _buildPartSelectionTile(
                      partNumber: 4,
                      title: 'PART 4: UNDERGROUND HARBOR FACILITY',
                      subtitle: '3-floor facility, catwalk ladders & Viper Warlord boss showdown',
                      accentColor: const Color(0xFFEF4444),
                      isActive: story.currentPart == 4,
                      onTap: () {
                        Navigator.of(ctx).pop();
                        _launchPart(context, 4);
                      },
                    ),
                    const SizedBox(height: 8),

                    // Choice 5: Part 5
                    _buildPartSelectionTile(
                      partNumber: 5,
                      title: 'PART 5: HARBOR SURFACE SHOWDOWN',
                      subtitle: '1v1 final showdown with Viper Warlord on the surface dock',
                      accentColor: const Color(0xFFEC4899),
                      isActive: story.currentPart == 5,
                      onTap: () {
                        Navigator.of(ctx).pop();
                        _launchPart(context, 5);
                      },
                    ),
                    const SizedBox(height: 14),

                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        PixelButton(
                          text: 'RESET STORY ↺',
                          color: const Color(0xFFEF4444),
                          textColor: Colors.white,
                          fontSize: 9.5,
                          onPressed: () async {
                            Navigator.of(ctx).pop();
                            AudioManager.instance.resumeBgmIfSuspended();
                            await story.resetStory();
                            if (context.mounted) {
                              Navigator.of(context).pushReplacement(
                                MaterialPageRoute(builder: (_) => const StoryIntroScreen()),
                              );
                            }
                          },
                        ),
                        const SizedBox(width: 10),
                        PixelButton(
                          text: 'CLOSE ◀',
                          color: Colors.white24,
                          textColor: Colors.white,
                          fontSize: 9.5,
                          onPressed: () => Navigator.of(ctx).pop(),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildPartSelectionTile({
    required int partNumber,
    required String title,
    required String subtitle,
    required Color accentColor,
    required bool isActive,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: const Color(0xFF1E293B),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: isActive ? accentColor : Colors.white24,
            width: isActive ? 2.5 : 1.5,
          ),
          boxShadow: [
            BoxShadow(
              color: isActive ? accentColor.withValues(alpha: 0.25) : Colors.black45,
              offset: const Offset(2, 2),
              blurRadius: isActive ? 6 : 0,
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: accentColor.withValues(alpha: 0.18),
                shape: BoxShape.circle,
                border: Border.all(color: accentColor, width: 1.5),
              ),
              child: Text(
                '$partNumber',
                style: TextStyle(
                  color: accentColor,
                  fontWeight: FontWeight.w900,
                  fontSize: 14,
                  fontFamily: 'monospace',
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          title,
                          style: TextStyle(
                            color: isActive ? accentColor : Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.w900,
                            fontFamily: 'monospace',
                            letterSpacing: 0.5,
                          ),
                        ),
                      ),
                      if (isActive)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                          decoration: BoxDecoration(
                            color: accentColor,
                            borderRadius: BorderRadius.circular(3),
                          ),
                          child: const Text(
                            'ACTIVE',
                            style: TextStyle(
                              color: Colors.black,
                              fontSize: 8,
                              fontWeight: FontWeight.w900,
                              fontFamily: 'monospace',
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      color: Color(0xFF94A3B8),
                      fontSize: 9,
                      fontFamily: 'monospace',
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Icon(Icons.play_circle_fill, color: accentColor, size: 24),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (_) {
        // User interacted! Immediately wake up any browser-suspended audio context
        AudioManager.instance.resumeBgmIfSuspended();
      },
      child: Scaffold(
        backgroundColor: const Color(0xFF0F111A),
        body: Stack(
        children: [
          // Background ambient art
          Positioned.fill(
            child: Opacity(
              opacity: 0.12,
              child: Image.asset(
                'assets/images/environment/new_york_morning.png',
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) => const SizedBox(),
              ),
            ),
          ),

          SafeArea(
            child: Column(
              children: [
                // Top Navigation Bar
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      PixelButton(
                        text: '◀ BACK',
                        color: Colors.white12,
                        textColor: Colors.white,
                        fontSize: 10.5,
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        onPressed: () {
                          Navigator.of(context).pushReplacement(
                            MaterialPageRoute(
                              builder: (_) => const LoadingScreen(),
                            ),
                          );
                        },
                      ),
                      PixelContainer(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                        backgroundColor: const Color(0xFF1E293B),
                        borderColor: PixelColors.yellow,
                        borderWidth: 2,
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.gamepad, color: PixelColors.yellow, size: 14),
                            SizedBox(width: 6),
                            Text(
                              'SELECT GAME MODE',
                              style: TextStyle(
                                color: PixelColors.yellow,
                                fontSize: 11,
                                fontWeight: FontWeight.w900,
                                fontFamily: 'monospace',
                                letterSpacing: 1.0,
                              ),
                            ),
                          ],
                        ),
                      ),
                      InkWell(
                        onTap: () {
                          setState(() {
                            AudioManager.instance.toggleMute();
                          });
                        },
                        child: Container(
                          padding: const EdgeInsets.all(7),
                          decoration: BoxDecoration(
                            color: AudioManager.instance.isMuted ? Colors.grey.shade800 : const Color(0xFF1D3557),
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(color: Colors.white, width: 2),
                            boxShadow: const [
                              BoxShadow(color: Colors.black, offset: Offset(2, 2)),
                            ],
                          ),
                          child: Icon(
                            AudioManager.instance.isMuted ? Icons.volume_off : Icons.volume_up,
                            color: AudioManager.instance.isMuted ? Colors.white54 : Colors.yellowAccent,
                            size: 15,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // Main 2 Choices Layout
                Expanded(
                  child: Center(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 820),
                        child: LayoutBuilder(
                          builder: (context, constraints) {
                            final isWide = constraints.maxWidth > 580;

                            final currentPart = StoryProgressService.instance.currentPart;
                            final isPart5 = currentPart == 5;
                            final isPart4 = currentPart == 4;
                            final isPart3 = currentPart == 3;
                            final isPart2 = currentPart == 2;

                            final storyBadgeText = isPart5
                                ? 'PART 5: SURFACE SHOWDOWN'
                                : (isPart4
                                    ? 'PART 4: UNDERGROUND HARBOR'
                                    : (isPart3
                                        ? 'PART 3: HARBOR DOCKS'
                                        : (isPart2 ? 'PART 2: ROOFTOPS' : 'CHAPTER 1: THE VIPERS')));

                            final storyBadgeColor = isPart5
                                ? const Color(0xFFEC4899)
                                : (isPart4
                                    ? const Color(0xFFEF4444)
                                    : (isPart3
                                        ? const Color(0xFFF59E0B)
                                        : (isPart2 ? const Color(0xFF38BDF8) : PixelColors.yellow)));

                            final storyAccentColor = isPart5
                                ? const Color(0xFFEC4899)
                                : (isPart4
                                    ? const Color(0xFFEF4444)
                                    : (isPart3 ? const Color(0xFFF59E0B) : const Color(0xFF00F0FF)));

                            final storyCard = _buildModeCard(
                              context: context,
                              title: 'STORY MODE',
                              badgeText: storyBadgeText,
                              badgeColor: storyBadgeColor,
                              badgeTextColor: isPart5 || isPart4 ? Colors.white : Colors.black,
                              icon: Icons.menu_book,
                              accentColor: storyAccentColor,
                              description: isPart5
                                  ? '1v1 Final Surface Showdown! Face the flying Warlord Viper on the Manhattan Harbor pier before he escapes!'
                                  : (isPart4
                                      ? 'Infiltrate the 3-floor underground harbor facility! Climb catwalk ladders and defeat Viper Warlord and his guards!'
                                      : (isPart3
                                          ? 'The Viper Syndicate is smuggling munitions through the docks! Infiltrate Manhattan Harbor and neutralize the patrol!'
                                          : (isPart2
                                              ? 'Scale Manhattan skyscrapers under the moonlight, avoid marksman bullets, and pursue the fleeing Warlord!'
                                              : 'Stop The Vipers from constructing Vulture\'s catastrophic weapon. Infiltrate clandestine bases starting with the Abandoned Factory!'))),
                              features: isPart5
                                  ? [
                                      '• Chapter 5: Harbor Surface Showdown',
                                      '• 1v1 Final Boss Showdown with Flying Warlord',
                                      '• Sentry Reinforcements & Final Weapon Terminal',
                                    ]
                                  : (isPart4
                                      ? [
                                          '• Chapter 4: Underground Harbor Facility',
                                          '• 3-Floor Catwalk Platforms & Vertical Ladders',
                                          '• Boss Battle: Viper Warlord & 2 Big Minions',
                                        ]
                                      : (isPart3
                                          ? [
                                              '• Chapter 3: Manhattan Harbor Docks',
                                              '• Checkpoint: Cargo Cranes & Waterfront Piers',
                                              '• Armed Patrols & Cargo Ship Combat',
                                            ]
                                          : (isPart2
                                              ? [
                                                  '• Chapter 2: Moonlit Rooftop Cityscape',
                                                  '• Skyline Platforming & Rooftop Combat',
                                                  '• Marksman Minion & Warlord Pursuit',
                                                ]
                                              : [
                                                  '• Chapter 1: The Viper Syndicate',
                                                  '• Bank Heist Mystery & Device Map',
                                                  '• Scenario 1: The Abandoned Factory',
                                                ]))),
                              buttonText: isPart5
                                  ? 'CONTINUE (PART 5) ▶'
                                  : (isPart4
                                      ? 'CONTINUE (PART 4) ▶'
                                      : (isPart3
                                          ? 'CONTINUE (PART 3) ▶'
                                          : (isPart2 ? 'CONTINUE (PART 2) ▶' : 'PLAY STORY MODE ▶'))),
                              buttonColor: storyAccentColor,
                              buttonTextColor: isPart5 || isPart4 ? Colors.white : Colors.black,
                              onPressed: () => _launchPart(context, currentPart),
                              extraWidget: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Row(
                                    children: [
                                      for (int p = 1; p <= 5; p++) ...[
                                        Expanded(
                                          child: PixelButton(
                                            text: 'PART $p ▶',
                                            color: _getPartColor(p),
                                            textColor: p == 4 ? Colors.white : Colors.black,
                                            fontSize: 7.5,
                                            padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 1),
                                            onPressed: () => _launchPart(context, p),
                                          ),
                                        ),
                                        if (p < 5) const SizedBox(width: 3),
                                      ],
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  Row(
                                    children: [
                                      Expanded(
                                        flex: 5,
                                        child: PixelButton(
                                          text: 'CHOOSE PART (1, 2, OR 3) ❖',
                                          color: const Color(0xFF38BDF8),
                                          textColor: Colors.black,
                                          fontSize: 8.0,
                                          padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 2),
                                          onPressed: () => _showStoryOptionsDialog(context),
                                        ),
                                      ),
                                      const SizedBox(width: 4),
                                      Expanded(
                                        flex: 4,
                                        child: PixelButton(
                                          text: 'RESTART STORY ↺',
                                          color: const Color(0xFFEF4444),
                                          textColor: Colors.white,
                                          fontSize: 8.0,
                                          padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 2),
                                          onPressed: () async {
                                            AudioManager.instance.resumeBgmIfSuspended();
                                            await StoryProgressService.instance.resetStory();
                                            if (context.mounted) {
                                              Navigator.of(context).pushReplacement(
                                                MaterialPageRoute(
                                                  builder: (_) => const StoryIntroScreen(),
                                                ),
                                              );
                                            }
                                          },
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            );

                            final survivalCard = _buildModeCard(
                              context: context,
                              title: 'SURVIVAL MODE',
                              badgeText: '3 LEVELS AVAILABLE',
                              badgeColor: PixelColors.green,
                              badgeTextColor: Colors.black,
                              icon: Icons.shield,
                              accentColor: PixelColors.red,
                              description:
                                  'Battle relentless crime waves across Manhattan! Test your web reflexes, combat thugs, dodge cars, and aim for high scores.',
                              features: const [
                                '• Level 1: Sidewalk Patrol (Active)',
                                '• Level 2: Rooftop Showdown',
                                '• Level 3: Midtown Mayhem',
                              ],
                              buttonText: 'ENTER SURVIVAL ▶',
                              buttonColor: PixelColors.green,
                              buttonTextColor: Colors.black,
                              onPressed: () {
                                AudioManager.instance.resumeBgmIfSuspended();
                                Navigator.of(context).pushReplacement(
                                  MaterialPageRoute(
                                    builder: (_) => const SurvivalLevelScreen(),
                                  ),
                                );
                              },
                              extraWidget: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: PixelButton(
                                          text: 'LEVEL 1 ▶',
                                          color: PixelColors.green,
                                          textColor: Colors.black,
                                          fontSize: 7.5,
                                          padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 1),
                                          onPressed: () {
                                            AudioManager.instance.resumeBgmIfSuspended();
                                            Navigator.of(context).pushReplacement(
                                              MaterialPageRoute(builder: (_) => const SurvivalLevelScreen()),
                                            );
                                          },
                                        ),
                                      ),
                                      const SizedBox(width: 3),
                                      Expanded(
                                        child: PixelButton(
                                          text: 'LEVEL 2 🔒',
                                          color: Colors.white24,
                                          textColor: Colors.white54,
                                          fontSize: 7.5,
                                          padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 1),
                                          onPressed: () {
                                            AudioManager.instance.resumeBgmIfSuspended();
                                            Navigator.of(context).pushReplacement(
                                              MaterialPageRoute(builder: (_) => const SurvivalLevelScreen()),
                                            );
                                          },
                                        ),
                                      ),
                                      const SizedBox(width: 3),
                                      Expanded(
                                        child: PixelButton(
                                          text: 'LEVEL 3 🔒',
                                          color: Colors.white24,
                                          textColor: Colors.white54,
                                          fontSize: 7.5,
                                          padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 1),
                                          onPressed: () {
                                            AudioManager.instance.resumeBgmIfSuspended();
                                            Navigator.of(context).pushReplacement(
                                              MaterialPageRoute(builder: (_) => const SurvivalLevelScreen()),
                                            );
                                          },
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  Row(
                                    children: [
                                      Expanded(
                                        child: PixelButton(
                                          text: 'SELECT STAGES ❖',
                                          color: PixelColors.green,
                                          textColor: Colors.black,
                                          fontSize: 8.0,
                                          padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 2),
                                          onPressed: () {
                                            AudioManager.instance.resumeBgmIfSuspended();
                                            Navigator.of(context).pushReplacement(
                                              MaterialPageRoute(builder: (_) => const SurvivalLevelScreen()),
                                            );
                                          },
                                        ),
                                      ),
                                      const SizedBox(width: 4),
                                      Expanded(
                                        child: PixelButton(
                                          text: 'LEADERBOARD ★',
                                          color: const Color(0xFF1E293B),
                                          textColor: const Color(0xFF38BDF8),
                                          fontSize: 8.0,
                                          padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 2),
                                          onPressed: () {
                                            AudioManager.instance.resumeBgmIfSuspended();
                                            Navigator.of(context).pushReplacement(
                                              MaterialPageRoute(builder: (_) => const SurvivalLevelScreen()),
                                            );
                                          },
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            );

                            if (isWide) {
                              return Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(child: storyCard),
                                  const SizedBox(width: 14),
                                  Expanded(child: survivalCard),
                                ],
                              );
                            } else {
                              return Column(
                                children: [
                                  storyCard,
                                  const SizedBox(height: 12),
                                  survivalCard,
                                ],
                              );
                            }
                          },
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

  Widget _buildModeCard({
    required BuildContext context,
    required String title,
    required String badgeText,
    required Color badgeColor,
    Color badgeTextColor = Colors.white,
    required IconData icon,
    required Color accentColor,
    required String description,
    required List<String> features,
    required String buttonText,
    required Color buttonColor,
    Color buttonTextColor = Colors.white,
    required VoidCallback onPressed,
    Widget? extraWidget,
  }) {
    return PixelContainer(
      backgroundColor: const Color(0xFF161A2B),
      borderColor: accentColor,
      borderWidth: 2.0,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Icon(icon, color: accentColor, size: 20),
              PixelBadge(
                text: badgeText,
                color: badgeColor,
                textColor: badgeTextColor,
              ),
            ],
          ),
          const SizedBox(height: 5),
          Text(
            title,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 15,
              fontWeight: FontWeight.w900,
              fontFamily: 'monospace',
              letterSpacing: 1.1,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            description,
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 9.5,
              fontFamily: 'monospace',
              height: 1.25,
            ),
          ),
          const SizedBox(height: 5),
          ...features.map(
            (f) => Padding(
              padding: const EdgeInsets.only(bottom: 2),
              child: Text(
                f,
                style: TextStyle(
                  color: accentColor,
                  fontSize: 8.5,
                  fontWeight: FontWeight.bold,
                  fontFamily: 'monospace',
                ),
              ),
            ),
          ),
          const SizedBox(height: 6),
          PixelButton(
            text: buttonText,
            color: buttonColor,
            textColor: buttonTextColor,
            isFullWidth: true,
            fontSize: 10.5,
            padding: const EdgeInsets.symmetric(vertical: 5),
            onPressed: onPressed,
          ),
          if (extraWidget != null) ...[
            const SizedBox(height: 4),
            extraWidget,
          ],
        ],
      ),
    );
  }
}
