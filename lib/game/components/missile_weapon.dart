import 'dart:math' as math;
import 'package:flame/collisions.dart';
import 'package:flame/components.dart';
import 'package:flutter/material.dart';

import 'package:spideyhood/game/components/damage_number.dart';
import 'package:spideyhood/game/components/hex_shield_renderer.dart';
import 'package:spideyhood/game/services/audio_manager.dart';

/// Syndicate Missile Weapon stationed on Floor 1 (Right Side) of the Underground Harbor.
/// Features animated weapon cycle (1..3.png), health bar, and destroyed state (destroyed.png).
class MissileWeapon extends PositionComponent with CollisionCallbacks, HasGameReference {
  static const int maxHp = 1000;
  int health = maxHp;
  bool isDestroyed = false;
  bool isImmune = false;

  final VoidCallback? onDestroyed;
  final Function(int remainingHealth, double healthPercent)? onHealthChanged;

  final List<Sprite> _activeSprites = [];
  Sprite? _destroyedSprite;
  int _currentFrame = 0;
  double _animTimer = 0.0;
  double _shieldAnimTimer = 0.0;
  double _hitCooldown = 0.0;
  double _flashTimer = 0.0;

  static final Paint _hpBg = Paint()..color = const Color(0xFF0F172A);
  static final Paint _hpBorder = Paint()
    ..color = const Color(0xFFEF4444)
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.2;
  static final Paint _hpFill = Paint()..color = const Color(0xFFEF4444);
  static final Paint _shieldHpFill = Paint()..color = const Color(0xFF00E5FF);
  static final Paint _immuneHpBorder = Paint()
    ..color = const Color(0xFF00E5FF)
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.4;
  static final Paint _warningGlow = Paint()
    ..color = const Color(0xFFEF4444).withValues(alpha: 0.25)
    ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12.0);

  MissileWeapon({
    required Vector2 position,
    Vector2? size,
    this.onDestroyed,
    this.onHealthChanged,
  }) : super(
          position: position,
          size: size ?? Vector2(68, 120),
          anchor: Anchor.bottomCenter,
        );

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    add(RectangleHitbox());

    // Load active animation frames (1..3)
    _activeSprites.clear();
    for (int i = 1; i <= 3; i++) {
      try {
        final s = await Sprite.load('missle_weapon/$i.png');
        _activeSprites.add(s);
      } catch (_) {}
    }

    // Load destroyed sprite
    try {
      _destroyedSprite = await Sprite.load('missle_weapon/destroyed.png');
    } catch (_) {}
  }

  @override
  void update(double dt) {
    super.update(dt);

    if (_hitCooldown > 0) _hitCooldown -= dt;
    if (_flashTimer > 0) _flashTimer -= dt;
    if (isImmune) _shieldAnimTimer += dt;

    if (!isDestroyed && _activeSprites.isNotEmpty) {
      _animTimer += dt;
      if (_animTimer >= 0.25) {
        _animTimer -= 0.25;
        _currentFrame = (_currentFrame + 1) % _activeSprites.length;
      }
    }
  }

  void takeDamage(int amount) {
    if (isDestroyed) return;
    if (_hitCooldown > 0) return;
    _hitCooldown = 0.15;
    _flashTimer = 0.12;

    if (isImmune) {
      if (parent != null) {
        parent?.add(
          DamageNumber(
            amount: 0,
            position: position - Vector2(0, size.y + 12.0),
            color: const Color(0xFF38BDF8),
          ),
        );
      }
      AudioManager.instance.playPunch();
      return;
    }

    health = math.max(0, health - amount);
    onHealthChanged?.call(health, health / maxHp);

    // Spawn damage indicator
    if (parent != null) {
      parent?.add(
        DamageNumber(
          amount: amount,
          position: position - Vector2(0, size.y + 12.0),
          color: const Color(0xFFEF4444),
        ),
      );
    }

    AudioManager.instance.playPunch();

    if (health <= 0) {
      destroy();
    }
  }

  void destroy() {
    if (isDestroyed) return;
    isDestroyed = true;
    health = 0;
    AudioManager.instance.playPunch();

    onDestroyed?.call();
  }

  @override
  void render(Canvas canvas) {
    super.render(canvas);

    // Ambient warning backlight
    if (!isDestroyed) {
      canvas.drawCircle(Offset(0, -size.y * 0.5), size.x * 0.65, _warningGlow);
    }

    // Hit flash overlay
    if (_flashTimer > 0) {
      canvas.save();
      final flashPaint = Paint()..color = Colors.white.withValues(alpha: 0.6);
      canvas.drawRect(
        Rect.fromLTWH(-size.x * 0.5, -size.y, size.x, size.y),
        flashPaint,
      );
      canvas.restore();
    }

    // Sprite render
    if (isDestroyed && _destroyedSprite != null) {
      _destroyedSprite!.render(
        canvas,
        position: Vector2(-size.x * 0.5, -size.y),
        size: size,
      );
    } else if (!isDestroyed && _activeSprites.isNotEmpty) {
      final s = _activeSprites[_currentFrame % _activeSprites.length];
      s.render(
        canvas,
        position: Vector2(-size.x * 0.5, -size.y),
        size: size,
      );
    } else {
      // Fallback procedural missile launcher
      final bodyPaint = Paint()..color = isDestroyed ? const Color(0xFF334155) : const Color(0xFFDC2626);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(-size.x * 0.5, -size.y, size.x, size.y),
          const Radius.circular(6),
        ),
        bodyPaint,
      );
    }

    // Health Bar above weapon (always visible while weapon is active)
    if (!isDestroyed) {
      final barW = size.x * 1.35;
      final barH = 7.0;
      final barX = -barW * 0.5;
      final barY = -size.y - (isImmune ? 47.0 : 33.0);
      final pct = (health / maxHp).clamp(0.0, 1.0);

      // Background
      canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(barX, barY, barW, barH), const Radius.circular(3)),
        _hpBg,
      );
      // Fill
      if (pct > 0) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(Rect.fromLTWH(barX, barY, barW * pct, barH), const Radius.circular(3)),
          isImmune ? _shieldHpFill : _hpFill,
        );
      }
      // Border
      canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(barX, barY, barW, barH), const Radius.circular(3)),
        isImmune ? _immuneHpBorder : _hpBorder,
      );

      // Label & HP Text
      final hpTextSpan = TextSpan(
        text: isImmune ? '🛡️ SHIELDED: $health / $maxHp HP' : '🚀 MISSILE WEAPON: $health / $maxHp HP',
        style: TextStyle(
          color: isImmune ? const Color(0xFF00E5FF) : const Color(0xFFEF4444),
          fontSize: 7.5,
          fontWeight: FontWeight.w900,
          fontFamily: 'monospace',
          shadows: const [
            Shadow(color: Colors.black, blurRadius: 3, offset: Offset(1, 1)),
          ],
        ),
      );
      final tp = TextPainter(text: hpTextSpan, textDirection: TextDirection.ltr)..layout();
      tp.paint(canvas, Offset(-tp.width * 0.5, barY - 11.0));
    }

    // Forcefield / Shield Barrier Aura when immune (Reference: Image 1 Sci-Fi Hexagonal Dome Shield)
    if (isImmune && !isDestroyed) {
      HexShieldRenderer.renderDome(
        canvas: canvas,
        baseCenter: const Offset(0, 4.0),
        width: size.x * 1.5,
        height: size.y + 24.0,
        animTime: _shieldAnimTimer,
        primaryColor: const Color(0xFF00E5FF),
      );

      final textSpan = const TextSpan(
        text: 'SHIELDED (IMMUNE)',
        style: TextStyle(
          color: Color(0xFF00E5FF),
          fontSize: 8.5,
          fontWeight: FontWeight.w900,
          fontFamily: 'monospace',
          letterSpacing: 0.5,
          shadows: [
            Shadow(color: Colors.black, blurRadius: 4, offset: Offset(1, 1)),
          ],
        ),
      );
      final tp = TextPainter(text: textSpan, textDirection: TextDirection.ltr)..layout();
      tp.paint(canvas, Offset(-tp.width * 0.5, -size.y - 34.0));
    }
  }
}
