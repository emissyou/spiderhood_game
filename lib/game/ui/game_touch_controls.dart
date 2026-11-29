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
class BlackCircleArrowButton extends StatelessWidget {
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
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) {
        onTapDown?.call();
        onTap?.call();
      },
      onTapUp: (_) => onTapUp?.call(),
      onTapCancel: () => onTapUp?.call(),
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Colors.black,
          border: Border.all(color: Colors.white38, width: 2.0),
          boxShadow: const [
            BoxShadow(
              color: Colors.black54,
              blurRadius: 4,
              offset: Offset(2, 2),
            ),
          ],
        ),
        child: CustomPaint(
          size: Size(size, size),
          painter: TriangleArrowPainter(
            color: Colors.white,
            direction: direction,
          ),
        ),
      ),
    );
  }
}

/// Grey circular action button displaying Spidey's action animation frame.
class FrameActionButton extends StatelessWidget {
  final String imagePath;
  final double size;
  final VoidCallback? onTap;
  final Color backgroundColor;
  final Color borderColor;
  final double opacity;

  const FrameActionButton({
    super.key,
    required this.imagePath,
    this.size = 50.0,
    this.onTap,
    this.backgroundColor = const Color(0xFFD1D5DB), // Light grey
    this.borderColor = Colors.white,
    this.opacity = 1.0,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Opacity(
        opacity: opacity,
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: backgroundColor,
            border: Border.all(color: borderColor, width: 2.0),
            boxShadow: const [
              BoxShadow(
                color: Colors.black45,
                blurRadius: 4,
                offset: Offset(2, 2),
              ),
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.all(4.0),
            child: ClipOval(
              child: Image.asset(
                imagePath,
                fit: BoxFit.contain,
                errorBuilder: (context, error, stackTrace) => const SizedBox(),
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

    return SizedBox(
      width: 216,
      height: 165,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          // 1. Top: Jump [▲]
          Positioned(
            top: 0,
            left: 106,
            child: BlackCircleArrowButton(
              direction: ArrowDirection.up,
              size: 52,
              onTap: onJump,
            ),
          ),

          // 2. Bottom: Down / Drop [▼]
          Positioned(
            bottom: 0,
            left: 106,
            child: BlackCircleArrowButton(
              direction: ArrowDirection.down,
              size: 52,
              onTap: onDown,
            ),
          ),

          // 3. Left: Punch Frame
          Positioned(
            top: 55,
            left: 52,
            child: FrameActionButton(
              imagePath: 'assets/images/player/attack/punch/1.png',
              size: 50,
              onTap: onPunch,
            ),
          ),

          // 4. Right: Kick Frame
          Positioned(
            top: 55,
            left: 162,
            child: FrameActionButton(
              imagePath: 'assets/images/player/attack/kick/1.png',
              size: 50,
              onTap: onKick,
            ),
          ),

          // 5. Lower-Left Diagonal: Skill Button ('Skil' badge + player skill frame)
          Positioned(
            bottom: 8,
            left: 0,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: isSkillDisabled ? null : onSkill,
              child: Opacity(
                opacity: isSkillDisabled ? 0.45 : 1.0,
                child: Container(
                  width: 44,
                  height: 44,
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
                        bottom: 2,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 0.5),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.75),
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
                              fontSize: 7.0,
                              fontWeight: FontWeight.bold,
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
