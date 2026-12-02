import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:hot_dog_grill/config/game_config.dart';
import 'package:hot_dog_grill/core/difficulty/difficulty_curve.dart';
import 'package:hot_dog_grill/core/simulation/run_session.dart';
import 'package:hot_dog_grill/core/simulation/sausage_cook_model.dart';
import 'package:hot_dog_grill/core/state/round_state.dart';

const _step = 0.02;

/// Only cell 8 lies under a sausage centered here.
const _cell8 = 0.0625;

Map<String, Object?> _assetJson() =>
    jsonDecode(File('assets/config/grill_config.json').readAsStringSync())
        as Map<String, Object?>;

GameConfig _parse(Map<String, Object?> json) =>
    switch (GameConfig.fromJson(json)) {
      ConfigParsed(:final config) => config,
      ConfigInvalid(:final error) => throw StateError('$error'),
    };

GameConfig _asset() => _parse(_assetJson());

/// Flat heat (1.0), no flares, golden window pinned to `[0.65, 0.90]`.
GameConfig _config({
  double cookRate = 0.01,
  double spawnSec = 0.5,
  double packSec = 0.35,
}) {
  final json = _assetJson();
  (json['heat']! as Map<String, Object?>)
    ..['noiseAmplitude'] = 0.0
    ..['baseHeat'] = 1.0
    ..['baseCookRate'] = cookRate
    ..['flareUpStartRound'] = 100;
  (json['difficulty']! as Map<String, Object?>)
    ..['windowWidthMinRange'] = <Object?>[0.25, 0.25]
    ..['windowWidthMaxRange'] = <Object?>[0.25, 0.25];
  (json['round']! as Map<String, Object?>)
    ..['spawnDurationSec'] = spawnSec
    ..['packAnimationSec'] = packSec;
  return _parse(json);
}

RunSession _session(GameConfig config) =>
    RunSession.fromGameConfig(config, math.Random(1));

List<GameEvent> _standFor(
  RunSession s,
  double seconds, {
  double x = _cell8,
  bool push = false,
}) {
  final events = <GameEvent>[];
  for (var t = 0.0; t < seconds - 1e-9; t += _step) {
    events.addAll(s.tick(_step, sausageX: x, push: push && t == 0));
  }
  return events;
}

Iterable<GreaseIgnited> _ignitions(List<GameEvent> events) =>
    events.whereType<GreaseIgnited>();

void _toGrilling(RunSession s) {
  for (var i = 0; i < 1000 && s.roundState is! Grilling; i++) {
    s.tick(_step, sausageX: _cell8);
  }
}

void main() {
  group('ignition events', () {
    test('standing while grilling ignites once, at the cell under it', () {
      final s = _session(_config());
      _toGrilling(s);
      final events = _standFor(s, 4);

      expect(_ignitions(events), [const GreaseIgnited(_cell8)]);
      expect(s.heatCells[8], greaterThan(1.0));
    });

    test('a rolling sausage emits no ignition', () {
      final s = _session(_config());
      _toGrilling(s);
      final events = <GameEvent>[];
      for (var x = -0.8; x <= 0.8; x += 0.4 * _step) {
        events.addAll(s.tick(_step, sausageX: x));
      }

      expect(_ignitions(events), isEmpty);
    });
  });

  group('no drip outside Grilling', () {
    test('a long spawn landing does not drip', () {
      final s = _session(_config(spawnSec: 3));
      final events = _standFor(s, 2.9);

      expect(s.roundState, isA<Spawning>());
      expect(_ignitions(events), isEmpty);
      expect(s.heatCells, everyElement(1.0));
    });

    test('a long pack flight does not drip', () {
      final s = _session(_config(cookRate: 1, packSec: 3));
      _toGrilling(s);
      _standFor(s, 0.66);
      _standFor(s, _step, push: true);
      expect(s.roundState, isA<Packing>());
      final events = _standFor(s, 2.9);

      expect(_ignitions(events), isEmpty);
      expect(s.heatCells, everyElement(1.0));
    });

    test('the failure reveal does not drip', () {
      final s = _session(_config());
      _toGrilling(s);
      _standFor(s, _step, push: true);
      expect(s.roundState, isA<Failed>());
      final events = _standFor(s, 3);

      expect(_ignitions(events), isEmpty);
      expect(s.heatCells, everyElement(1.0));
    });
  });

  group('puddle lifetime', () {
    test('a puddle outlives the packed sausage; restart wipes it', () {
      final s = _session(_config(cookRate: 0.5));
      _toGrilling(s);
      _standFor(s, 1.0);
      while (s.doneness < 0.66) {
        s.tick(_step, sausageX: _cell8);
      }
      final events = _standFor(s, 0.4, push: true);

      expect(events, contains(const SausageSpawned(2)));
      expect(s.heatCells[8], greaterThan(1.0));

      s.restart();
      expect(s.heatCells, everyElement(1.0));
    });
  });

  group('strength over the run', () {
    test('grows from the start values to the cap and never beyond', () {
      final config = _asset();
      final grease = config.grease;
      final curve = DifficultyCurve.fromGameConfig(config, math.Random(0));

      final first = curve.paramsFor(1).grease;
      expect(first.dripScale, grease.dripScaleRange.start);
      expect(first.heatMultiplier, grease.heatMultiplierRange.start);

      final full = curve
          .paramsFor(config.difficulty.maxRoundForFullScale + 1)
          .grease;
      expect(full.dripScale, closeTo(grease.dripScaleRange.end, 1e-12));
      expect(
        full.heatMultiplier,
        closeTo(grease.heatMultiplierRange.end, 1e-12),
      );

      for (var round = 1; round <= 200; round++) {
        final g = curve.paramsFor(round).grease;
        expect(
          g.heatMultiplier,
          lessThanOrEqualTo(grease.heatMultiplierRange.end),
        );
        expect(g.dripScale, lessThanOrEqualTo(grease.dripScaleRange.end));
      }
    });

    test('a curve without grease config gives inert grease', () {
      final config = _asset();
      final curve = DifficultyCurve(
        difficulty: config.difficulty,
        flareUpStartRound: config.heat.flareUpStartRound,
        random: math.Random(0),
      );

      expect(curve.paramsFor(40).grease, GreaseStrength.inert);
    });
  });

  group('balance', () {
    test(
      'narrowest window stays hittable on a burning cell at cap and base heat',
      () {
        // Base heat, not peak noise: standing in fire is meant to punish, so
        // only an average burning cell must still leave a Push window.
        final config = _asset();
        final heat =
            config.heat.baseHeat * config.grease.heatMultiplierRange.end;
        final width = config.difficulty.windowWidthMinRange.end;
        final targetMax = config.difficulty.windowBounds.end;
        final targetMin = targetMax - width;
        final cook = SausageCookModel(baseCookRate: config.heat.baseCookRate);

        var framesInWindow = 0;
        while (cook.doneness <= targetMax) {
          cook.cook(heat, 1 / 60);
          if (cook.doneness >= targetMin && cook.doneness <= targetMax) {
            framesInWindow++;
          }
        }

        expect(framesInWindow, greaterThanOrEqualTo(4));
      },
    );
  });
}
