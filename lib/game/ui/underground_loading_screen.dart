import 'dart:async';
import 'package:flame/flame.dart';
import 'package:flutter/material.dart';
import 'package:spideyhood/game/services/audio_manager.dart';
import 'package:spideyhood/game/ui/pixel_widgets.dart';
import 'package:spideyhood/game/ui/underground_harbor_screen.dart';

/// Preloads the Underground Harbor environment assets and transitions to Part 4.
class UndergroundLoadingScreen extends StatefulWidget {
  const UndergroundLoadingScreen({super.key});

  @override
  State<UndergroundLoadingScreen> createState() => _UndergroundLoadingScreenState();
}

class _UndergroundLoadingScreenState extends State<UndergroundLoadingScreen> {
  double _progress = 0.0;
  Timer? _progressTimer;
  String _statusText = 'INFILTRATING UNDERGROUND HARBOR FACILITY...';
  bool _assetsLoaded = false;
  bool _hasNavigated = false;

  final List<String> _loadingSteps = [
    'BREACHING WAREHOUSE B7 VENTILATION DUCTS...',
    'PRELOADING UNDERGROUND HARBOR FACILITY MAP...',
    'SCANNING 3-FLOOR PATROLS & CATWALK LADDERS...',
    'LOCATING VIPER WARLORD & HEAVY ENFORCERS ON FLOOR 1...',
    'FACILITY SYSTEMS OVERRIDDEN! COMMENCING SHOWDOWN...',
  ];

  @override
  void initState() {
    super.initState();
    _startPreloading();
    _startProgressAnimation();
  }

  Future<void> _startPreloading() async {
    try {
      await Future.wait([
        Flame.images.load('environment/underground_harbor.png'),
        Flame.images.load('player/swing/1.png'),
        Flame.images.load('player/swing/2.png'),
        Flame.images.load('player/attack/punch/1.png'),
        Flame.images.load('player/attack/punch/2.png'),
        Flame.images.load('player/attack/kick/1.png'),
        Flame.images.load('player/attack/kick/2.png'),
        Flame.images.load('player/attack/skill_1/1.png'),
        Flame.images.load('enemies/big_minion/idle/1.png'),
        Flame.images.load('enemies/big_minion/walk/1.png'),
        Flame.images.load('enemies/big_minion/punch/1.png'),
        Flame.images.load('enemies/big_minion/skill/1.png'),
        Flame.images.load('missle_weapon/1.png'),
        Flame.images.load('missle_weapon/destroyed.png'),
      ]);
    } catch (_) {}

    if (mounted) {
      setState(() {
        _assetsLoaded = true;
      });
      _checkCompletion();
    }
  }

  void _startProgressAnimation() {
    _progressTimer = Timer.periodic(const Duration(milliseconds: 25), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }

      setState(() {
        _progress += 0.022;

        final stepIdx = ((_progress * _loadingSteps.length).floor()).clamp(0, _loadingSteps.length - 1);
        _statusText = _loadingSteps[stepIdx];

        if (_progress >= 1.0) {
          _progress = 1.0;
          timer.cancel();
          _checkCompletion();
        }
      });
    });
  }

  void _checkCompletion() {
    if (_progress >= 1.0 && _assetsLoaded && !_hasNavigated && mounted) {
      _hasNavigated = true;
      AudioManager.instance.resumeBgmIfSuspended();
      Navigator.of(context).pushReplacement(
        PageRouteBuilder(
          pageBuilder: (context, animation, secondaryAnimation) => const UndergroundHarborScreen(),
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            return FadeTransition(opacity: animation, child: child);
          },
          transitionDuration: const Duration(milliseconds: 400),
        ),
      );
    }
  }

  @override
  void dispose() {
    _progressTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final pct = (_progress * 100).toInt().clamp(0, 100);

    return Scaffold(
      backgroundColor: const Color(0xFF070F1E),
      body: Stack(
        children: [
          // Background ambient art
          Positioned.fill(
            child: Opacity(
              opacity: 0.16,
              child: Image.asset(
                'assets/images/environment/underground_harbor.png',
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) => const SizedBox(),
              ),
            ),
          ),

          // Vignette gradient
          Positioned.fill(
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Colors.black.withValues(alpha: 0.70),
                    Colors.transparent,
                    Colors.black.withValues(alpha: 0.85),
                  ],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
              ),
            ),
          ),

          // Main Center Content
          SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 480),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      // Chapter Badge
                      PixelContainer(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                        backgroundColor: const Color(0xFF0F172A),
                        borderColor: const Color(0xFFEF4444),
                        borderWidth: 2,
                        child: const Text(
                          'STORY MODE • CHAPTER 4',
                          style: TextStyle(
                            color: Color(0xFFEF4444),
                            fontSize: 12,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 1.5,
                            fontFamily: 'monospace',
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Map Name Title
                      const Text(
                        'UNDERGROUND HARBOR\nFACILITY',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 26,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 2.0,
                          height: 1.2,
                          shadows: [
                            Shadow(color: Color(0xFFEF4444), offset: Offset(2, 2), blurRadius: 8),
                          ],
                        ),
                      ),
                      const SizedBox(height: 8),

                      const Text(
                        '★ BOSS SHOWDOWN: VIPER WARLORD ★',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Color(0xFFFACC15),
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          fontFamily: 'monospace',
                          letterSpacing: 1.0,
                        ),
                      ),
                      const SizedBox(height: 24),

                      // Loading Progress Bar
                      PixelProgressBar(
                        progress: _progress,
                        fillColor: const Color(0xFF38BDF8),
                        totalSegments: 20,
                        height: 16,
                      ),
                      const SizedBox(height: 12),

                      // Status & Percentage Row
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'STATUS: INFILTRATING...',
                            style: TextStyle(
                              color: Colors.white54,
                              fontSize: 11,
                              fontFamily: 'monospace',
                            ),
                          ),
                          Text(
                            '$pct%',
                            style: const TextStyle(
                              color: Color(0xFF38BDF8),
                              fontSize: 13,
                              fontWeight: FontWeight.w900,
                              fontFamily: 'monospace',
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),

                      // Step details ticker
                      Text(
                        _statusText,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: PixelColors.yellow,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          fontFamily: 'monospace',
                          letterSpacing: 0.8,
                        ),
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
