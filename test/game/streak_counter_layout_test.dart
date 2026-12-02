import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:hot_dog_grill/game/game_assets.dart';
import 'package:hot_dog_grill/game/streak_counter_layout.dart';

(int, int) _pngSize(String image) {
  final bytes = File('assets/images/$image').readAsBytesSync();
  final header = ByteData.sublistView(bytes, 0, 24);
  return (header.getUint32(16), header.getUint32(20));
}

void main() {
  test('ArtMetrics bun and sausage aspects match the shipped PNGs', () {
    final (bunW, bunH) = _pngSize(GameAssets.bun);
    expect(bunW / bunH, ArtMetrics.bunAspect);
    for (final image in [
      GameAssets.sausageRaw,
      GameAssets.sausageCooked,
      GameAssets.sausageBurnt,
    ]) {
      final (w, h) = _pngSize(image);
      expect(w / h, ArtMetrics.sausageAspect, reason: image);
    }
  });

  test('icon bun is preloaded', () {
    expect(GameAssets.preload, contains(GameAssets.bun));
  });

  // Shipped config: grillWidthM 10, sausageHalfWidthM 0.9.
  final shippedLength = ArtMetrics.sausageLength(0.9);

  for (final grillWidth in [10.0, 3.5]) {
    group('StreakCounterLayout(grill $grillWidth)', () {
      final grate = GrateLayout(grillWidth);
      final length = shippedLength * grillWidth / 10;
      final layout = StreakCounterLayout(grate: grate, sausageLength: length);
      final viewRight = grate.width / 2;

      test('icon lies fully inside the view', () {
        expect(layout.iconCenterX + layout.iconWidth / 2, lessThan(viewRight));
        expect(
          layout.iconCenterY - layout.iconHeight / 2,
          greaterThan(grate.top),
        );
      });

      test('icon sits in the top-right corner', () {
        expect(layout.iconCenterX, greaterThan(grate.width / 4));
        expect(layout.iconCenterY, lessThan(grate.top + grate.height / 8));
      });

      test('count ends left of the icon, inside the view', () {
        expect(
          layout.labelRight,
          lessThan(layout.iconCenterX - layout.iconWidth / 2),
        );
        expect(layout.labelRight, greaterThan(-grate.width / 2));
      });

      test('flying sausage shrinks exactly to the icon sausage', () {
        expect(layout.flightEndScale, greaterThan(0));
        expect(layout.flightEndScale, lessThan(1));
        expect(
          length * layout.flightEndScale,
          closeTo(layout.iconSausageLength, 1e-12),
        );
        expect(layout.iconSausageLength, lessThan(layout.iconHeight));
      });

      test('sprite margins scale the visible parts up', () {
        expect(
          layout.bunSpriteHeight * ArtMetrics.bunOpaqueHeight,
          closeTo(layout.iconHeight, 1e-12),
        );
        expect(
          layout.sausageSpriteHeight * ArtMetrics.sausageOpaqueHeight,
          closeTo(layout.iconSausageLength, 1e-12),
        );
      });
    });
  }

  test('non-positive or non-finite sausage length → ArgumentError', () {
    final grate = GrateLayout(10);
    for (final length in [0.0, -1.0, double.nan, double.infinity]) {
      expect(
        () => StreakCounterLayout(grate: grate, sausageLength: length),
        throwsArgumentError,
        reason: '$length',
      );
    }
  });
}
