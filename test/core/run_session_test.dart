import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:hot_dog_grill/config/game_config.dart';
import 'package:hot_dog_grill/core/difficulty/difficulty_curve.dart';
import 'package:hot_dog_grill/core/simulation/round_rules.dart';
import 'package:hot_dog_grill/core/simulation/run_session.dart';
import 'package:hot_dog_grill/core/state/round_state.dart';

const _step = 0.02;

/// Asset with a flat heat field (`noiseAmplitude = 0`, `baseHeat = 1`) and
/// harmless grease (multiplier 1), so `doneness = cookRate · grilling time`
/// regardless of sausage position or standing time.
/// [fixedWindow] pins every golden window to the full `windowBounds`
/// (`[0.65, 0.90]`), independent of the random draw.
GameConfig _config({
  double cookRate = 0.16,
  int flareStartRound = 100,
  bool fixedWindow = false,
}) {
  final json = jsonDecode(
    File('assets/config/grill_config.json').readAsStringSync(),
  ) as Map<String, Object?>;
  (json['heat']! as Map<String, Object?>)
    ..['noiseAmplitude'] = 0.0
    ..['baseHeat'] = 1.0
    ..['baseCookRate'] = cookRate
    ..['flareUpStartRound'] = flareStartRound;
  (json['grease']! as Map<String, Object?>)['heatMultiplierRange'] = <Object?>[
    1.0,
    1.0,
  ];
  if (fixedWindow) {
    (json['difficulty']! as Map<String, Object?>)
      ..['windowWidthMinRange'] = <Object?>[0.25, 0.25]
      ..['windowWidthMaxRange'] = <Object?>[0.25, 0.25];
  }
  return switch (GameConfig.fromJson(json)) {
    ConfigParsed(:final config) => config,
    ConfigInvalid(:final error) => throw StateError('$error'),
  };
}

RunSession _session([GameConfig? config]) =>
    RunSession.fromGameConfig(config ?? _config(), math.Random(1));

/// Non-window params equal the curve's for [round]; the random golden
/// window lies within the bounds and the width band of that round's `d`.
void _expectParamsOfRound(RunSession s, GameConfig config, int round) {
  final curve = DifficultyCurve.fromGameConfig(config, math.Random(0));
  final expected = curve.paramsFor(round);
  final d = curve.difficultyFor(round);
  final difficulty = config.difficulty;
  final p = s.params;

  expect(p.timeLimitSec, expected.timeLimitSec);
  expect(p.noiseSpeed, expected.noiseSpeed);
  expect(p.linearDamping, expected.linearDamping);
  expect(p.flare, expected.flare);
  expect(p.targetMin, greaterThanOrEqualTo(difficulty.windowBounds.start));
  expect(p.targetMax, lessThanOrEqualTo(difficulty.windowBounds.end));
  expect(
    p.targetMax - p.targetMin,
    inInclusiveRange(
      difficulty.windowWidthMinRange.lerp(d) - 1e-9,
      difficulty.windowWidthMaxRange.lerp(d) + 1e-9,
    ),
  );
}

List<GameEvent> _tick(RunSession s, double dt, {bool push = false}) =>
    s.tick(dt, sausageX: 0, push: push);

/// Small steps until [until] or the time limit; returns all events.
List<GameEvent> _runUntil(
  RunSession s,
  bool Function() until, {
  double maxSec = 30,
}) {
  final events = <GameEvent>[];
  for (var t = 0.0; t < maxSec && !until(); t += _step) {
    events.addAll(_tick(s, _step));
  }
  return events;
}

List<GameEvent> _toGrilling(RunSession s) =>
    _runUntil(s, () => s.roundState is Grilling);

/// Grills into the golden window, packs, and waits for the next sausage.
List<GameEvent> _packOnce(RunSession s) => [
  ..._toGrilling(s),
  ..._runUntil(s, () => s.doneness >= s.params.targetMin),
  ..._tick(s, _step, push: true),
  ..._runUntil(s, () => s.roundState is Spawning),
];

void main() {
  final timing = _config().round;

  group('spawn', () {
    test('new session: round 1, Spawning, SausageSpawned(1) on first tick', () {
      final s = _session();

      expect(s.round, 1);
      expect(s.streak, 0);
      expect(s.roundState, const Spawning());
      expect(_tick(s, 0), [const SausageSpawned(1)]);
      expect(_tick(s, 0), isEmpty);
    });

    test('spawn lasts spawnDurationSec, then Grilling', () {
      final s = _session();

      _tick(s, timing.spawnDurationSec * 0.9);
      expect(s.roundState, const Spawning());
      _tick(s, timing.spawnDurationSec * 0.2);
      expect(s.roundState, const Grilling());
    });

    test('no cooking, no order timer and Push ignored while Spawning', () {
      final s = _session();
      _tick(s, 0);

      final events = _tick(s, timing.spawnDurationSec * 0.8, push: true);

      expect(events, isEmpty);
      expect(s.roundState, const Spawning());
      expect(s.doneness, 0);
      expect(s.remainingSec, s.params.timeLimitSec);
    });

    test('dt spike past spawn → Grilling, leftover dt is dropped', () {
      final s = _session();

      _tick(s, 5);

      expect(s.roundState, const Grilling());
      expect(s.doneness, 0);
      expect(s.remainingSec, s.params.timeLimitSec);
    });

    test('dt = 0 changes nothing', () {
      final s = _session();
      _toGrilling(s);
      _tick(s, 1);
      final doneness = s.doneness;
      final remaining = s.remainingSec;

      expect(_tick(s, 0), isEmpty);
      expect(s.doneness, doneness);
      expect(s.remainingSec, remaining);
      expect(s.roundState, const Grilling());
    });
  });

  group('success', () {
    test('EnteredGoldenWindow once, Push → Packed(1), next sausage fresh', () {
      final s = _session();
      _toGrilling(s);

      final cooking = _runUntil(s, () => s.doneness >= s.params.targetMin);
      final more = _runUntil(s, () => s.doneness >= s.params.targetMax - 0.02);
      expect(
        [...cooking, ...more].whereType<EnteredGoldenWindow>(),
        hasLength(1),
      );

      expect(_tick(s, _step, push: true), [const Packed(1)]);
      expect(s.roundState, const Packing());
      expect(s.streak, 1);

      expect(_tick(s, timing.packAnimationSec * 0.9), isEmpty);
      expect(_tick(s, timing.packAnimationSec * 0.2), [
        const SausageSpawned(2),
      ]);
      expect(s.round, 2);
      expect(s.roundState, const Spawning());
      expect(s.doneness, 0);
      expect(s.remainingSec, s.params.timeLimitSec);
    });

    test('Push ignored during Packing — no double pack', () {
      final s = _session();
      _toGrilling(s);
      _runUntil(s, () => s.doneness >= s.params.targetMin);
      _tick(s, _step, push: true);

      expect(_tick(s, timing.packAnimationSec * 0.5, push: true), isEmpty);
      expect(s.streak, 1);
      expect(s.roundState, const Packing());
    });

    test('streak counts packs; round N gets paramsFor(N)', () {
      final config = _config();
      final s = _session(config);

      final events = [
        _packOnce(s),
        _packOnce(s),
        _packOnce(s),
      ].expand((e) => e);

      expect(events.whereType<Packed>(), const [
        Packed(1),
        Packed(2),
        Packed(3),
      ]);
      expect(events.whereType<SausageSpawned>().last, const SausageSpawned(4));
      expect(s.streak, 3);
      expect(s.round, 4);
      _expectParamsOfRound(s, config, 4);
    });
  });

  group('failure', () {
    test('Push on raw sausage → RunFailed(undercooked)', () {
      final s = _session();
      _toGrilling(s);
      _tick(s, 1);

      expect(_tick(s, _step, push: true), [
        const RunFailed(FailReason.undercooked),
      ]);
      expect(s.roundState, const Failed(FailReason.undercooked));
    });

    test('overcooking → LeftGoldenWindow then RunFailed(burnt)', () {
      final s = _session();
      _toGrilling(s);

      final events = _runUntil(s, () => s.roundState is Failed);

      expect(events.whereType<EnteredGoldenWindow>(), hasLength(1));
      expect(events.sublist(events.length - 2), [
        const LeftGoldenWindow(),
        const RunFailed(FailReason.burnt),
      ]);
      expect(s.doneness, greaterThan(s.params.targetMax));
    });

    test('order time running out → RunFailed(timeout)', () {
      // 0.075/s → after 11.5 s doneness is 0.8625, inside [0.65, 0.90].
      final s = _session(_config(cookRate: 0.075, fixedWindow: true));
      _toGrilling(s);

      final events = _tick(s, s.params.timeLimitSec + 0.5);

      expect(events.last, const RunFailed(FailReason.timeout));
      expect(s.roundState, const Failed(FailReason.timeout));
    });

    test('Push in the timeout frame wins (push before tick, D-015)', () {
      final s = _session(_config(cookRate: 0.075, fixedWindow: true));
      _toGrilling(s);
      _tick(s, s.params.timeLimitSec - 0.1);

      expect(_tick(s, 0.2, push: true), [const Packed(1)]);
    });

    test('after failure every tick is a no-op', () {
      final s = _session();
      _toGrilling(s);
      _tick(s, 1);
      _tick(s, _step, push: true);
      final doneness = s.doneness;

      expect(_tick(s, 1, push: true), isEmpty);
      expect(_tick(s, 20), isEmpty);
      expect(s.roundState, const Failed(FailReason.undercooked));
      expect(s.doneness, doneness);
      expect(s.streak, 0);
    });

    test('after failure the coals keep drifting behind the reveal', () {
      final asset = GameConfig.parse(
        File('assets/config/grill_config.json').readAsStringSync(),
      );
      final s = _session((asset as ConfigParsed).config);
      _toGrilling(s);
      _tick(s, _step, push: true);
      expect(s.roundState, isA<Failed>());
      final before = List<double>.of(s.heatCells);

      expect(_tick(s, 1), isEmpty);
      expect(s.heatCells, isNot(equals(before)));
    });

    test('flares cycle on after failure but emit nothing, heat stays sane', () {
      final s = _session(_config(flareStartRound: 1));
      _toGrilling(s);
      _tick(s, _step, push: true);
      expect(s.roundState, isA<Failed>());

      final phases = <Type>{};
      for (var i = 0; i < 600; i++) {
        expect(_tick(s, _step * 2), isEmpty);
        phases.add(s.flarePhase.runtimeType);
        expect(s.sausageHeat, 0);
        for (final cell in s.heatCells) {
          expect(cell.isFinite && cell >= 0, isTrue, reason: 'cell $cell');
        }
      }
      expect(phases.length, greaterThan(1), reason: 'flare cycle must run');
    });
  });

  group('seeded replay', () {
    test('same seed → identical windows and heat over several sausages', () {
      final config = _config();
      final a = RunSession.fromGameConfig(config, math.Random(9));
      final b = RunSession.fromGameConfig(config, math.Random(9));

      for (var i = 0; i < 4; i++) {
        _packOnce(a);
        _packOnce(b);
        expect(a.params, b.params, reason: 'sausage #${a.round}');
        expect(a.heatCells, b.heatCells, reason: 'sausage #${a.round}');
      }
    });
  });

  group('restart', () {
    test(
      'resets streak, round, doneness and timer; emits SausageSpawned(1)',
      () {
        final config = _config();
        final s = _session(config);
        _packOnce(s);
        _packOnce(s);
        _toGrilling(s);
        _tick(s, 1);
        _tick(s, _step, push: true);
        expect(s.roundState, isA<Failed>());

        s.restart();

        expect(s.streak, 0);
        expect(s.round, 1);
        expect(s.roundState, const Spawning());
        expect(s.doneness, 0);
        _expectParamsOfRound(s, config, 1);
        expect(s.remainingSec, s.params.timeLimitSec);
        expect(_tick(s, 0), [const SausageSpawned(1)]);
      },
    );
  });

  group('restart edge cases', () {
    test('double restart mid-Packing → SausageSpawned(1) exactly once', () {
      final s = _session();
      _toGrilling(s);
      _runUntil(s, () => s.doneness >= s.params.targetMin);
      _tick(s, _step, push: true);
      expect(s.roundState, const Packing());

      s
        ..restart()
        ..restart();

      expect(_tick(s, 0), [const SausageSpawned(1)]);
      expect(s.roundState, const Spawning());
      expect(s.streak, 0);
    });

    test('restart inside golden window → next entry emits again', () {
      final s = _session();
      _toGrilling(s);
      final first = _runUntil(s, () => s.doneness >= s.params.targetMin);
      expect(first.whereType<EnteredGoldenWindow>(), hasLength(1));

      s.restart();
      _toGrilling(s);
      final second = _runUntil(s, () => s.doneness >= s.params.targetMin);

      expect(second.whereType<EnteredGoldenWindow>(), hasLength(1));
    });
  });

  group('flare events', () {
    test('Telegraph then Active, once per phase, same zone', () {
      // Round 1: interval 4.2 s, telegraph 0.9 s, active 1.1 s →
      // Telegraph @4.2, Active @5.1, Telegraph @8.4, Active @9.3.
      final s = _session(_config(cookRate: 0.01, flareStartRound: 1));

      final events = _runUntil(s, () => false, maxSec: 10)
          .where((e) => e is FlareTelegraphStarted || e is FlareActiveStarted)
          .toList();

      expect(events.map((e) => e.runtimeType), [
        FlareTelegraphStarted,
        FlareActiveStarted,
        FlareTelegraphStarted,
        FlareActiveStarted,
      ]);
      final first = events[0] as FlareTelegraphStarted;
      final second = events[1] as FlareActiveStarted;
      expect(second.zoneCenter, first.zoneCenter);
    });

    test('no flare events before flareUpStartRound', () {
      final s = _session(_config(cookRate: 0.01));

      final events = _runUntil(s, () => false, maxSec: 10);

      expect(
        events.where(
          (e) => e is FlareTelegraphStarted || e is FlareActiveStarted,
        ),
        isEmpty,
      );
    });
  });

  group('sausageHeat', () {
    GameConfig noisyConfig() => switch (GameConfig.fromJson(
      jsonDecode(File('assets/config/grill_config.json').readAsStringSync())
          as Map<String, Object?>,
    )) {
      ConfigParsed(:final config) => config,
      ConfigInvalid(:final error) => throw StateError('$error'),
    };

    test('is the heat that drove this tick\'s cooking', () {
      final config = noisyConfig();
      final s = _session(config);
      _toGrilling(s);
      final before = s.doneness;

      s.tick(_step, sausageX: -0.7);

      expect(s.sausageHeat, greaterThan(0));
      expect(
        s.doneness - before,
        closeTo(s.sausageHeat * config.heat.baseCookRate * _step, 1e-12),
      );
    });

    test('depends on where the sausage lies', () {
      final left = _session(noisyConfig());
      final right = _session(noisyConfig());
      _toGrilling(left);
      _toGrilling(right);

      left.tick(_step, sausageX: -0.8);
      right.tick(_step, sausageX: 0.8);

      expect(left.sausageHeat, isNot(closeTo(right.sausageHeat, 1e-6)));
    });

    test('is 0 while Spawning and after failure', () {
      final s = _session();
      _tick(s, _step);
      expect(s.roundState, const Spawning());
      expect(s.sausageHeat, 0);

      _toGrilling(s);
      _tick(s, _step);
      expect(s.sausageHeat, 1);

      _tick(s, _step, push: true);
      expect(s.roundState, const Failed(FailReason.undercooked));
      expect(s.sausageHeat, 0);
      _tick(s, _step);
      expect(s.sausageHeat, 0);
    });
  });

  group('invalid input', () {
    test('non-finite sausageX or negative dt → ArgumentError', () {
      final s = _session();
      _toGrilling(s);

      expect(() => s.tick(_step, sausageX: double.nan), throwsArgumentError);
      expect(
        () => s.tick(_step, sausageX: double.infinity),
        throwsArgumentError,
      );
      expect(() => s.tick(-_step, sausageX: 0), throwsArgumentError);
      expect(() => s.tick(double.nan, sausageX: 0), throwsArgumentError);
    });
  });
}
