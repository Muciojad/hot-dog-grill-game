import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:hot_dog_grill/core/simulation/flare_cycle.dart';
import 'package:hot_dog_grill/game/coal_bed_uniforms.dart';
import 'package:hot_dog_grill/game/game_assets.dart';
import 'package:hot_dog_grill/game/view_mapping.dart';

void main() {
  group('resampleCells', () {
    test('same cell count copies the cells unchanged', () {
      final source = List<double>.generate(16, (i) => i * 0.1);
      final target = List<double>.filled(16, -1);
      resampleCells(source, target);
      for (var i = 0; i < 16; i++) {
        expect(target[i], closeTo(source[i], 1e-12));
      }
    });

    test('2 cells blend linearly, edge slots take the edge cells', () {
      final target = List<double>.filled(16, -1);
      resampleCells([0, 1], target);
      expect(target.first, 0);
      expect(target.last, 1);
      for (var i = 1; i < 16; i++) {
        expect(target[i], greaterThanOrEqualTo(target[i - 1]));
      }
      expect(target[7] + target[8], closeTo(1, 1e-12));
    });

    test('32 cells downsample without shifting the centre', () {
      final source = List<double>.generate(32, (i) => i.toDouble());
      final target = List<double>.filled(16, -1);
      resampleCells(source, target);
      for (var j = 0; j < 16; j++) {
        expect(target[j], closeTo(2 * j + 0.5, 1e-12));
      }
    });

    test('a NaN cell reads as 0 and leaves the other slots intact', () {
      final source = List<double>.filled(16, 0.5)..[4] = double.nan;
      final target = List<double>.filled(16, -1);
      resampleCells(source, target);
      expect(target[4], 0);
      expect(target[3], 0.5);
      expect(target[5], 0.5);
    });
  });

  group('CoalBedUniforms', () {
    const look = CoalGlowLook(restHeat: 1, fullHeat: 2, zoneHalfWidth: 0.25);

    CoalBedUniforms uniforms({int cells = 16}) =>
        CoalBedUniforms(look: look, openingWidth: 0.8, sourceCellCount: cells);

    const idle = FlareIdle(elapsedSec: 0, durationSec: 5);

    test('layout: size, opening, cells as 4 vec4, flare, tuning, glow', () {
      final u = uniforms();
      final cells = List<double>.generate(16, (i) => i / 15 * 2);
      u.update(
        width: 9,
        height: 16,
        dt: 0,
        cells: cells,
        flare: const FlareActive(
          zoneCenter: 0.5,
          elapsedSec: 0,
          durationSec: 1,
        ),
      );
      final v = u.values;
      expect(v.length, CoalBedUniforms.length);
      expect(v[CoalBedUniforms.sizeIndex], 9);
      expect(v[CoalBedUniforms.sizeIndex + 1], 16);
      expect(v[CoalBedUniforms.frameIndex + 1], closeTo(0.1, 1e-6));
      expect(v[CoalBedUniforms.frameIndex + 2], closeTo(0.9, 1e-6));
      expect(v[CoalBedUniforms.frameIndex + 3], 0.25);
      for (var i = 0; i < 16; i++) {
        expect(
          v[CoalBedUniforms.cellsIndex + i],
          closeTo(look.intensityFor(cells[i]), 1e-6),
        );
      }
      expect(v[CoalBedUniforms.flareIndex], 0.5);
      expect(v[CoalBedUniforms.flareIndex + 2], 1);
      expect(CoalBedUniforms.glowIndex, CoalBedUniforms.tuningIndex + 4);
      expect(CoalBedUniforms.glowIndex + 2, CoalBedUniforms.length);
      const tuning = CoalShaderTuning();
      expect(v[CoalBedUniforms.glowIndex], closeTo(tuning.glowStrength, 1e-6));
      expect(
        v[CoalBedUniforms.glowIndex + 1],
        closeTo(tuning.glowRadius, 1e-6),
      );
    });

    test('cold grill gives zero intensity in every cell', () {
      final u = uniforms(cells: 8)
        ..update(
          width: 1,
          height: 1,
          dt: 0.016,
          cells: List<double>.filled(8, 0),
          flare: idle,
        );
      for (var i = 0; i < 16; i++) {
        expect(u.values[CoalBedUniforms.cellsIndex + i], 0);
      }
    });

    test('flicker phase wraps at its period; bad dt keeps it', () {
      final u = uniforms();
      final cells = List<double>.filled(16, 1);
      void step(double dt) =>
          u.update(width: 1, height: 1, dt: dt, cells: cells, flare: idle);
      double phase() => u.values[CoalBedUniforms.frameIndex];

      for (var i = 0; i < 1000; i++) {
        step(1);
        expect(phase(), greaterThanOrEqualTo(0));
        expect(phase(), lessThan(CoalBedUniforms.flickerPeriod));
      }
      step(0.5);
      expect(phase(), lessThan(CoalBedUniforms.flickerPeriod));
      final before = phase();
      step(-1);
      step(double.nan);
      step(double.infinity);
      expect(phase(), before);
    });

    test('8 source cells: a hot cell lights the matching shader slots', () {
      final cells = List<double>.filled(8, 0)..[3] = 2;
      final u = uniforms(cells: 8)
        ..update(width: 1, height: 1, dt: 0, cells: cells, flare: idle);
      double slot(int i) => u.values[CoalBedUniforms.cellsIndex + i];
      // Source cell 3 covers shader slots 6 and 7.
      expect(slot(6), greaterThan(0.5));
      expect(slot(7), greaterThan(0.5));
      expect(slot(0), 0);
      expect(slot(15), 0);
      for (var i = 0; i < 16; i++) {
        if (i < 4 || i > 9) expect(slot(i), 0, reason: 'slot $i');
      }
    });

    test('telegraph level lands in the flare slot during the warning', () {
      final u = uniforms()
        ..update(
          width: 1,
          height: 1,
          dt: 0,
          cells: List<double>.filled(16, 1),
          flare: const FlareTelegraph(
            zoneCenter: -0.4,
            elapsedSec: 1,
            durationSec: 1,
          ),
        );
      expect(u.values[CoalBedUniforms.flareIndex], closeTo(-0.4, 1e-6));
      expect(
        u.values[CoalBedUniforms.flareIndex + 1],
        closeTo(look.telegraphPeak, 1e-6),
      );
      expect(u.values[CoalBedUniforms.flareIndex + 2], 0);
    });
  });

  test('shader declares exactly CoalBedUniforms.length floats', () {
    const floatsPerType = {'float': 1, 'vec2': 2, 'vec3': 3, 'vec4': 4};
    final source = File('shaders/coal_bed.frag').readAsStringSync();
    final declarations = RegExp(
      r'^uniform\s+(\w+)\s+\w+;',
      multiLine: true,
    ).allMatches(source).map((m) => m.group(1)!).toList();
    expect(declarations.last, 'sampler2D', reason: 'sampler goes last');
    final floats = declarations
        .where((type) => type != 'sampler2D')
        .map((type) => floatsPerType[type]!)
        .fold(0, (a, b) => a + b);
    expect(floats, CoalBedUniforms.length);
  });

  test('coal art matches the 9:16 grate frame', () {
    final bytes = File('assets/images/${GameAssets.coals}').readAsBytesSync();
    final size = _jpegSize(bytes);
    expect(size.width / size.height, closeTo(ArtMetrics.grateAspect, 1e-3));
  });

  test('pubspec declares the coal shader', () {
    expect(
      File('pubspec.yaml').readAsStringSync(),
      contains('- shaders/coal_bed.frag'),
    );
  });
}

({int width, int height}) _jpegSize(Uint8List bytes) {
  final data = ByteData.sublistView(bytes);
  var offset = 2;
  while (offset < bytes.length) {
    final marker = data.getUint16(offset);
    final length = data.getUint16(offset + 2);
    // SOF0..SOF2 hold the frame size: height then width.
    if (marker >= 0xFFC0 && marker <= 0xFFC2) {
      return (
        width: data.getUint16(offset + 7),
        height: data.getUint16(offset + 5),
      );
    }
    offset += 2 + length;
  }
  throw StateError('No JPEG frame header');
}
