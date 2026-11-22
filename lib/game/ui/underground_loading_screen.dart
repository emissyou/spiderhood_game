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
      backgroundColor: const Color(0xFF030712),
      body: Stack(
        children: [
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: PixelContainer(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 22),
                backgroundColor: const Color(0xFF0F172A),
                borderColor: const Color(0xFF38BDF8),
                borderWidth: 2.5,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Chapter Badge
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: const Color(0xFFEF4444).withValues(alpha: 0.20),
                        borderRadius: BorderRadius.circular(4),
                        border: Border.all(color: const Color(0xFFEF4444), width: 1.2),
                      ),
                      child: const Text(
                        'STORY MODE • CHAPTER 4',
                        style: TextStyle(
                          color: Color(0xFFEF4444),
                          fontSize: 11,
                          fontWeight: FontWeight.w900,
                          fontFamily: 'monospace',
                          letterSpacing: 1.5,
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),

                    // Title
                    const Text(
                      'UNDERGROUND FACILITY',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                        fontFamily: 'monospace',
                        letterSpacing: 1.2,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'BOSS SHOWDOWN: VIPER WARLORD',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Color(0xFFFACC15),
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        fontFamily: 'monospace',
                      ),
                    ),
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: const Color(0xFF0284C7).withValues(alpha: 0.20),
                        borderRadius: BorderRadius.circular(4),
                        border: Border.all(color: const Color(0xFF38BDF8), width: 1.0),
                      ),
                      child: const Text(
                        'MISSION: DEFEAT ALL ENEMIES AND PROCEED INTO DEEPER FLOOR',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Color(0xFF38BDF8),
                          fontSize: 9,
                          fontWeight: FontWeight.w900,
                          fontFamily: 'monospace',
                          letterSpacing: 0.6,
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),

                    // Progress Bar
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: _progress.clamp(0.0, 1.0),
                        minHeight: 12,
                        backgroundColor: Colors.black45,
                        valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFF38BDF8)),
                      ),
                    ),
                    const SizedBox(height: 10),

                    // Percentage
                    Text(
                      '$pct%',
                      style: const TextStyle(
                        color: Color(0xFF38BDF8),
                        fontSize: 14,
                        fontWeight: FontWeight.w900,
                        fontFamily: 'monospace',
                      ),
                    ),
                    const SizedBox(height: 8),

                    // Status Text
                    Text(
                      _statusText,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 9,
                        fontFamily: 'monospace',
                        height: 1.3,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
