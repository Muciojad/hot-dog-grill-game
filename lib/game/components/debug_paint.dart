import 'dart:ui';

/// Hitbox outline for Forge2D bodies in debug mode; the default fill would
/// hide the sprite. Stroke width is in world units (metres).
Paint debugBodyPaint() => Paint()
  ..color = const Color(0xFF00FF66)
  ..style = PaintingStyle.stroke
  ..strokeWidth = 0.05;
