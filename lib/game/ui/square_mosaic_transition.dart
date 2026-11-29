import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:spideyhood/game/ui/pixel_widgets.dart';

/// Full-screen retro arcade transition where a mosaic grid of squares fly/scale together
/// to completely cover the screen, switch the battleground, and then expand apart!
class SquareMosaicTransitionOverlay extends StatefulWidget {
  final bool isVisible;
  final int clearedWave;
  final int nextWave;
  final String nextMapName;
  final VoidCallback onMidpoint;
  final VoidCallback onFinished;

  const SquareMosaicTransitionOverlay({
    super.key,
    required this.isVisible,
    required this.clearedWave,
    required this.nextWave,
    required this.nextMapName,
    required this.onMidpoint,
    required this.onFinished,
  });

  @override
  State<SquareMosaicTransitionOverlay> createState() => _SquareMosaicTransitionOverlayState();
}

class _SquareMosaicTransitionOverlayState extends State<SquareMosaicTransitionOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  bool _midpointTriggered = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    );

    _controller.addListener(() {
      if (_controller.value >= 0.50 && !_midpointTriggered) {
        _midpointTriggered = true;
        widget.onMidpoint();
      }
    });

    _controller.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        widget.onFinished();
      }
    });

    if (widget.isVisible) {
      _controller.forward(from: 0.0);
    }
  }

  @override
  void didUpdateWidget(covariant SquareMosaicTransitionOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isVisible && !oldWidget.isVisible) {
      _midpointTriggered = false;
      _controller.forward(from: 0.0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.isVisible && !_controller.isAnimating) {
      return const SizedBox.shrink();
    }

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final animVal = _controller.value;
        // Phase 1: Inward (0.0 -> 0.45)
        // Hold/Message: (0.45 -> 0.58)
        // Phase 2: Outward (0.58 -> 1.0)

        double squareProgress;
        if (animVal < 0.45) {
          squareProgress = (animVal / 0.45).clamp(0.0, 1.0);
        } else if (animVal <= 0.58) {
          squareProgress = 1.0;
        } else {
          squareProgress = (1.0 - ((animVal - 0.58) / 0.42)).clamp(0.0, 1.0);
        }

        final showCenterBanner = animVal >= 0.35 && animVal <= 0.70;
        final bannerOpacity = (animVal < 0.45
                ? (animVal - 0.35) / 0.10
                : (animVal > 0.60 ? (0.70 - animVal) / 0.10 : 1.0))
            .clamp(0.0, 1.0);

        return Stack(
          children: [
            // Custom Painter rendering the mosaic of squares converging together
            Positioned.fill(
              child: CustomPaint(
                painter: _SquareMosaicPainter(
                  progress: squareProgress,
                  isClosing: animVal < 0.50,
                ),
              ),
            ),

            // Center Banner during midpoint
            if (showCenterBanner)
              Positioned.fill(
                child: Opacity(
                  opacity: bannerOpacity,
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 420),
                      child: PixelContainer(
                        backgroundColor: const Color(0xFF0B0F19),
                        borderColor: const Color(0xFF00E5FF),
                        borderWidth: 3.5,
                        elevation: 8.0,
                        padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 20),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.stars, color: Color(0xFFFACC15), size: 24),
                                const SizedBox(width: 8),
                                Text(
                                  'WAVE ${widget.clearedWave} CLEARED!',
                                  style: const TextStyle(
                                    color: Color(0xFFFACC15),
                                    fontSize: 18,
                                    fontWeight: FontWeight.w900,
                                    fontFamily: 'monospace',
                                    letterSpacing: 2.0,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Container(
                              height: 2,
                              color: const Color(0xFF00E5FF).withValues(alpha: 0.6),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              'TRANSITIONING TO\n${widget.nextMapName.toUpperCase()}',
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                                fontFamily: 'monospace',
                                height: 1.4,
                                letterSpacing: 1.0,
                              ),
                            ),
                            const SizedBox(height: 14),
                            Text(
                              'GET READY FOR WAVE ${widget.nextWave}!',
                              style: const TextStyle(
                                color: Color(0xFF38BDF8),
                                fontSize: 12,
                                fontWeight: FontWeight.w900,
                                fontFamily: 'monospace',
                                letterSpacing: 1.5,
                              ),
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
      },
    );
  }
}

class _SquareMosaicPainter extends CustomPainter {
  final double progress; // 0.0 -> 1.0
  final bool isClosing;

  _SquareMosaicPainter({
    required this.progress,
    required this.isClosing,
  });

  static final Paint _tileFillPaint = Paint()..style = PaintingStyle.fill;
  static final Paint _tileBorderPaint = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 2.0;

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0.0) return;

    // Grid size: ~14 cols x 8 rows
    const cols = 14;
    const rows = 8;
    final tileW = size.width / cols;
    final tileH = size.height / rows;
    final centerTileX = (cols - 1) / 2.0;
    final centerTileY = (rows - 1) / 2.0;
    final maxDist = math.sqrt(centerTileX * centerTileX + centerTileY * centerTileY);

    for (int r = 0; r < rows; r++) {
      for (int c = 0; c < cols; c++) {
        final dx = c - centerTileX;
        final dy = r - centerTileY;
        final dist = math.sqrt(dx * dx + dy * dy);
        final normDist = (dist / maxDist).clamp(0.0, 1.0);

        // Staggered timing: Outer tiles start coming together first, closing towards center!
        final tileProgress = isClosing
            ? ((progress * 1.5) - (normDist * 0.5)).clamp(0.0, 1.0)
            : ((progress * 1.5) - ((1.0 - normDist) * 0.5)).clamp(0.0, 1.0);

        if (tileProgress <= 0.0) continue;

        // Tile center
        final cx = (c + 0.5) * tileW;
        final cy = (r + 0.5) * tileH;

        // When coming together, squares slide inward from outside and scale up
        final scale = Curves.easeOutBack.transform(tileProgress.clamp(0.0, 1.0));
        final curW = tileW * scale * 1.04; // slight overlap so no seams
        final curH = tileH * scale * 1.04;

        final tileRect = Rect.fromCenter(
          center: Offset(cx, cy),
          width: curW,
          height: curH,
        );

        // Color variation for digital arcade mosaic feel
        final isEvenTile = (c + r) % 2 == 0;
        final baseColor = isEvenTile ? const Color(0xFF0F172A) : const Color(0xFF080D1A);
        _tileFillPaint.color = baseColor;
        canvas.drawRect(tileRect, _tileFillPaint);

        // Neon cyber border
        _tileBorderPaint.color = const Color(0xFF00E5FF).withValues(alpha: 0.45 * tileProgress);
        canvas.drawRect(tileRect, _tileBorderPaint);

        // Subtle center pixel dot
        if (tileProgress > 0.8) {
          canvas.drawCircle(
            Offset(cx, cy),
            2.0,
            Paint()..color = const Color(0xFF38BDF8).withValues(alpha: 0.6),
          );
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant _SquareMosaicPainter oldDelegate) {
    return oldDelegate.progress != progress || oldDelegate.isClosing != isClosing;
  }
}
