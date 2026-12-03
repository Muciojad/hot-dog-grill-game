import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:hot_dog_grill/game/coal_halo_baker.dart';

const _cold = (120, 120, 120);
const _hot = (230, 40, 20);

Uint8List _image(int w, int h, (int, int, int) Function(int x, int y) at) {
  final rgba = Uint8List(w * h * 4);
  for (var y = 0; y < h; y++) {
    for (var x = 0; x < w; x++) {
      final (r, g, b) = at(x, y);
      final o = (y * w + x) * 4;
      rgba
        ..[o] = r
        ..[o + 1] = g
        ..[o + 2] = b
        ..[o + 3] = 255;
    }
  }
  return rgba;
}

int _at(BakedMask halo, int x, int y) => halo.rgba[(y * halo.width + x) * 4];

void main() {
  test('all cold coals give no halo, all hot give a full one', () {
    for (final (color, expected) in [(_cold, 0), (_hot, 255)]) {
      final halo = CoalHaloBaker.bake(
        rgba: _image(8, 8, (_, _) => color),
        width: 8,
        height: 8,
        radiusX: 1.5,
        radiusY: 1.5,
      );
      expect(halo.rgba.where((v) => v != expected && v != 255), isEmpty);
      expect(_at(halo, 0, 0), expected);
    }
  });

  test('one hot pixel on the inner ring counts as 1 of 12 taps', () {
    final halo = CoalHaloBaker.bake(
      rgba: _image(9, 9, (x, y) => x == 6 && y == 4 ? _hot : _cold),
      width: 9,
      height: 9,
      radiusX: 2,
      radiusY: 2,
      downscale: 1,
    );
    expect(_at(halo, 4, 4), (255 / 12).round());
    expect(_at(halo, 4, 0), 0);
  });

  test('taps past the edge clamp to the border pixels', () {
    final halo = CoalHaloBaker.bake(
      rgba: _image(4, 4, (x, _) => x == 0 ? _hot : _cold),
      width: 4,
      height: 4,
      radiusX: 10,
      radiusY: 10,
      downscale: 1,
    );
    // 5 taps point left and clamp onto the hot column; from x = 0 the 2
    // vertical taps also stay on it.
    expect(_at(halo, 3, 3), (5 * 255 / 12).round());
    expect(_at(halo, 0, 0), (7 * 255 / 12).round());
  });

  test('output covers an image not divisible by the downscale', () {
    final halo = CoalHaloBaker.bake(
      rgba: _image(9, 5, (_, _) => _cold),
      width: 9,
      height: 5,
      radiusX: 1,
      radiusY: 1,
    );
    expect((halo.width, halo.height), (3, 2));
    expect(halo.rgba.length, 3 * 2 * 4);
  });

  test('a 1x1 image with a larger downscale and radius bakes 1x1', () {
    final halo = CoalHaloBaker.bake(
      rgba: _image(1, 1, (_, _) => _hot),
      width: 1,
      height: 1,
      radiusX: 50,
      radiusY: 50,
    );
    expect((halo.width, halo.height), (1, 1));
    expect(_at(halo, 0, 0), 255);
  });

  test('hot mask follows the shader smoothstep on red minus blue', () {
    expect(CoalHaloBaker.hotMask(100, 100), 0);
    expect(CoalHaloBaker.hotMask(255, 0), 1);
    expect(CoalHaloBaker.hotMask(102, 0), closeTo(0.5, 0.02));
  });
}
