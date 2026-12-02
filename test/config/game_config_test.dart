import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hot_dog_grill/config/game_config.dart';

// These tests read the asset from disk (dart:io), so they run on the VM, not
// on `--platform chrome`; Web parity is simulated with values like 3.0.
const _assetPath = 'assets/config/grill_config.json';

String _assetText() => File(_assetPath).readAsStringSync();

/// Fresh deep copy of the asset — each test may corrupt it freely.
Map<String, Object?> _validJson() =>
    jsonDecode(_assetText()) as Map<String, Object?>;

Map<String, Object?> _section(Map<String, Object?> json, String name) =>
    json[name]! as Map<String, Object?>;

GameConfig _configOf(Object? json) => switch (GameConfig.fromJson(json)) {
  ConfigParsed(:final config) => config,
  ConfigInvalid(:final error) => fail('expected valid config, got $error'),
};

ConfigError _errorOf(ConfigParseResult result) => switch (result) {
  ConfigParsed() => fail('expected ConfigInvalid'),
  ConfigInvalid(:final error) => error,
};

Map<String, Object?> _jsonWith(String section, String key, Object? value) {
  final json = _validJson();
  _section(json, section)[key] = value;
  return json;
}

ConfigError _errorWith(String section, String key, Object? value) =>
    _errorOf(GameConfig.fromJson(_jsonWith(section, key, value)));

/// Error of the given type pointing exactly at [path].
TypeMatcher<T> _errorAt<T extends ConfigError>(String path) =>
    isA<T>().having((e) => e.path, 'path', path);

void main() {
  group('bundled asset', () {
    test('parses into values from spec §4.1', () {
      final config = _configOf(_validJson());

      expect(config.heat.cellCount, 16);
      expect(config.heat.flareUpStartRound, 3);
      expect(config.heat.baseHeat, 1.0);
      expect(config.heat.noiseAmplitude, 0.45);
      expect(config.heat.flareUpZoneHalfWidthNorm, 0.25);
      expect(config.physics.tiltForce, 28.0);
      expect(config.physics.grillWidthM, 10.0);
      expect(config.physics.maxFrameDtSec, 0.05);
      expect(config.difficulty.maxRoundForFullScale, 30);
      expect(config.difficulty.windowBounds, const Range(0.65, 0.90));
      expect(config.difficulty.windowWidthMinRange, const Range(0.21, 0.04));
      expect(config.difficulty.windowWidthMaxRange, const Range(0.25, 0.09));
      expect(config.difficulty.roundTimeLimitRangeSec, const Range(11.0, 5.5));
      expect(config.antiCheat.minRoundDurationMs, 900);
      expect(config.antiCheat.minHardwareGyroVariance, 0.00001);
      expect(config.round.spawnDurationSec, 0.5);
      expect(config.round.packAnimationSec, 0.35);
      expect(config.round.retryLockSec, 0.25);
      expect(config.input.tiltFullScaleG, 0.5);
      expect(config.input.tiltDeadZone, 0.05);
      expect(config.input.tiltFilterTimeConstantMs, 80);
      expect(config.input.pushThresholdG, 1.2);
      expect(config.input.pushCooldownMs, 250);
      expect(config.input.virtualTiltRampPerSec, 6.0);
      expect(config.input.gyroSampleTimeoutMs, 1000);
      expect(config.input.bleTiltAxis, ImuAxis.x);
      expect(config.input.bleTiltInverted, isFalse);
      expect(config.juice.maxParticles, 220);
      expect(config.juice.maxEmitters, 24);
      expect(config.juice.flareSparkCount, 40);
      expect(config.juice.sparkLifetimeSec, 0.45);
      expect(config.juice.burnFlamesPerSec, 30.0);
      expect(config.juice.hitstopSec, 0.07);
      expect(config.juice.hitstopTimeScale, 0.05);
      expect(config.juice.maxLeanRad, 0.22);
    });

    test('parse(String) accepts the raw asset text', () {
      expect(GameConfig.parse(_assetText()), isA<ConfigParsed>());
    });
  });

  group('sausage half-width units', () {
    final physics = _configOf(
      _validJson()..['physics'] = {
        ...(_validJson()['physics']! as Map<String, Object?>),
        'sausageHalfWidthNorm': 0.1,
        'grillWidthM': 8.0,
      },
    ).physics;

    test('fraction of the full grill width → metres', () {
      expect(physics.sausageHalfWidthM, closeTo(0.8, 1e-12));
    });

    test('heat-field half-width covers the same span of x ∈ [-1, 1]', () {
      // x spans 2 units over grillWidthM metres.
      final halfGrillM = physics.grillWidthM / 2;
      expect(
        physics.sausageHalfWidthX,
        closeTo(physics.sausageHalfWidthM / halfGrillM, 1e-12),
      );
    });
  });

  group('malformed input', () {
    test('truncated JSON text → MalformedJson at root', () {
      final text = _assetText();

      expect(
        _errorOf(GameConfig.parse(text.substring(0, text.length ~/ 2))),
        _errorAt<MalformedJson>(r'$'),
      );
    });

    test('empty string → MalformedJson', () {
      expect(_errorOf(GameConfig.parse('')), _errorAt<MalformedJson>(r'$'));
    });

    test('1e999 in text decodes to Infinity → OutOfDomain (finite)', () {
      final text = _assetText().replaceFirst(
        '"tiltForce": 28.0',
        '"tiltForce": 1e999',
      );

      expect(
        _errorOf(GameConfig.parse(text)),
        _errorAt<OutOfDomain>('physics.tiltForce')
            .having((e) => e.constraint, 'constraint', 'finite number'),
      );
    });

    for (final root in <Object?>[null, <Object?>[], 'config', 42]) {
      test('root $root is not an object → WrongType at \$', () {
        expect(_errorOf(GameConfig.fromJson(root)), _errorAt<WrongType>(r'$'));
      });
    }

    test('untyped Map<dynamic, dynamic> root → WrongType (contract: jsonDecode maps)', () {
      final untyped = Map<dynamic, dynamic>.from(_validJson());

      expect(_errorOf(GameConfig.fromJson(untyped)), _errorAt<WrongType>(r'$'));
    });
  });

  group('schemaVersion', () {
    test('missing → MissingField', () {
      final json = _validJson()..remove('schemaVersion');

      expect(
        _errorOf(GameConfig.fromJson(json)),
        _errorAt<MissingField>('schemaVersion'),
      );
    });

    test('string "1" → WrongType', () {
      final json = _validJson()..['schemaVersion'] = '1';

      expect(
        _errorOf(GameConfig.fromJson(json)),
        _errorAt<WrongType>('schemaVersion'),
      );
    });

    for (final version in [0, 2]) {
      test(
        '$version → UnsupportedSchemaVersion, checked before other sections',
        () {
          final json = _validJson()
            ..['schemaVersion'] = version
            ..remove('heat');

          expect(
            _errorOf(GameConfig.fromJson(json)),
            isA<UnsupportedSchemaVersion>()
                .having((e) => e.found, 'found', version)
                .having((e) => e.supported, 'supported', 1),
          );
        },
      );
    }
  });

  group('missing fields and wrong types', () {
    test('missing section → MissingField with section name', () {
      final json = _validJson()..remove('heat');

      expect(
        _errorOf(GameConfig.fromJson(json)),
        _errorAt<MissingField>('heat'),
      );
    });

    test('missing round section → MissingField (old live/cache rejected)', () {
      final json = _validJson()..remove('round');

      expect(
        _errorOf(GameConfig.fromJson(json)),
        _errorAt<MissingField>('round'),
      );
    });

    test('missing input section → MissingField (old live/cache rejected)', () {
      final json = _validJson()..remove('input');

      expect(
        _errorOf(GameConfig.fromJson(json)),
        _errorAt<MissingField>('input'),
      );
    });

    test('missing input.virtualTiltRampPerSec → MissingField (old live rejected)', () {
      final json = _validJson();
      _section(json, 'input').remove('virtualTiltRampPerSec');
      expect(
        _errorOf(GameConfig.fromJson(json)),
        _errorAt<MissingField>('input.virtualTiltRampPerSec'),
      );
    });

    test('missing round.retryLockSec → MissingField (old live rejected)', () {
      final json = _validJson();
      _section(json, 'round').remove('retryLockSec');
      expect(
        _errorOf(GameConfig.fromJson(json)),
        _errorAt<MissingField>('round.retryLockSec'),
      );
    });

    test('round.retryLockSec of 0 (no lock) is accepted', () {
      final json = _validJson();
      _section(json, 'round')['retryLockSec'] = 0;
      expect(_configOf(json).round.retryLockSec, 0);
    });

    test('missing input.gyroSampleTimeoutMs → MissingField (old live rejected)', () {
      final json = _validJson();
      _section(json, 'input').remove('gyroSampleTimeoutMs');
      expect(
        _errorOf(GameConfig.fromJson(json)),
        _errorAt<MissingField>('input.gyroSampleTimeoutMs'),
      );
    });

    for (final key in ['bleTiltAxis', 'bleTiltInverted']) {
      test('missing input.$key → MissingField (old live rejected)', () {
        final json = _validJson();
        _section(json, 'input').remove(key);
        expect(
          _errorOf(GameConfig.fromJson(json)),
          _errorAt<MissingField>('input.$key'),
        );
      });
    }

    for (final (axis, expected) in [
      ('x', ImuAxis.x),
      ('y', ImuAxis.y),
      ('z', ImuAxis.z),
    ]) {
      test('input.bleTiltAxis "$axis" → $expected', () {
        final config = _configOf(_jsonWith('input', 'bleTiltAxis', axis));
        expect(config.input.bleTiltAxis, expected);
      });
    }

    test('input.bleTiltInverted true is read', () {
      final config = _configOf(_jsonWith('input', 'bleTiltInverted', true));
      expect(config.input.bleTiltInverted, isTrue);
    });

    for (final axis in ['w', 'X', '']) {
      test('input.bleTiltAxis "$axis" → OutOfDomain', () {
        expect(
          _errorWith('input', 'bleTiltAxis', axis),
          _errorAt<OutOfDomain>('input.bleTiltAxis'),
        );
      });
    }

    for (final (key, value) in <(String, Object?)>[
      ('bleTiltAxis', 0),
      ('bleTiltInverted', 'false'),
      ('bleTiltInverted', 0),
    ]) {
      test('input.$key of the wrong JSON type ($value) → WrongType', () {
        expect(
          _errorWith('input', key, value),
          _errorAt<WrongType>('input.$key'),
        );
      });
    }

    test('missing round.failRevealSec → MissingField (old live rejected)', () {
      final json = _validJson();
      _section(json, 'round').remove('failRevealSec');
      expect(
        _errorOf(GameConfig.fromJson(json)),
        _errorAt<MissingField>('round.failRevealSec'),
      );
    });

    test('missing juice section → MissingField (old live/cache rejected)', () {
      final json = _validJson()..remove('juice');
      expect(
        _errorOf(GameConfig.fromJson(json)),
        _errorAt<MissingField>('juice'),
      );
    });

    test('missing juice.sparkLifetimeSec → MissingField', () {
      final json = _validJson();
      _section(json, 'juice').remove('sparkLifetimeSec');
      expect(
        _errorOf(GameConfig.fromJson(json)),
        _errorAt<MissingField>('juice.sparkLifetimeSec'),
      );
    });

    test('juice.sparkStepTimeSec (dropped sprite sheet) is ignored', () {
      final json = _validJson();
      _section(json, 'juice')['sparkStepTimeSec'] = 0.06;
      expect(GameConfig.fromJson(json), isA<ConfigParsed>());
    });

    test('fractional juice.maxParticles → WrongType', () {
      expect(
        _errorWith('juice', 'maxParticles', 10.5),
        _errorAt<WrongType>('juice.maxParticles'),
      );
    });

    for (final key in ['grillWidthM', 'maxFrameDtSec']) {
      test('missing physics.$key → MissingField (old live rejected)', () {
        final json = _validJson();
        _section(json, 'physics').remove(key);
        expect(
          _errorOf(GameConfig.fromJson(json)),
          _errorAt<MissingField>('physics.$key'),
        );
      });
    }

    test('physics.grillWidthM as string → WrongType', () {
      expect(
        _errorWith('physics', 'grillWidthM', '10'),
        _errorAt<WrongType>('physics.grillWidthM'),
      );
    });

    test('missing nested field → MissingField with full path', () {
      final json = _validJson();
      _section(json, 'difficulty').remove('noiseSpeedRange');

      expect(
        _errorOf(GameConfig.fromJson(json)),
        _errorAt<MissingField>('difficulty.noiseSpeedRange'),
      );
    });

    test('missing windowBounds → MissingField (no legacy fallback)', () {
      final json = _validJson();
      _section(json, 'difficulty')
        ..remove('windowBounds')
        ..['targetMinRange'] = <Object?>[0.68, 0.87]
        ..['targetMaxRange'] = <Object?>[1.00, 0.96];

      expect(
        _errorOf(GameConfig.fromJson(json)),
        _errorAt<MissingField>('difficulty.windowBounds'),
      );
    });

    test('section that is not an object → WrongType', () {
      final json = _validJson()..['physics'] = 5;

      expect(
        _errorOf(GameConfig.fromJson(json)),
        _errorAt<WrongType>('physics'),
      );
    });

    test('explicit null value → WrongType, not MissingField', () {
      expect(
        _errorWith('physics', 'tiltForce', null),
        _errorAt<WrongType>('physics.tiltForce'),
      );
    });

    for (final bad in <Object>[
      '28',
      true,
      <Object?>[28],
    ]) {
      test('number field holding $bad → WrongType with full path', () {
        expect(
          _errorWith('physics', 'tiltForce', bad),
          _errorAt<WrongType>('physics.tiltForce'),
        );
      });
    }

    test('int field rejects 3.5 but accepts integral 3.0 (Web parity)', () {
      expect(
        _errorWith('heat', 'cellCount', 3.5),
        _errorAt<WrongType>('heat.cellCount'),
      );
      expect(_configOf(_jsonWith('heat', 'cellCount', 3.0)).heat.cellCount, 3);
    });

    test(
      'int field rejects integral values beyond 2^53 (imprecise on Web)',
      () {
        expect(
          _errorWith('heat', 'cellCount', 1e30),
          _errorAt<WrongType>('heat.cellCount'),
        );
      },
    );

    test('int field treats -0.0 as 0 and applies the domain rule', () {
      expect(
        _errorWith('heat', 'cellCount', -0.0),
        _errorAt<OutOfDomain>('heat.cellCount'),
      );
    });

    test('double field accepts int literal', () {
      expect(
        _configOf(_jsonWith('physics', 'tiltForce', 28)).physics.tiltForce,
        28.0,
      );
    });

    test('non-finite numbers are rejected', () {
      expect(
        _errorWith('physics', 'tiltForce', double.infinity),
        _errorAt<OutOfDomain>('physics.tiltForce'),
      );
      expect(
        _errorWith('physics', 'tiltForce', double.nan),
        _errorAt<OutOfDomain>('physics.tiltForce'),
      );
    });

    test('first error wins, in section order', () {
      final json = _validJson();
      _section(json, 'heat').remove('cellCount');
      _section(json, 'antiCheat').remove('maxPushCadenceHz');

      expect(
        _errorOf(GameConfig.fromJson(json)),
        _errorAt<MissingField>('heat.cellCount'),
      );
    });

    test('unknown sections and keys are ignored', () {
      final json = _validJson()..['futureSection'] = {'knob': 12};
      _section(json, 'heat')['futureKnob'] = 1;

      expect(GameConfig.fromJson(json), isA<ConfigParsed>());
    });
  });

  group('ranges', () {
    for (final bad in <Object>[
      <Object?>[0.5],
      <Object?>[0.5, 0.6, 0.7],
      0.5,
    ]) {
      test('$bad is not a pair → WrongType', () {
        expect(
          _errorWith('difficulty', 'noiseSpeedRange', bad),
          _errorAt<WrongType>('difficulty.noiseSpeedRange'),
        );
      });
    }

    for (final bad in <Object?>['fast', null]) {
      test('element $bad → WrongType pointing at the element', () {
        expect(
          _errorWith('difficulty', 'noiseSpeedRange', <Object?>[0.35, bad]),
          _errorAt<WrongType>('difficulty.noiseSpeedRange[1]'),
        );
      });
    }

    test('out-of-domain end reports its index, value and constraint', () {
      expect(
        _errorWith('difficulty', 'roundTimeLimitRangeSec', <Object?>[11.0, 0]),
        _errorAt<OutOfDomain>('difficulty.roundTimeLimitRangeSec[1]')
            .having((e) => e.value, 'value', 0.0)
            .having((e) => e.constraint, 'constraint', '> 0'),
      );
    });

    test('descending pair is valid and lerps between ends', () {
      final range = _configOf(_validJson()).difficulty.roundTimeLimitRangeSec;

      expect(range.lerp(0), 11.0);
      expect(range.lerp(0.5), closeTo(8.25, 1e-9));
      expect(range.lerp(1), 5.5);
    });
  });

  group('domain boundaries', () {
    // (section, key, value at the domain boundary) — must pass.
    const accepted = <(String, String, Object)>[
      ('heat', 'cellCount', 2),
      ('heat', 'flareUpHeatMultiplier', 1.0),
      ('heat', 'flareUpStartRound', 1),
      ('heat', 'noiseAmplitude', 0.0),
      ('heat', 'noiseAmplitude', 5.0),
      ('heat', 'flareUpZoneHalfWidthNorm', 1.0),
      ('physics', 'wallRestitution', 0.0),
      ('physics', 'wallRestitution', 1.0),
      ('physics', 'maxFrameDtSec', 0.25),
      ('difficulty', 'maxRoundForFullScale', 1),
      ('difficulty', 'breathWavePeriod', 1),
      ('difficulty', 'breathWaveAmplitude', 0.0),
      ('difficulty', 'breathWaveAmplitude', 0.5),
      ('difficulty', 'noiseSpeedRange', <Object?>[0, 0]),
      ('difficulty', 'linearDampingRange', <Object?>[0, 0]),
      ('difficulty', 'windowBounds', <Object?>[0, 1]),
      ('difficulty', 'windowWidthMinRange', <Object?>[0.25, 0.09]),
      ('difficulty', 'windowWidthMaxRange', <Object?>[0.25, 0.25]),
      ('antiCheat', 'minRoundDurationMs', 0),
      ('antiCheat', 'cookIntegrityTolerance', 0.99),
      ('antiCheat', 'minHardwareGyroVariance', 0),
      ('input', 'tiltDeadZone', 0.0),
      ('input', 'tiltDeadZone', 0.99),
      ('input', 'tiltFilterTimeConstantMs', 0),
      ('round', 'failRevealSec', 0.0),
      ('round', 'failRevealSec', 3.0),
      ('juice', 'maxParticles', 1),
      ('juice', 'trailBudgetShare', 1.0),
      ('juice', 'flareSparkCount', 0),
      ('juice', 'sparkStreakSec', 0.0),
      ('juice', 'sparkSideSpreadRad', 0.0),
      ('juice', 'sparkSideSpreadRad', 1.5707963267948966),
      ('juice', 'flareFlashSizeM', 0.0),
      ('juice', 'burnFlamesPerSec', 0.0),
      ('juice', 'shakeAmplitudeM', 0.0),
      ('juice', 'hitstopSec', 0.0),
      ('juice', 'hitstopSec', 0.5),
      ('juice', 'hitstopTimeScale', 0.0),
      ('juice', 'squashAmount', 0.0),
      ('juice', 'goldenShimmerOpacity', 1.0),
      ('juice', 'maxLeanRad', 0.0),
      ('juice', 'maxLeanRad', 1.57),
    ];
    for (final (section, key, value) in accepted) {
      test('$section.$key = $value is accepted', () {
        expect(
          GameConfig.fromJson(_jsonWith(section, key, value)),
          isA<ConfigParsed>(),
        );
      });
    }

    // (section, key, value just past the boundary, expected path).
    const rejected = <(String, String, Object, String)>[
      ('heat', 'cellCount', 1, 'heat.cellCount'),
      ('heat', 'baseCookRate', 0, 'heat.baseCookRate'),
      ('heat', 'flareUpHeatMultiplier', 0.99, 'heat.flareUpHeatMultiplier'),
      ('heat', 'flareUpDurationSec', 0, 'heat.flareUpDurationSec'),
      ('heat', 'flareUpStartRound', 0, 'heat.flareUpStartRound'),
      ('heat', 'baseHeat', 0, 'heat.baseHeat'),
      ('heat', 'noiseAmplitude', -0.01, 'heat.noiseAmplitude'),
      ('heat', 'flareUpZoneHalfWidthNorm', 0, 'heat.flareUpZoneHalfWidthNorm'),
      (
        'heat',
        'flareUpZoneHalfWidthNorm',
        1.01,
        'heat.flareUpZoneHalfWidthNorm',
      ),
      ('physics', 'tiltForce', 0, 'physics.tiltForce'),
      ('physics', 'tiltForce', -1, 'physics.tiltForce'),
      ('physics', 'wallRestitution', -0.01, 'physics.wallRestitution'),
      ('physics', 'wallRestitution', 1.01, 'physics.wallRestitution'),
      ('physics', 'sausageHalfWidthNorm', 0, 'physics.sausageHalfWidthNorm'),
      ('physics', 'sausageHalfWidthNorm', 0.5, 'physics.sausageHalfWidthNorm'),
      ('physics', 'grillWidthM', 0, 'physics.grillWidthM'),
      ('physics', 'grillWidthM', -1, 'physics.grillWidthM'),
      ('physics', 'grillWidthM', double.nan, 'physics.grillWidthM'),
      ('physics', 'maxFrameDtSec', 0, 'physics.maxFrameDtSec'),
      ('physics', 'maxFrameDtSec', -0.01, 'physics.maxFrameDtSec'),
      ('physics', 'maxFrameDtSec', 0.2501, 'physics.maxFrameDtSec'),
      ('physics', 'maxFrameDtSec', double.nan, 'physics.maxFrameDtSec'),
      ('physics', 'maxFrameDtSec', double.infinity, 'physics.maxFrameDtSec'),
      ('physics', 'grillWidthM', double.infinity, 'physics.grillWidthM'),
      ('round', 'spawnDurationSec', 0, 'round.spawnDurationSec'),
      ('round', 'packAnimationSec', 0, 'round.packAnimationSec'),
      ('round', 'packAnimationSec', -0.1, 'round.packAnimationSec'),
      ('round', 'retryLockSec', -0.01, 'round.retryLockSec'),
      ('round', 'retryLockSec', 0.3, 'round.retryLockSec'),
      ('round', 'retryLockSec', double.nan, 'round.retryLockSec'),
      (
        'difficulty',
        'maxRoundForFullScale',
        0,
        'difficulty.maxRoundForFullScale',
      ),
      ('difficulty', 'breathWavePeriod', 0, 'difficulty.breathWavePeriod'),
      (
        'difficulty',
        'breathWaveAmplitude',
        -0.01,
        'difficulty.breathWaveAmplitude',
      ),
      (
        'difficulty',
        'breathWaveAmplitude',
        0.51,
        'difficulty.breathWaveAmplitude',
      ),
      (
        'difficulty',
        'windowBounds',
        <Object?>[0.65, 1.01],
        'difficulty.windowBounds[1]',
      ),
      (
        'difficulty',
        'windowBounds',
        <Object?>[-0.01, 0.90],
        'difficulty.windowBounds[0]',
      ),
      (
        'difficulty',
        'windowWidthMinRange',
        <Object?>[0.21, 0],
        'difficulty.windowWidthMinRange[1]',
      ),
      (
        'difficulty',
        'windowWidthMinRange',
        <Object?>[-0.01, 0.04],
        'difficulty.windowWidthMinRange[0]',
      ),
      (
        'difficulty',
        'windowWidthMaxRange',
        <Object?>[0.25, 1.01],
        'difficulty.windowWidthMaxRange[1]',
      ),
      (
        'difficulty',
        'noiseSpeedRange',
        <Object?>[0.35, -0.01],
        'difficulty.noiseSpeedRange[1]',
      ),
      (
        'difficulty',
        'linearDampingRange',
        <Object?>[-1, 2.2],
        'difficulty.linearDampingRange[0]',
      ),
      (
        'difficulty',
        'flareUpIntervalRangeSec',
        <Object?>[4.2, 0],
        'difficulty.flareUpIntervalRangeSec[1]',
      ),
      ('antiCheat', 'maxPushCadenceHz', 0, 'antiCheat.maxPushCadenceHz'),
      ('antiCheat', 'maxPushCadenceHz', -8, 'antiCheat.maxPushCadenceHz'),
      ('antiCheat', 'minRoundDurationMs', -1, 'antiCheat.minRoundDurationMs'),
      (
        'antiCheat',
        'cookIntegrityTolerance',
        0,
        'antiCheat.cookIntegrityTolerance',
      ),
      (
        'antiCheat',
        'cookIntegrityTolerance',
        1.0,
        'antiCheat.cookIntegrityTolerance',
      ),
      (
        'antiCheat',
        'minHardwareGyroVariance',
        -1e-9,
        'antiCheat.minHardwareGyroVariance',
      ),
      ('input', 'tiltFullScaleG', 0, 'input.tiltFullScaleG'),
      ('input', 'tiltDeadZone', -0.01, 'input.tiltDeadZone'),
      ('input', 'tiltDeadZone', 1.0, 'input.tiltDeadZone'),
      (
        'input',
        'tiltFilterTimeConstantMs',
        -1,
        'input.tiltFilterTimeConstantMs',
      ),
      ('input', 'pushThresholdG', 0, 'input.pushThresholdG'),
      ('input', 'pushCooldownMs', -1, 'input.pushCooldownMs'),
      ('input', 'virtualTiltRampPerSec', 0, 'input.virtualTiltRampPerSec'),
      ('input', 'virtualTiltRampPerSec', -1, 'input.virtualTiltRampPerSec'),
      ('input', 'gyroSampleTimeoutMs', 0, 'input.gyroSampleTimeoutMs'),
      ('input', 'gyroSampleTimeoutMs', -1, 'input.gyroSampleTimeoutMs'),
      ('round', 'failRevealSec', -0.01, 'round.failRevealSec'),
      ('round', 'failRevealSec', 3.01, 'round.failRevealSec'),
      ('juice', 'maxParticles', 0, 'juice.maxParticles'),
      ('juice', 'maxEmitters', 0, 'juice.maxEmitters'),
      ('juice', 'trailBudgetShare', 0, 'juice.trailBudgetShare'),
      ('juice', 'trailBudgetShare', 1.01, 'juice.trailBudgetShare'),
      ('juice', 'sparkLifetimeSec', 0, 'juice.sparkLifetimeSec'),
      ('juice', 'sparkStreakSec', -0.01, 'juice.sparkStreakSec'),
      ('juice', 'sparkWidthM', 0, 'juice.sparkWidthM'),
      ('juice', 'sparkSideSpreadRad', -0.01, 'juice.sparkSideSpreadRad'),
      ('juice', 'sparkSideSpreadRad', 1.58, 'juice.sparkSideSpreadRad'),
      ('juice', 'flareFlashSizeM', -0.1, 'juice.flareFlashSizeM'),
      ('juice', 'burnFlamesPerSec', -1, 'juice.burnFlamesPerSec'),
      ('juice', 'burnFlameLifetimeSec', 0, 'juice.burnFlameLifetimeSec'),
      ('juice', 'burnFlameSizeM', 0, 'juice.burnFlameSizeM'),
      ('juice', 'flareSparkCount', -1, 'juice.flareSparkCount'),
      ('juice', 'shakeAmplitudeM', -0.01, 'juice.shakeAmplitudeM'),
      ('juice', 'shakeDurationSec', 0, 'juice.shakeDurationSec'),
      ('juice', 'shakeFrequencyHz', 0, 'juice.shakeFrequencyHz'),
      ('juice', 'hitstopSec', -0.01, 'juice.hitstopSec'),
      ('juice', 'hitstopSec', 0.51, 'juice.hitstopSec'),
      ('juice', 'hitstopTimeScale', -0.01, 'juice.hitstopTimeScale'),
      ('juice', 'hitstopTimeScale', 1.0, 'juice.hitstopTimeScale'),
      ('juice', 'squashAmount', 1.0, 'juice.squashAmount'),
      ('juice', 'squashDurationSec', 0, 'juice.squashDurationSec'),
      ('juice', 'burstStarSizeM', 0, 'juice.burstStarSizeM'),
      ('juice', 'burstStarDurationSec', 0, 'juice.burstStarDurationSec'),
      ('juice', 'packBurstCount', -1, 'juice.packBurstCount'),
      ('juice', 'steamPerSecAtBaseHeat', -0.1, 'juice.steamPerSecAtBaseHeat'),
      ('juice', 'steamLifetimeSec', 0, 'juice.steamLifetimeSec'),
      ('juice', 'smokeLifetimeSec', 0, 'juice.smokeLifetimeSec'),
      ('juice', 'goldenShimmerPeriodSec', 0, 'juice.goldenShimmerPeriodSec'),
      ('juice', 'goldenShimmerOpacity', 1.01, 'juice.goldenShimmerOpacity'),
      ('juice', 'leanRadPerMps', -0.01, 'juice.leanRadPerMps'),
      ('juice', 'maxLeanRad', 1.5708, 'juice.maxLeanRad'),
      ('juice', 'maxLeanRad', double.nan, 'juice.maxLeanRad'),
    ];
    for (final (section, key, value, path) in rejected) {
      test('$section.$key = $value → OutOfDomain', () {
        expect(_errorWith(section, key, value), _errorAt<OutOfDomain>(path));
      });
    }
  });

  group('cross-field rules', () {
    const boundsPath = 'difficulty.windowBounds';
    const widthMinPath = 'difficulty.windowWidthMinRange';
    const widthMaxPath = 'difficulty.windowWidthMaxRange';
    const telegraphPath = 'difficulty.flareUpTelegraphRangeSec';

    test('empty or inverted window bounds → OutOfDomain', () {
      expect(
        _errorWith('difficulty', 'windowBounds', <Object?>[0.65, 0.65]),
        _errorAt<OutOfDomain>(boundsPath),
      );
      expect(
        _errorWith('difficulty', 'windowBounds', <Object?>[0.90, 0.65]),
        _errorAt<OutOfDomain>(boundsPath),
      );
    });

    test('width band inverted at d=0 or d=1 → OutOfDomain', () {
      expect(
        _errorWith('difficulty', 'windowWidthMinRange', <Object?>[0.26, 0.04]),
        _errorAt<OutOfDomain>(widthMinPath),
      );
      expect(
        _errorWith('difficulty', 'windowWidthMinRange', <Object?>[0.21, 0.10]),
        _errorAt<OutOfDomain>(widthMinPath),
      );
    });

    test('widest window wider than the bounds at d=0 → OutOfDomain', () {
      expect(
        _errorWith('difficulty', 'windowWidthMaxRange', <Object?>[0.26, 0.09]),
        _errorAt<OutOfDomain>(widthMaxPath),
      );
    });

    test('bounds narrowed below the widest window → OutOfDomain', () {
      expect(
        _errorWith('difficulty', 'windowBounds', <Object?>[0.70, 0.90]),
        _errorAt<OutOfDomain>(widthMaxPath),
      );
    });

    test('telegraph not shorter than interval at d=1 → OutOfDomain', () {
      expect(
        _errorWith('difficulty', 'flareUpTelegraphRangeSec', <Object?>[
          0.9,
          1.6,
        ]),
        _errorAt<OutOfDomain>(telegraphPath),
      );
    });

    test('telegraph not shorter than interval at d=0 → OutOfDomain', () {
      expect(
        _errorWith('difficulty', 'flareUpTelegraphRangeSec', <Object?>[
          4.2,
          0.35,
        ]),
        _errorAt<OutOfDomain>(telegraphPath),
      );
    });

    test(
      'minRoundDurationMs just below the shortest round limit is accepted',
      () {
        // Shortest limit in the asset: 5.5 s (d=1).
        expect(
          GameConfig.fromJson(
            _jsonWith('antiCheat', 'minRoundDurationMs', 5499),
          ),
          isA<ConfigParsed>(),
        );
      },
    );

    test('pushCooldownMs equal to anti-cheat min interval is accepted', () {
      // maxPushCadenceHz = 8 → minimum interval 125 ms.
      expect(
        GameConfig.fromJson(_jsonWith('input', 'pushCooldownMs', 125)),
        isA<ConfigParsed>(),
      );
    });

    test('pushCooldownMs below anti-cheat min interval → OutOfDomain', () {
      expect(
        _errorWith('input', 'pushCooldownMs', 124),
        _errorAt<OutOfDomain>('input.pushCooldownMs'),
      );
    });

    test(
      'cadence limit lowered below cooldown rate → OutOfDomain on input',
      () {
        // 3 Hz → 333 ms > the asset's 250 ms cooldown.
        expect(
          _errorWith('antiCheat', 'maxPushCadenceHz', 3),
          _errorAt<OutOfDomain>('input.pushCooldownMs'),
        );
      },
    );

    test('minRoundDurationMs equal to the round limit → OutOfDomain', () {
      expect(
        _errorWith('antiCheat', 'minRoundDurationMs', 5500),
        _errorAt<OutOfDomain>('antiCheat.minRoundDurationMs'),
      );
    });

    test(
      'round limit shrunk below minRoundDurationMs → OutOfDomain on antiCheat',
      () {
        expect(
          _errorWith('difficulty', 'roundTimeLimitRangeSec', <Object?>[
            11.0,
            0.5,
          ]),
          _errorAt<OutOfDomain>('antiCheat.minRoundDurationMs'),
        );
      },
    );
  });

  group('grease section', () {
    test('bundled asset parses the D-034 starting values', () {
      final config = _configOf(_validJson());

      expect(config.grease.igniteAfterSec, 1.25);
      expect(config.grease.soakDecayPerSec, 2.0);
      expect(config.grease.fireRampSec, 0.05);
      expect(config.grease.burnoutSec, 1.5);
      expect(config.grease.dripScaleRange, const Range(1.0, 1.25));
      expect(config.grease.heatMultiplierRange, const Range(3.0, 3.5));
      expect(config.grease.combinedHeatMultiplierCap, 6.5);
      expect(config.juice.greaseSparkCount, 14);
      expect(config.juice.greaseFlashSizeM, 3.0);
      expect(config.juice.greaseFlamesPerSec, 25.0);
    });

    test('missing section → MissingField', () {
      final json = _validJson()..remove('grease');

      expect(
        _errorOf(GameConfig.fromJson(json)),
        _errorAt<MissingField>('grease'),
      );
    });

    for (final (key, value) in <(String, Object?)>[
      ('igniteAfterSec', 0.0),
      ('soakDecayPerSec', -0.1),
      ('fireRampSec', 0.0),
      ('burnoutSec', 0.0),
    ]) {
      test('$key = $value → OutOfDomain', () {
        expect(
          _errorWith('grease', key, value),
          _errorAt<OutOfDomain>('grease.$key'),
        );
      });
    }

    test('soakDecayPerSec = 0 is allowed (grease never soaks away)', () {
      final config = _configOf(_jsonWith('grease', 'soakDecayPerSec', 0.0));

      expect(config.grease.soakDecayPerSec, 0.0);
    });

    test('zero drip scale → OutOfDomain at the offending end', () {
      expect(
        _errorWith('grease', 'dripScaleRange', <Object?>[1.0, 0.0]),
        _errorAt<OutOfDomain>('grease.dripScaleRange[1]'),
      );
    });

    test('heat multiplier below 1 (cooling grease) → OutOfDomain', () {
      expect(
        _errorWith('grease', 'heatMultiplierRange', <Object?>[0.9, 2.0]),
        _errorAt<OutOfDomain>('grease.heatMultiplierRange[0]'),
      );
    });

    test('heat multiplier 1 at both ends is allowed (harmless grease)', () {
      final config = _configOf(
        _jsonWith('grease', 'heatMultiplierRange', <Object?>[1.0, 1.0]),
      );

      expect(config.grease.heatMultiplierRange, const Range(1.0, 1.0));
    });

    test('cap below the strongest grease multiplier → OutOfDomain', () {
      final json = _jsonWith('grease', 'combinedHeatMultiplierCap', 3.5);
      _section(json, 'grease')['heatMultiplierRange'] = <Object?>[3.6, 1.5];

      expect(
        _errorOf(GameConfig.fromJson(json)),
        _errorAt<OutOfDomain>('grease.combinedHeatMultiplierCap'),
      );
    });

    /// Weak grease, so only the flare rule can reject the cap.
    Map<String, Object?> weakGreaseWithCap(double cap) {
      final json = _jsonWith('grease', 'combinedHeatMultiplierCap', cap);
      _section(json, 'grease')['heatMultiplierRange'] = <Object?>[1.5, 2.0];
      return json;
    }

    test('cap below the flare multiplier → OutOfDomain on grease', () {
      expect(
        _errorOf(GameConfig.fromJson(weakGreaseWithCap(3.3))),
        _errorAt<OutOfDomain>('grease.combinedHeatMultiplierCap'),
      );
    });

    test('cap equal to the flare multiplier is allowed', () {
      final config = _configOf(weakGreaseWithCap(3.4));

      expect(config.grease.combinedHeatMultiplierCap, 3.4);
    });

    test('negative greaseSparkCount → OutOfDomain', () {
      expect(
        _errorWith('juice', 'greaseSparkCount', -1),
        _errorAt<OutOfDomain>('juice.greaseSparkCount'),
      );
    });
  });

  group('feedback section', () {
    test('bundled asset parses the R-024 values', () {
      final feedback = _configOf(_validJson()).feedback;

      expect(feedback.dangerHeatRatio, 2.5);
      expect(feedback.dangerTimeLeftSec, 1.5);
      expect(feedback.windowPulseHz, 2.5);
      expect(feedback.dangerPulseHz, 5.0);
      expect(feedback.summaryIntroSec, 0.25);
    });

    test('missing section → MissingField (old live/cache rejected)', () {
      final json = _validJson()..remove('feedback');

      expect(
        _errorOf(GameConfig.fromJson(json)),
        _errorAt<MissingField>('feedback'),
      );
    });

    for (final (key, value) in <(String, Object?)>[
      ('dangerHeatRatio', 0.0),
      ('dangerTimeLeftSec', -0.1),
      ('windowPulseHz', 0.0),
      ('dangerPulseHz', 0.0),
      ('summaryIntroSec', -0.01),
    ]) {
      test('$key = $value → OutOfDomain', () {
        expect(
          _errorWith('feedback', key, value),
          _errorAt<OutOfDomain>('feedback.$key'),
        );
      });
    }

    test('summary intro longer than the retry lock is allowed', () {
      final json = _jsonWith('feedback', 'summaryIntroSec', 0.6);
      _section(json, 'round')['retryLockSec'] = 0.0;

      expect(_configOf(json).feedback.summaryIntroSec, 0.6);
    });

    test('no intro and no time danger (both 0) are allowed', () {
      final json = _jsonWith('feedback', 'summaryIntroSec', 0.0);
      _section(json, 'feedback')['dangerTimeLeftSec'] = 0.0;

      final feedback = _configOf(json).feedback;
      expect(feedback.summaryIntroSec, 0.0);
      expect(feedback.dangerTimeLeftSec, 0.0);
    });
  });

  group('audio section', () {
    test('bundled asset parses the R-025 values', () {
      final audio = _configOf(_validJson()).audio;

      expect(audio.musicVolume, 0.65);
      expect(audio.sfxVolume, 0.95);
      expect(audio.maxVoicesPerCue, 3);
      expect(audio.fireMinGapSec, 0.35);
      expect(audio.dripsPerSecAtBaseHeat, 1.2);
      expect(audio.maxDripsPerSec, 4.0);
    });

    test('missing section → MissingField (old live/cache rejected)', () {
      final json = _validJson()..remove('audio');

      expect(
        _errorOf(GameConfig.fromJson(json)),
        _errorAt<MissingField>('audio'),
      );
    });

    test('missing field → MissingField with its path', () {
      final json = _validJson();
      _section(json, 'audio').remove('maxVoicesPerCue');

      expect(
        _errorOf(GameConfig.fromJson(json)),
        _errorAt<MissingField>('audio.maxVoicesPerCue'),
      );
    });

    for (final (key, value) in <(String, Object?)>[
      ('musicVolume', -0.01),
      ('musicVolume', 1.01),
      ('sfxVolume', -0.01),
      ('sfxVolume', 1.01),
      ('maxVoicesPerCue', 0),
      ('fireMinGapSec', -0.01),
      ('dripsPerSecAtBaseHeat', 0.0),
      ('maxDripsPerSec', 0.0),
    ]) {
      test('$key = $value → OutOfDomain', () {
        expect(
          _errorWith('audio', key, value),
          _errorAt<OutOfDomain>('audio.$key'),
        );
      });
    }

    test('fractional voice count → WrongType', () {
      expect(
        _errorWith('audio', 'maxVoicesPerCue', 2.5),
        _errorAt<WrongType>('audio.maxVoicesPerCue'),
      );
    });

    test('volume bounds 0 and 1 and no fire gap are allowed', () {
      final json = _jsonWith('audio', 'musicVolume', 0.0);
      _section(json, 'audio')
        ..['sfxVolume'] = 1.0
        ..['fireMinGapSec'] = 0.0;

      final audio = _configOf(json).audio;
      expect(audio.musicVolume, 0.0);
      expect(audio.sfxVolume, 1.0);
      expect(audio.fireMinGapSec, 0.0);
    });

    test('drip cap below the base rate → OutOfDomain on the cap', () {
      final json = _jsonWith('audio', 'maxDripsPerSec', 1.0);
      _section(json, 'audio')['dripsPerSecAtBaseHeat'] = 1.2;

      expect(
        _errorOf(GameConfig.fromJson(json)),
        _errorAt<OutOfDomain>('audio.maxDripsPerSec'),
      );
    });

    test('drip cap equal to the base rate is allowed', () {
      final json = _jsonWith('audio', 'maxDripsPerSec', 1.2);

      expect(_configOf(json).audio.maxDripsPerSec, 1.2);
    });
  });
}
