import 'dart:ui';

import 'vfx_particles.dart';

/// Additive glow sprites baked once at load (R-037): a flame tongue and a
/// round flash side by side, so every flame and flash of a frame is one
/// `drawRawAtlas` call. Alpha comes from the per-sprite colour.
final class VfxSprites {
  VfxSprites._(this.image);

  /// Side of one square cell in pixels.
  static const double cell = 128;
  static const double _half = cell / 2;

  /// Source rects as `[left, top, right, bottom]`.
  static const List<double> flameRect = [0, 0, cell, cell];
  static const List<double> flashRect = [cell, 0, 2 * cell, cell];

  /// The flame ellipse fills the cell height: its unit radius in pixels.
  static const double flameRadiusPx = _half / VfxLook.flameHeightShare;

  /// The flash circle fills the cell: its radius in pixels.
  static const double flashRadiusPx = _half;

  final Image image;

  static Future<VfxSprites> bake() async {
    final recorder = PictureRecorder();
    Canvas(recorder)
      ..save()
      ..translate(_half, _half)
      ..scale(
        VfxLook.flameWidthShare * flameRadiusPx,
        VfxLook.flameHeightShare * flameRadiusPx,
      )
      ..drawCircle(Offset.zero, 1, Paint()..shader = _flameGradient())
      ..restore()
      ..save()
      ..translate(cell + _half, _half)
      ..scale(flashRadiusPx)
      ..drawCircle(Offset.zero, 1, Paint()..shader = _flashGradient())
      ..restore();
    final picture = recorder.endRecording();
    final image = await picture.toImage((2 * cell).toInt(), cell.toInt());
    picture.dispose();
    return VfxSprites._(image);
  }

  void dispose() => image.dispose();

  static Shader _flameGradient() => Gradient.radial(
    Offset.zero,
    1,
    [
      VfxLook.flameCore,
      VfxLook.flameMid.withValues(alpha: 0.75),
      VfxLook.flameEdge.withValues(alpha: 0),
    ],
    const [0, 0.45, 1],
  );

  static Shader _flashGradient() => Gradient.radial(Offset.zero, 1, const [
    Color(0xFFFFD27A),
    Color(0x00FFD27A),
  ]);
}
