import 'dart:ui';

import 'package:flame/components.dart';

import '../../ui/art/nine_slice.dart';

/// A [NineSlice] image filling [size], with borders at [borderScale] world
/// units per image pixel. Flame's `NineTileBox` takes an integer
/// destination tile size, which does not work in metres.
final class NineSliceComponent extends PositionComponent with HasGameReference {
  NineSliceComponent({
    required this._slice,
    required this.borderScale,
    super.position,
    super.size,
    super.anchor,
    super.priority,
  });

  final NineSlice _slice;
  final double borderScale;
  final Paint _paint = Paint()..filterQuality = FilterQuality.medium;
  late final Image _image;

  @override
  Future<void> onLoad() async {
    _image = game.images.fromCache(_slice.asset);
  }

  @override
  void render(Canvas canvas) {
    paintNineSlice(
      canvas,
      _image,
      _slice,
      size.toRect(),
      borderScale: borderScale,
      paint: _paint,
    );
  }
}
