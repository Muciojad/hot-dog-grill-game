import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:hot_dog_grill/game/game_assets.dart';

void main() {
  test('ArtMetrics grate aspect matches the shipped PNG size', () {
    // PNG IHDR: big-endian width and height at bytes 16 and 20.
    final bytes = File(
      'assets/images/${GameAssets.grillGrate}',
    ).readAsBytesSync();
    final header = ByteData.sublistView(bytes, 0, 24);
    final width = header.getUint32(16);
    final height = header.getUint32(20);
    expect(width / height, ArtMetrics.grateAspect);
    expect(ArtMetrics.grateInnerWidth * width, closeTo(1004, 1e-9));
  });

  for (final grillWidth in [10.0, 3.5]) {
    group('GrateLayout($grillWidth)', () {
      final grate = GrateLayout(grillWidth);

      test('fills a 9:16 view', () {
        expect(grate.width / grate.height, closeTo(9 / 16, 1e-12));
      });

      test('opening spans exactly the walls', () {
        expect(
          grate.width * ArtMetrics.grateInnerWidth,
          closeTo(grillWidth, 1e-12),
        );
      });

      test('frame is centred on y = 0 and leaves more room below', () {
        final top = grate.centerY - grate.height / 2;
        final frameTop = top + grate.height * ArtMetrics.grateFrameTop;
        final frameBottom = frameTop + grate.frameHeight;
        expect(frameTop + frameBottom, closeTo(0, 1e-9));
        final bottomMargin = top + grate.height - frameBottom;
        expect(bottomMargin, greaterThan(frameTop - top));
      });
    });
  }
}
