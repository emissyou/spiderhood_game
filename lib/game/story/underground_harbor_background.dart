import 'package:flame/components.dart';
import 'package:flame/flame.dart';
import 'package:flutter/material.dart';

/// Renders the Underground Harbor Facility environment (2172 x 724).
/// Completely clean presentation with NO dark vignettes or black gradient overlaps,
/// ensuring the map background is 100% visible and bright.
class UndergroundHarborBackground extends PositionComponent {
  static const double mapWidth = 2172.0;
  static const double mapHeight = 724.0;

  Sprite? _bgSprite;
  static const Rect _boundsRect = Rect.fromLTWH(0, 0, mapWidth, mapHeight);
  static final Paint _fallbackPaint = Paint()..color = const Color(0xFF1E293B);

  UndergroundHarborBackground({int priority = -10})
      : super(
          position: Vector2.zero(),
          size: Vector2(mapWidth, mapHeight),
          priority: priority,
        );

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    try {
      if (Flame.images.containsKey('environment/underground_harbor.png')) {
        final img = Flame.images.fromCache('environment/underground_harbor.png');
        _bgSprite = Sprite(img);
      } else {
        _bgSprite = await Sprite.load('environment/underground_harbor.png');
      }
    } catch (_) {}
  }

  @override
  void render(Canvas canvas) {
    super.render(canvas);
    if (_bgSprite != null) {
      _bgSprite!.render(
        canvas,
        position: Vector2.zero(),
        size: Vector2(mapWidth, mapHeight),
      );
    } else {
      // Clean fallback if asset still loading
      canvas.drawRect(_boundsRect, _fallbackPaint);
    }
    // Note: No dark vignette or black overlay here so the map remains crystal clear!
  }
}
