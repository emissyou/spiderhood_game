import 'package:flutter/material.dart';

/// Standard retro touch controls for Spideyhood matching the controller layout:
/// - Left side: [◀] and [▶] black circular buttons for horizontal movement.
/// - Right side: Diamond layout with Jump [▲] (top), Drop [▼] (bottom),
///   Punch frame (left), Kick frame (right), and Skill frame / badge (lower-left diagonal).

enum ArrowDirection { up, down, left, right }

/// Draws a crisp, mathematically-centered solid triangle arrow.
class TriangleArrowPainter extends CustomPainter {
  final Color color;
  final ArrowDirection direction;

  const TriangleArrowPainter({
    this.color = Colors.white,
    required this.direction,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;

    final path = Path();
    final double cx = size.width / 2;
    final double cy = size.height / 2;

    switch (direction) {
      case ArrowDirection.up:
        path.moveTo(cx, cy - 10);
        path.lineTo(cx - 10, cy + 8);
        path.lineTo(cx + 10, cy + 8);
        break;
      case ArrowDirection.down:
        path.moveTo(cx, cy + 10);
        path.lineTo(cx - 10, cy - 8);
        path.lineTo(cx + 10, cy - 8);
        break;
      case ArrowDirection.left:
        path.moveTo(cx - 10, cy);
        path.lineTo(cx + 8, cy - 10);
        path.lineTo(cx + 8, cy + 10);
        break;
      case ArrowDirection.right:
        path.moveTo(cx + 10, cy);
        path.lineTo(cx - 8, cy - 10);
        path.lineTo(cx - 8, cy + 10);
        break;
    }
    path.close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant TriangleArrowPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.direction != direction;
}

/// Solid black circular button with centered white arrow triangle.
class BlackCircleArrowButton extends StatefulWidget {
  final ArrowDirection direction;
  final double size;
  final VoidCallback? onTapDown;
  final VoidCallback? onTapUp;
  final VoidCallback? onTap;

  const BlackCircleArrowButton({
    super.key,
    required this.direction,
    this.size = 52.0,
    this.onTapDown,
    this.onTapUp,
    this.onTap,
  });

  @override
  State<BlackCircleArrowButton> createState() => _BlackCircleArrowButtonState();
}

class _BlackCircleArrowButtonState extends State<BlackCircleArrowButton> {
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) {
        setState(() => _isPressed = true);
        widget.onTapDown?.call();
        widget.onTap?.call();
      },
      onTapUp: (_) {
        setState(() => _isPressed = false);
        widget.onTapUp?.call();
      },
      onTapCancel: () {
        setState(() => _isPressed = false);
        widget.onTapUp?.call();
      },
      child: AnimatedScale(
        scale: _isPressed ? 0.92 : 1.0,
        duration: const Duration(milliseconds: 80),
        curve: Curves.easeOutCubic,
        child: Container(
          width: widget.size,
          height: widget.size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Colors.black,
            border: Border.all(
              color: _isPressed ? const Color(0xFF38BDF8) : Colors.white38,
              width: 2.0,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black54,
                blurRadius: _isPressed ? 2 : 4,
                offset: _isPressed ? const Offset(1, 1) : const Offset(2, 2),
              ),
            ],
          ),
          child: CustomPaint(
            size: Size(widget.size, widget.size),
            painter: TriangleArrowPainter(
              color: _isPressed ? const Color(0xFF38BDF8) : Colors.white,
              direction: widget.direction,
            ),
          ),
        ),
      ),
    );
  }
}

/// Grey circular action button displaying Spidey's action animation frame.
class FrameActionButton extends StatefulWidget {
  final String imagePath;
  final double size;
  final VoidCallback? onTap;
  final Color backgroundColor;
  final Color borderColor;
  final double opacity;

  const FrameActionButton({
    super.key,
    required this.imagePath,
    this.size = 52.0,
    this.onTap,
    this.backgroundColor = const Color(0xFFD1D5DB), // Light grey
    this.borderColor = Colors.white,
    this.opacity = 1.0,
  });

  @override
  State<FrameActionButton> createState() => _FrameActionButtonState();
}

class _FrameActionButtonState extends State<FrameActionButton> {
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => setState(() => _isPressed = true),
      onTapUp: (_) {
        setState(() => _isPressed = false);
        widget.onTap?.call();
      },
      onTapCancel: () => setState(() => _isPressed = false),
      child: Opacity(
        opacity: widget.opacity,
        child: AnimatedScale(
          scale: _isPressed ? 0.92 : 1.0,
          duration: const Duration(milliseconds: 80),
          curve: Curves.easeOutCubic,
          child: Container(
            width: widget.size,
            height: widget.size,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: _isPressed ? const Color(0xFFE2E8F0) : widget.backgroundColor,
              border: Border.all(
                color: _isPressed ? const Color(0xFF00E5FF) : widget.borderColor,
                width: 2.2,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black45,
                  blurRadius: _isPressed ? 2 : 4,
                  offset: _isPressed ? const Offset(1, 1) : const Offset(2, 2),
                ),
              ],
            ),
            child: Padding(
              padding: const EdgeInsets.all(4.0),
              child: ClipOval(
                child: Image.asset(
                  widget.imagePath,
                  fit: BoxFit.contain,
                  errorBuilder: (context, error, stackTrace) => const SizedBox(),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Bottom-Left Movement Controls: [◀] and [▶]
class GameMovementControls extends StatelessWidget {
  final VoidCallback onLeftDown;
  final VoidCallback onLeftUp;
  final VoidCallback onRightDown;
  final VoidCallback onRightUp;
  final double buttonSize;
  final double spacing;

  const GameMovementControls({
    super.key,
    required this.onLeftDown,
    required this.onLeftUp,
    required this.onRightDown,
    required this.onRightUp,
    this.buttonSize = 52.0,
    this.spacing = 14.0,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        BlackCircleArrowButton(
          direction: ArrowDirection.left,
          size: buttonSize,
          onTapDown: onLeftDown,
          onTapUp: onLeftUp,
        ),
        SizedBox(width: spacing),
        BlackCircleArrowButton(
          direction: ArrowDirection.right,
          size: buttonSize,
          onTapDown: onRightDown,
          onTapUp: onRightUp,
        ),
      ],
    );
  }
}

/// Bottom-Right Diamond Action Controls:
/// Top: Jump [▲]
/// Bottom: Drop [▼]
/// Left: Punch (Spidey punch frame)
/// Right: Kick (Spidey kick frame)
/// Lower-Left Diagonal: Skill (Spidey skill frame + 'Skil' badge)
class GameActionControls extends StatelessWidget {
  final VoidCallback onJump;
  final VoidCallback onDown;
  final VoidCallback onPunch;
  final VoidCallback onKick;
  final VoidCallback? onSkill;
  final double skillCooldown;
  final double webFluid;
  final bool isSkillAlert;

  const GameActionControls({
    super.key,
    required this.onJump,
    required this.onDown,
    required this.onPunch,
    required this.onKick,
    this.onSkill,
    this.skillCooldown = 0.0,
    this.webFluid = 10.0,
    this.isSkillAlert = false,
  });

  @override
  Widget build(BuildContext context) {
    final bool isSkillDisabled = skillCooldown > 0.0 || webFluid < 1.0;
    const double uniformSize = 52.0;

    return SizedBox(
      width: 224,
      height: 168,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          // 1. Top: Jump [▲]
          Positioned(
            top: 0,
            left: 108,
            child: BlackCircleArrowButton(
              direction: ArrowDirection.up,
              size: uniformSize,
              onTap: onJump,
            ),
          ),

          // 2. Bottom: Down / Drop [▼]
          Positioned(
            bottom: 0,
            left: 108,
            child: BlackCircleArrowButton(
              direction: ArrowDirection.down,
              size: uniformSize,
              onTap: onDown,
            ),
          ),

          // 3. Left: Punch Frame
          Positioned(
            top: 58,
            left: 50,
            child: FrameActionButton(
              imagePath: 'assets/images/player/attack/punch/1.png',
              size: uniformSize,
              onTap: onPunch,
            ),
          ),

          // 4. Right: Kick Frame
          Positioned(
            top: 58,
            left: 166,
            child: FrameActionButton(
              imagePath: 'assets/images/player/attack/kick/1.png',
              size: uniformSize,
              onTap: onKick,
            ),
          ),

          // 5. Lower-Left Diagonal: Skill Button (uniform 52x52 matching all buttons!)
          Positioned(
            bottom: 4,
            left: 0,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: isSkillDisabled ? null : onSkill,
              child: Opacity(
                opacity: isSkillDisabled ? 0.45 : 1.0,
                child: Container(
                  width: uniformSize,
                  height: uniformSize,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: isSkillAlert
                        ? const Color(0xFFFBBF24)
                        : const Color(0xFFD1D5DB),
                    border: Border.all(
                      color: isSkillAlert ? const Color(0xFFE11D48) : Colors.white,
                      width: isSkillAlert ? 2.5 : 2.0,
                    ),
                    boxShadow: const [
                      BoxShadow(
                        color: Colors.black45,
                        blurRadius: 4,
                        offset: Offset(2, 2),
                      ),
                    ],
                  ),
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Padding(
                        padding: const EdgeInsets.all(4.0),
                        child: ClipOval(
                          child: Image.asset(
                            'assets/images/player/attack/skill_1/1.png',
                            fit: BoxFit.contain,
                            errorBuilder: (context, error, stackTrace) => const SizedBox(),
                          ),
                        ),
                      ),
                      Positioned(
                        bottom: 3,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.78),
                            borderRadius: BorderRadius.circular(3),
                          ),
                          child: Text(
                            isSkillAlert
                                ? 'TAP!'
                                : (skillCooldown > 0.0
                                    ? '${skillCooldown.toStringAsFixed(1)}s'
                                    : (webFluid < 1.0 ? 'EMPTY' : 'Skil')),
                            style: TextStyle(
                              color: isSkillAlert ? const Color(0xFFFBBF24) : Colors.white,
                              fontSize: 7.5,
                              fontWeight: FontWeight.w900,
                              fontFamily: 'monospace',
                            ),
                          ),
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
