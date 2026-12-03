import 'package:flutter_test/flutter_test.dart';
import 'package:hot_dog_grill/core/simulation/game_event.dart';
import 'package:hot_dog_grill/core/simulation/round_rules.dart';
import 'package:hot_dog_grill/game/juice/vfx_cue.dart';

void main() {
  group('JuiceDirector.cuesFor', () {
    test('flare burst → sparks at the zone and a camera shake', () {
      expect(JuiceDirector.cuesFor([const FlareActiveStarted(0.5)]), const [
        FlareSparks(0.5),
        CameraShake(),
      ]);
    });

    test('grease ignition → flash and sparks there plus a camera shake', () {
      expect(JuiceDirector.cuesFor([const GreaseIgnited(-0.25)]), const [
        GreaseFlare(-0.25),
        CameraShake(),
      ]);
    });

    test('flare telegraph plays nothing (the coal shader shows it)', () {
      expect(
        JuiceDirector.cuesFor([const FlareTelegraphStarted(-0.3)]),
        isEmpty,
      );
    });

    test('pack → shimmer off + hitstop, without the landing burst', () {
      final cues = JuiceDirector.cuesFor([const Packed(3)]);
      expect(cues, const [GoldenShimmer(on: false), Hitstop()]);
    });

    test('entering the golden window turns the shimmer on', () {
      expect(JuiceDirector.cuesFor([const EnteredGoldenWindow()]), const [
        GoldenShimmer(on: true),
      ]);
    });

    for (final event in <GameEvent>[
      const LeftGoldenWindow(),
      const SausageSpawned(2),
      const Packed(1),
      const RunFailed(FailReason.timeout),
    ]) {
      test('$event turns the shimmer off', () {
        expect(
          JuiceDirector.cuesFor([event]),
          contains(const GoldenShimmer(on: false)),
        );
      });
    }

    test('each failure reason has its own effect', () {
      expect(
        JuiceDirector.cuesFor([const RunFailed(FailReason.burnt)]),
        contains(const SmokeBurst()),
      );
      expect(
        JuiceDirector.cuesFor([const RunFailed(FailReason.undercooked)]),
        contains(const SteamPuff()),
      );
      expect(
        JuiceDirector.cuesFor([const RunFailed(FailReason.timeout)]),
        contains(const CameraShake()),
      );
    });

    test('burnt failure does not also puff steam', () {
      expect(
        JuiceDirector.cuesFor([const RunFailed(FailReason.burnt)]),
        isNot(contains(const SteamPuff())),
      );
    });

    test('several events in one frame keep their order', () {
      final cues = JuiceDirector.cuesFor([
        const Packed(4),
        const SausageSpawned(5),
        const FlareActiveStarted(-1),
      ]);
      expect(cues, const [
        GoldenShimmer(on: false),
        Hitstop(),
        GoldenShimmer(on: false),
        FlareSparks(-1),
        CameraShake(),
      ]);
    });

    test('no events → no cues', () {
      expect(JuiceDirector.cuesFor(const []), isEmpty);
    });
  });
}
