import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';

/// Animated retro comic book background that dynamically flips through
/// dramatic story photos with 3D perspective page-turning physics,
/// spine shadow gradients, halftone comic ambience, and cinematic vignette.
class ComicBookFlipBackground extends StatefulWidget {
  const ComicBookFlipBackground({super.key});

  @override
  State<ComicBookFlipBackground> createState() => _ComicBookFlipBackgroundState();
}

class _ComicBookFlipBackgroundState extends State<ComicBookFlipBackground>
    with SingleTickerProviderStateMixin {
  static const List<String> storyPages = [
    'assets/images/story/part_1/starting_scenario/1.png',
    'assets/images/story/part_1/1.png',
    'assets/images/story/part_2/part_2.1/1.png',
    'assets/images/story/part_2/part_2.2/2.png',
    'assets/images/story/part_3/1.png',
    'assets/images/story/part_4/1.png',
    'assets/images/story/part_5/2.png',
    'assets/images/story/part_6/1.png',
    'assets/images/story/part_7/1.png',
    'assets/images/story/part_8/1.png',
  ];

  late final AnimationController _flipController;
  int _currentIdx = 0;
  int _nextIdx = 1;
  Timer? _pageFlipTimer;

  @override
  void initState() {
    super.initState();
    _flipController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    );

    _flipController.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        setState(() {
          _currentIdx = _nextIdx;
          _nextIdx = (_currentIdx + 1) % storyPages.length;
        });
        _flipController.reset();
      }
    });

    // Flip page every 3.5 seconds
    _pageFlipTimer = Timer.periodic(const Duration(milliseconds: 3500), (_) {
      if (!mounted) return;
      if (!_flipController.isAnimating) {
        _flipController.forward(from: 0.0);
      }
    });
  }

  @override
  void dispose() {
    _pageFlipTimer?.cancel();
    _flipController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final currentImage = storyPages[_currentIdx];
    final nextImage = storyPages[_nextIdx];

    return Stack(
      children: [
        // 1. Base dark background
        Positioned.fill(
          child: Container(color: const Color(0xFF080B14)),
        ),

        // 2. Incoming Next Page (Underneath)
        Positioned.fill(
          child: Opacity(
            opacity: 0.38,
            child: Image.asset(
              nextImage,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) => const SizedBox(),
            ),
          ),
        ),

        // 3. Flipping Current Page with 3D Perspective Rotation
        AnimatedBuilder(
          animation: _flipController,
          builder: (context, child) {
            final t = _flipController.value;
            // 3D curl rotation angle from 0 to -pi/2
            final angle = -t * (math.pi * 0.58);
            final pageOpacity = (1.0 - t * 0.75).clamp(0.0, 1.0);

            return Positioned.fill(
              child: Transform(
                alignment: Alignment.centerLeft,
                transform: Matrix4.identity()
                  ..setEntry(3, 2, 0.0008) // Perspective depth
                  ..rotateY(angle),
                child: Opacity(
                  opacity: pageOpacity * 0.42,
                  child: Image.asset(
                    currentImage,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) => const SizedBox(),
                  ),
                ),
              ),
            );
          },
        ),

        // 4. Center Book Spine Shadow & Fold
        Positioned.fill(
          child: Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  Colors.black.withValues(alpha: 0.45),
                  Colors.transparent,
                  Colors.black.withValues(alpha: 0.25),
                  Colors.transparent,
                  Colors.black.withValues(alpha: 0.45),
                ],
                stops: const [0.0, 0.25, 0.50, 0.75, 1.0],
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
              ),
            ),
          ),
        ),

        // 5. Retro Comic Halftone / Dot Texture Overlay
        Positioned.fill(
          child: CustomPaint(
            painter: _ComicHalftoneOverlayPainter(),
          ),
        ),

        // 6. Cinematic Vignette (Focus on center title & button)
        Positioned.fill(
          child: Container(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: Alignment.center,
                radius: 1.15,
                colors: [
                  Colors.transparent,
                  Colors.black.withValues(alpha: 0.65),
                  Colors.black.withValues(alpha: 0.92),
                ],
                stops: const [0.35, 0.75, 1.0],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Subtle procedural halftone dot pattern for authentic comic book print styling.
class _ComicHalftoneOverlayPainter extends CustomPainter {
  static final Paint _dotPaint = Paint()
    ..color = Colors.white.withValues(alpha: 0.025)
    ..style = PaintingStyle.fill;

  @override
  void paint(Canvas canvas, Size size) {
    const spacing = 16.0;
    const radius = 1.2;
    for (double y = 0; y < size.height; y += spacing) {
      final offsetX = (y ~/ spacing) % 2 == 0 ? 0.0 : spacing * 0.5;
      for (double x = offsetX; x < size.width; x += spacing) {
        canvas.drawCircle(Offset(x, y), radius, _dotPaint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
