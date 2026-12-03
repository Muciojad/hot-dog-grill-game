import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:hot_dog_grill/game/juice/particle_pool.dart';

bool _spawn(
  ParticlePool p, {
  double life = 1,
  double share = 1,
  double x = 0,
  double vx = 0,
  double drag = 0,
  ParticleKind kind = ParticleKind.puff,
}) => p.spawn(
  kind: kind,
  x: x,
  y: 0,
  vx: vx,
  vy: 0,
  lifeSec: life,
  size: 1,
  drag: drag,
  share: share,
);

void main() {
  test('a full pool drops new particles', () {
    final p = ParticlePool(3);
    for (var i = 0; i < 3; i++) {
      expect(_spawn(p), isTrue);
    }
    expect(_spawn(p), isFalse);
    expect(p.length, 3);
  });

  test('non-positive or NaN lifetime spawns nothing', () {
    final p = ParticlePool(3);
    expect(_spawn(p, life: 0), isFalse);
    expect(_spawn(p, life: -1), isFalse);
    expect(_spawn(p, life: double.nan), isFalse);
    expect(p.length, 0);
  });

  test('expired particles leave and free their slots', () {
    final p = ParticlePool(2);
    _spawn(p, life: 0.5);
    _spawn(p, life: 2);
    p.step(0.5);
    expect(p.length, 1);
    expect(p.life[0], 2);
    expect(_spawn(p), isTrue);
  });

  test('removal keeps the surviving particles intact', () {
    final p = ParticlePool(4);
    _spawn(p, life: 0.1, x: 1);
    _spawn(p, life: 5, x: 2, kind: ParticleKind.flame);
    _spawn(p, life: 0.1, x: 3);
    _spawn(p, life: 5, x: 4, kind: ParticleKind.spark);
    p.step(0.2);
    final survivors = {
      for (var i = 0; i < p.length; i++) p.originX[i]: p.kindAt(i),
    };
    expect(survivors, {2: ParticleKind.flame, 4: ParticleKind.spark});
    expect(p.age.sublist(0, p.length), everyElement(closeTo(0.2, 1e-6)));
  });

  test('zero, negative or NaN dt changes nothing', () {
    final p = ParticlePool(2);
    _spawn(p);
    p
      ..step(0)
      ..step(-1)
      ..step(double.nan);
    expect(p.age[0], 0);
    expect(p.length, 1);
  });

  test('without drag particles move linearly, with drag they settle', () {
    final p = ParticlePool(2);
    _spawn(p, vx: 2, life: 10);
    _spawn(p, vx: 2, drag: 4, life: 10);
    p.step(3);
    expect(p.xAt(0), closeTo(6, 1e-5));
    expect(p.xAt(1), closeTo(2 * (1 - math.exp(-12)) / 4, 1e-5));
    expect(p.xAt(1), lessThan(2 / 4));
  });

  test('a dt spike clears the pool and spawning still works after', () {
    final p = ParticlePool(5);
    for (var i = 0; i < 5; i++) {
      _spawn(p, life: 0.5 + i);
    }
    p.step(100);
    expect(p.length, 0);
    expect(_spawn(p), isTrue);
  });

  test('NaN share spawns nothing instead of throwing', () {
    final p = ParticlePool(3);
    expect(p.hasRoom(share: double.nan), isFalse);
    expect(_spawn(p, share: double.nan), isFalse);
  });

  test('progress runs from 0 towards 1 over the lifetime', () {
    final p = ParticlePool(1);
    _spawn(p, life: 2);
    expect(p.progress(0), 0);
    p.step(0.5);
    expect(p.progress(0), closeTo(0.25, 1e-6));
  });

  group('share (trails leave room for bursts)', () {
    test('trails stop at their share of the pool', () {
      final p = ParticlePool(20);
      var spawned = 0;
      while (_spawn(p, share: 0.5)) {
        spawned++;
      }
      expect(spawned, 10);
    });

    test('a burst still gets the rest when trails hit their share', () {
      final p = ParticlePool(20);
      while (_spawn(p, share: 0.5)) {}
      var burst = 0;
      while (_spawn(p)) {
        burst++;
      }
      expect(burst, 10);
    });

    test('bursts over the share block further trails', () {
      final p = ParticlePool(20);
      for (var i = 0; i < 15; i++) {
        _spawn(p);
      }
      expect(p.hasRoom(share: 0.5), isFalse);
      expect(p.hasRoom(), isTrue);
    });

    test('a tiny pool still leaves trails one slot', () {
      final p = ParticlePool(1);
      expect(_spawn(p, share: 0.5), isTrue);
      expect(_spawn(p), isFalse);
    });

    test('share 0 spawns nothing; share above 1 acts as 1', () {
      final p = ParticlePool(2);
      expect(_spawn(p, share: 0), isFalse);
      expect(_spawn(p, share: 2), isTrue);
      expect(_spawn(p, share: 2), isTrue);
      expect(_spawn(p, share: 2), isFalse);
    });
  });
}
