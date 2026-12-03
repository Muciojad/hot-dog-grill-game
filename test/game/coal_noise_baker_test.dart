import 'package:flutter_test/flutter_test.dart';
import 'package:hot_dog_grill/game/coal_noise_baker.dart';

void main() {
  test('noise hits the lattice hash exactly at lattice points', () {
    expect(CoalNoiseBaker.valueNoise(3, 7), CoalNoiseBaker.hash(3, 7));
    expect(CoalNoiseBaker.valueNoise(0, 0), CoalNoiseBaker.hash(0, 0));
  });

  test('noise repeats every period, so the baked tile wraps seamlessly', () {
    const p = CoalNoiseBaker.period;
    for (final (x, y) in [(0.3, 0.7), (5.5, 11.2), (15.9, 15.9)]) {
      expect(
        CoalNoiseBaker.valueNoise(x + p, y - p),
        closeTo(CoalNoiseBaker.valueNoise(x, y), 1e-9),
      );
    }
  });

  test('baked tile covers one period with values across the range', () {
    final tile = CoalNoiseBaker.bake(texelsPerCell: 4);
    expect((tile.width, tile.height), (64, 64));
    final greys = [for (var i = 0; i < tile.rgba.length; i += 4) tile.rgba[i]];
    expect(greys.reduce((a, b) => a < b ? a : b), lessThan(64));
    expect(greys.reduce((a, b) => a > b ? a : b), greaterThan(192));
  });

  test('neighbouring texels across the tile edge stay close', () {
    final tile = CoalNoiseBaker.bake(texelsPerCell: 8);
    final w = tile.width;
    for (var y = 0; y < tile.height; y += 7) {
      final first = tile.rgba[(y * w) * 4];
      final last = tile.rgba[(y * w + w - 1) * 4];
      expect((first - last).abs(), lessThan(40), reason: 'row $y');
    }
  });
}
