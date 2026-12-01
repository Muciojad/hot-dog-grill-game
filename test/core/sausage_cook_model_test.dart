import 'package:flutter_test/flutter_test.dart';
import 'package:hot_dog_grill/core/difficulty/round_params.dart';
import 'package:hot_dog_grill/core/simulation/round_rules.dart';
import 'package:hot_dog_grill/core/simulation/sausage_cook_model.dart';

// Wartości dobrane tak, by granice były dokładnie reprezentowalne w double
// (0.5 * 1.5 == 0.75, 0.5 * 1.75 == 0.875) — testy `==` granic są uczciwe.
const _rate = 0.5;
const _min = 0.75;
const _max = 0.875;
const _limit = 8.0;
const _eps = 1e-9;
const _inWindow = 0.8;

RoundRules _rules() => RoundRules(
  const RoundParams(
    targetMin: _min,
    targetMax: _max,
    timeLimitSec: _limit,
    noiseSpeed: 0.1,
    linearDamping: 1.0,
    flare: FlaresDisabled(),
  ),
);

void main() {
  group('SausageCookModel', () {
    late SausageCookModel model;
    setUp(() => model = SausageCookModel(baseCookRate: _rate));

    test('starts raw at zero doneness', () {
      expect(model.doneness, 0);
      expect(model.gradeFor(_min, _max), CookGrade.raw);
    });

    test('cook adds heat * rate * dt', () {
      model.cook(2.0, 0.25);
      expect(model.doneness, closeTo(0.25, 1e-12));
    });

    test('zero dt and zero heat (cold zone) do not cook', () {
      model.cook(3.0, 0);
      model.cook(0, 5.0);
      expect(model.doneness, 0);
    });

    test('one large dt equals many small steps and is not capped', () {
      final stepped = SausageCookModel(baseCookRate: _rate);
      for (var i = 0; i < 1000; i++) {
        stepped.cook(1.0, 0.01);
      }
      model.cook(1.0, 10.0);
      expect(model.doneness, closeTo(stepped.doneness, 1e-9));
      expect(model.doneness, greaterThan(1.2));
      expect(model.gradeFor(_min, _max), CookGrade.burnt);
    });

    test('exactly targetMin after cooking is ideal', () {
      model.cook(1.0, 1.5);
      expect(model.doneness, _min);
      expect(model.gradeFor(_min, _max), CookGrade.ideal);
    });

    test('exactly targetMax after cooking is ideal', () {
      model.cook(1.0, 1.75);
      expect(model.doneness, _max);
      expect(model.gradeFor(_min, _max), CookGrade.ideal);
    });

    test('gradeOf boundaries: just below min raw, just above max burnt', () {
      expect(SausageCookModel.gradeOf(_min - _eps, _min, _max), CookGrade.raw);
      expect(SausageCookModel.gradeOf(_min, _min, _max), CookGrade.ideal);
      expect(SausageCookModel.gradeOf(_max, _min, _max), CookGrade.ideal);
      expect(
        SausageCookModel.gradeOf(_max + _eps, _min, _max),
        CookGrade.burnt,
      );
    });

    test('reset returns to raw', () {
      model.cook(1.0, 3.0);
      model.reset();
      expect(model.doneness, 0);
    });

    test('negative dt or heat trips the debug assert', () {
      expect(() => model.cook(1.0, -0.01), throwsA(isA<AssertionError>()));
      expect(() => model.cook(-0.1, 0.1), throwsA(isA<AssertionError>()));
    });
  });

  group('RoundRules', () {
    late RoundRules rules;
    setUp(() => rules = _rules());

    test('tick in window before limit stays ongoing and counts down', () {
      expect(rules.tick(3.0, _inWindow), const RoundOngoing());
      expect(rules.remainingSec, closeTo(5.0, 1e-12));
    });

    test('doneness above targetMax fails immediately as burnt', () {
      expect(
        rules.tick(0.016, _max + _eps),
        const RoundFailed(FailReason.burnt),
      );
    });

    test('doneness exactly targetMax on tick is not burnt', () {
      expect(rules.tick(0.016, _max), const RoundOngoing());
    });

    test('just before limit ongoing, reaching limit exactly is timeout', () {
      for (var i = 0; i < 15; i++) {
        expect(rules.tick(0.5, 0.1), const RoundOngoing());
      }
      expect(rules.tick(0.5, 0.1), const RoundFailed(FailReason.timeout));
      expect(rules.remainingSec, 0);
    });

    test(
      'one large dt past the limit is timeout, remaining never negative',
      () {
        expect(rules.tick(30.0, 0.1), const RoundFailed(FailReason.timeout));
        expect(rules.remainingSec, 0);
      },
    );

    test('burnt wins over timeout in the same tick', () {
      expect(rules.tick(30.0, 2.0), const RoundFailed(FailReason.burnt));
    });

    test('push below targetMin fails as undercooked', () {
      expect(
        rules.push(_min - _eps),
        const RoundFailed(FailReason.undercooked),
      );
    });

    test('push exactly at targetMin packs', () {
      expect(rules.push(_min), const RoundPacked());
    });

    test('push exactly at targetMax packs', () {
      expect(rules.push(_max), const RoundPacked());
    });

    test('push above targetMax fails as burnt', () {
      expect(rules.push(_max + _eps), const RoundFailed(FailReason.burnt));
    });

    test('push before tick in the timeout frame lets the player win', () {
      rules.tick(_limit - 0.01, _inWindow);
      expect(rules.push(_inWindow), const RoundPacked());
      expect(rules.tick(0.02, _inWindow), const RoundPacked());
    });

    test('outcome is terminal: later tick and push change nothing', () {
      rules.push(_min - _eps);
      final elapsed = rules.elapsedSec;
      expect(rules.tick(30.0, 2.0), const RoundFailed(FailReason.undercooked));
      expect(rules.push(_inWindow), const RoundFailed(FailReason.undercooked));
      expect(rules.elapsedSec, elapsed);
    });

    test('packed round ignores later burning', () {
      rules.push(_inWindow);
      expect(rules.tick(0.1, 5.0), const RoundPacked());
      expect(rules.outcome, const RoundPacked());
    });

    test('zero dt still detects burnt immediately', () {
      expect(rules.tick(0, _max + _eps), const RoundFailed(FailReason.burnt));
    });

    test('tick before push in the timeout frame: timeout wins', () {
      rules.tick(_limit - 0.01, _inWindow);
      expect(
        rules.tick(0.02, _inWindow),
        const RoundFailed(FailReason.timeout),
      );
      expect(rules.push(_inWindow), const RoundFailed(FailReason.timeout));
    });

    test('negative dt on tick trips the debug assert', () {
      expect(() => rules.tick(-0.01, 0.1), throwsA(isA<AssertionError>()));
    });
  });
}
