import 'dart:io';
import 'dart:typed_data';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:hot_dog_grill/game/field_layout.dart';
import 'package:hot_dog_grill/game/game_assets.dart';
import 'package:hot_dog_grill/ui/art/ui_art.dart';

(int, int) _pngSize(String path) {
  final bytes = File(path).readAsBytesSync();
  final header = ByteData.sublistView(bytes, 0, 24);
  return (header.getUint32(16), header.getUint32(20));
}

void main() {
  test('panel plate fills the panel slot without visible distortion', () {
    final (w, h) = _pngSize(UiArt.panel);
    expect(w / h, UiArt.panelAspect);
    const slotAspect = 9 / (16 * FieldLayout.panelFraction);
    expect(UiArt.panelAspect, closeTo(slotAspect, slotAspect * 0.005));
  });

  for (final slice in [UiArt.bar, UiArt.fieldFrame]) {
    group(slice.asset, () {
      test('declared size matches the shipped PNG', () {
        expect(_pngSize(slice.assetPath), (slice.width, slice.height));
      });

      test('centre slice lies strictly inside the image', () {
        final image = Rect.fromLTWH(
          0,
          0,
          slice.width.toDouble(),
          slice.height.toDouble(),
        );
        expect(slice.center.isEmpty, isFalse);
        expect(slice.center.left, greaterThan(image.left));
        expect(slice.center.top, greaterThan(image.top));
        expect(slice.center.right, lessThan(image.right));
        expect(slice.center.bottom, lessThan(image.bottom));
      });
    });
  }

  test('field frame opening lies inside its centre column', () {
    const frame = UiArt.fieldFrame;
    expect(UiArt.fieldOpeningLeft, frame.center.left);
    expect(frame.width - UiArt.fieldOpeningRight, frame.center.right);
    expect(UiArt.fieldOpeningTop, lessThan(frame.center.top));
    expect(
      frame.height - UiArt.fieldOpeningBottom,
      greaterThan(frame.center.bottom),
    );
  });

  test('button and icon aspects match the shipped PNGs', () {
    for (final (path, aspect) in [
      (UiArt.buttonPush, UiArt.buttonPushAspect),
      (UiArt.buttonTiltLeft, UiArt.buttonTiltAspect),
      (UiArt.buttonTiltRight, UiArt.buttonTiltAspect),
      (UiArt.audio, UiArt.audioAspect),
      (UiArt.timeIcon, UiArt.timeIconAspect),
    ]) {
      final (w, h) = _pngSize(path);
      expect(w / h, aspect, reason: path);
    }
  });

  test('Flame preloads the slices it draws', () {
    expect(
      GameAssets.preload,
      containsAll([UiArt.fieldFrame.asset, UiArt.bar.asset]),
    );
  });

  group('NineSlice.maxBorderScale', () {
    const slice = UiArt.bar; // fixed 120 × 100 px

    test('limited by the tighter axis', () {
      expect(slice.maxBorderScale(const Size(240, 1000)), 2);
      expect(slice.maxBorderScale(const Size(1000, 50)), 0.5);
    });

    test('zero-size box allows no border', () {
      expect(slice.maxBorderScale(Size.zero), 0);
    });
  });
}
