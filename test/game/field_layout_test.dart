import 'package:flutter_test/flutter_test.dart';
import 'package:hot_dog_grill/game/field_layout.dart';
import 'package:hot_dog_grill/game/game_assets.dart';

void main() {
  test('field plus panel make up the 9:16 frame', () {
    const frameHeight = 16.0;
    const fieldHeight = frameHeight * (1 - FieldLayout.panelFraction);
    expect(FieldLayout.aspect, closeTo(9 / fieldHeight, 1e-12));
  });

  for (final grillWidth in [10.0, 3.5]) {
    group('FieldLayout($grillWidth)', () {
      final field = FieldLayout(grillWidth);
      final grate = GrateLayout(grillWidth);
      // Shipped config: sausageHalfWidthM = 0.09 × grillWidthM.
      final sausageLength = ArtMetrics.sausageLength(0.09 * grillWidth);

      test('view has the field aspect', () {
        expect(field.width / field.height, closeTo(FieldLayout.aspect, 1e-12));
      });

      test('frame opening spans the walls within 0.5 % of the view', () {
        final tolerance = field.width * 0.005;
        expect(field.openingLeft, closeTo(-grillWidth / 2, tolerance));
        expect(field.openingRight, closeTo(grillWidth / 2, tolerance));
        expect(
          field.openingRight - field.openingLeft,
          closeTo(grillWidth, 1e-9),
        );
      });

      test('opening is centred on the sausage row y = 0', () {
        expect(field.openingTop + field.openingBottom, closeTo(0, 1e-9));
      });

      test('whole sausage fits in the opening', () {
        expect(sausageLength, lessThan(field.openingBottom - field.openingTop));
      });

      test('grill clip reaches under the border but stays inside the view', () {
        expect(field.clipBleed, greaterThan(0));
        expect(
          field.openingLeft - field.clipBleed,
          greaterThan(-field.width / 2),
        );
        expect(field.openingTop - field.clipBleed, greaterThan(field.top));
        expect(
          field.openingBottom + field.clipBleed,
          lessThan(field.top + field.height),
        );
        expect(field.clipCornerRadius, greaterThan(field.clipBleed));
        expect(
          -grate.width / 2,
          lessThan(field.openingLeft - field.clipBleed),
          reason: 'the grate art must fill the clipped area',
        );
      });

      test('grate and coals cover the opening — no empty area shows', () {
        final grateLeft = -grate.width / 2;
        expect(grateLeft, lessThan(field.openingLeft));
        expect(grate.top, lessThan(field.openingTop));
        expect(grate.top + grate.height, greaterThan(field.openingBottom));
      });
    });
  }

  test('non-positive or non-finite grill width → ArgumentError', () {
    for (final width in [0.0, -1.0, double.nan, double.infinity]) {
      expect(() => FieldLayout(width), throwsArgumentError, reason: '$width');
    }
  });
}
