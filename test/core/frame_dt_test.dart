import 'package:flutter_test/flutter_test.dart';
import 'package:hot_dog_grill/core/simulation/frame_dt.dart';

void main() {
  const max = 0.05;

  test('dt within range is passed through', () {
    expect(clampFrameDt(0.016, max), 0.016);
  });

  test('dt equal to the limit is kept', () {
    expect(clampFrameDt(max, max), max);
  });

  test('spike above the limit is clamped to it', () {
    expect(clampFrameDt(2.5, max), max);
  });

  test('zero stays zero', () {
    expect(clampFrameDt(0, max), 0);
  });

  for (final bad in [
    -0.01,
    double.nan,
    double.infinity,
    double.negativeInfinity,
  ]) {
    test('$bad → 0 (no simulation step)', () {
      expect(clampFrameDt(bad, max), 0);
    });
  }
}
