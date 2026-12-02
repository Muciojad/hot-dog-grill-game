import 'package:flutter_test/flutter_test.dart';
import 'package:hot_dog_grill/game/juice/particle_budget.dart';

void main() {
  ParticleBudget budget({int particles = 20, int emitters = 3}) =>
      ParticleBudget(maxParticles: particles, maxEmitters: emitters);

  test('request within the free pool is granted in full', () {
    final b = budget();
    expect(b.reserve(12), 12);
    expect(b.liveParticles, 12);
    expect(b.liveEmitters, 1);
  });

  test('request over the free pool is trimmed to what is left', () {
    final b = budget()..reserve(15);
    expect(b.reserve(10), 5);
    expect(b.liveParticles, 20);
  });

  test('full pool grants nothing and takes no emitter slot', () {
    final b = budget()..reserve(20);
    expect(b.reserve(1), 0);
    expect(b.liveEmitters, 1);
  });

  test('emitter limit blocks emission even with particles left', () {
    final b = budget(emitters: 2)
      ..reserve(1)
      ..reserve(1);
    expect(b.reserve(1), 0);
    expect(b.liveParticles, 2);
  });

  test('zero or negative request grants nothing', () {
    final b = budget();
    expect(b.reserve(0), 0);
    expect(b.reserve(-4), 0);
    expect(b.liveEmitters, 0);
  });

  test('release frees particles and the emitter slot for reuse', () {
    final b = budget(emitters: 1);
    final granted = b.reserve(20);
    b.release(granted);
    expect(b.liveParticles, 0);
    expect(b.liveEmitters, 0);
    expect(b.reserve(8), 8);
  });

  test('counters never go negative on an extra or oversized release', () {
    final b = budget()
      ..reserve(3)
      ..release(30)
      ..release(5);
    expect(b.liveParticles, 0);
    expect(b.liveEmitters, 0);
  });

  group('share (trails leave room for bursts)', () {
    test('trail grant stops at its share of the particle pool', () {
      final b = budget(emitters: 10);
      expect(b.reserve(15, share: 0.5), 10);
      expect(b.reserve(1, share: 0.5), 0);
    });

    test('trail grant stops at its share of emitters', () {
      final b = budget(particles: 100, emitters: 4)
        ..reserve(1, share: 0.5)
        ..reserve(1, share: 0.5);
      expect(b.reserve(1, share: 0.5), 0);
    });

    test('a burst still gets the rest when trails hit their share', () {
      final b = budget(emitters: 4)
        ..reserve(10, share: 0.5)
        ..reserve(5, share: 0.5);
      expect(b.reserve(8), 8);
    });

    test('bursts already over the share block further trails', () {
      final b = budget(emitters: 10)..reserve(15);
      expect(b.reserve(3, share: 0.5), 0);
      expect(b.liveEmitters, 1);
    });

    test('tiny limits still leave trails one slot', () {
      final b = budget(particles: 1, emitters: 1);
      expect(b.reserve(3, share: 0.5), 1);
      expect(b.reserve(1), 0);
    });

    test('mixed trail and burst traffic never exceeds the limits', () {
      final b = budget(particles: 30, emitters: 5);
      final grants = <int>[];
      for (var i = 0; i < 40; i++) {
        final g = i.isEven ? b.reserve(7, share: 0.6) : b.reserve(11);
        if (g > 0) grants.add(g);
        if (i % 3 == 0 && grants.isNotEmpty) b.release(grants.removeAt(0));
        expect(b.liveParticles, inInclusiveRange(0, 30));
        expect(b.liveEmitters, inInclusiveRange(0, 5));
      }
    });

    test('share 0 grants nothing; share above 1 acts as 1', () {
      final b = budget();
      expect(b.reserve(5, share: 0), 0);
      expect(b.reserve(30, share: 2), 20);
    });
  });

  test('release of a zero grant changes nothing', () {
    final b = budget()..reserve(4);
    b.release(0);
    expect(b.liveParticles, 4);
    expect(b.liveEmitters, 1);
  });
}
