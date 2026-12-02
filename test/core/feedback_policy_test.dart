import 'package:flutter_test/flutter_test.dart';
import 'package:hot_dog_grill/core/feedback/feedback_policy.dart';
import 'package:hot_dog_grill/core/feedback/haptics.dart';
import 'package:hot_dog_grill/core/input/controller_input_source.dart';
import 'package:hot_dog_grill/core/simulation/game_event.dart';
import 'package:hot_dog_grill/core/simulation/round_rules.dart';
import 'package:hot_dog_grill/core/state/app_state.dart';
import 'package:hot_dog_grill/core/state/round_state.dart';

import '../ui/presenters/fake_run.dart';

const _policy = FeedbackPolicy(dangerHeat: 2.5, dangerTimeLeftSec: 1.5);

ControllerFeedbackState _grilling({
  double doneness = 0.3,
  double heat = 1,
  double remainingSec = 5,
}) => _policy.stateFor(
  const Playing(),
  FakeRun(
    doneness: doneness,
    sausageHeat: heat,
    remainingSec: remainingSec,
    // roundParams() defaults: window [0.7, 0.85].
  ),
);

void main() {
  group('FeedbackPolicy screens', () {
    final run = FakeRun(doneness: 0.8, sausageHeat: 9);

    test('menu and summary are idle whatever the run shows', () {
      expect(
        _policy.stateFor(const StartMenu(), run),
        ControllerFeedbackState.idle,
      );
      expect(
        _policy.stateFor(
          const RunSummary(streak: 3, reason: FailReason.burnt),
          run,
        ),
        ControllerFeedbackState.idle,
      );
    });

    test('failure reveal is danger, even for a raw sausage', () {
      expect(
        _policy.stateFor(
          const RunEnding(streak: 0, reason: FailReason.undercooked),
          FakeRun(doneness: 0.1, sausageHeat: 0),
        ),
        ControllerFeedbackState.dangerOrBurnt,
      );
    });

    test('landing and packing are cooking, not danger on a hot spot', () {
      for (final round in const [Spawning(), Packing()]) {
        final hot = FakeRun(roundState: round, sausageHeat: 9, remainingSec: 0);
        expect(
          _policy.stateFor(const Playing(), hot),
          ControllerFeedbackState.cooking,
          reason: '$round',
        );
      }
    });
  });

  group('FeedbackPolicy grilling', () {
    test('plain cooking below the window', () {
      expect(_grilling(), ControllerFeedbackState.cooking);
    });

    test('window bounds are inclusive', () {
      expect(_grilling(doneness: 0.7), ControllerFeedbackState.sweetSpot);
      expect(_grilling(doneness: 0.85), ControllerFeedbackState.sweetSpot);
      expect(_grilling(doneness: 0.699), ControllerFeedbackState.cooking);
    });

    test('heat at the danger threshold is danger, just under is not', () {
      expect(_grilling(heat: 2.5), ControllerFeedbackState.dangerOrBurnt);
      expect(_grilling(heat: 2.49), ControllerFeedbackState.cooking);
    });

    test('time left at the threshold is danger, just above is not', () {
      expect(
        _grilling(remainingSec: 1.5),
        ControllerFeedbackState.dangerOrBurnt,
      );
      expect(_grilling(remainingSec: 1.51), ControllerFeedbackState.cooking);
    });

    test('golden window wins over danger (user decision)', () {
      expect(
        _grilling(doneness: 0.8, heat: 6, remainingSec: 0.2),
        ControllerFeedbackState.sweetSpot,
      );
    });

    test('NaN doneness or heat never reads as sweet spot or danger', () {
      expect(_grilling(doneness: double.nan), ControllerFeedbackState.cooking);
      expect(_grilling(heat: double.nan), ControllerFeedbackState.cooking);
    });
  });

  group('HapticDirector', () {
    test('maps each vibrating event, in order', () {
      expect(
        HapticDirector.cuesFor(const [
          FlareActiveStarted(0.2),
          Packed(4),
          GreaseIgnited(-0.5),
          RunFailed(FailReason.timeout),
        ]),
        [HapticCue.light, HapticCue.medium, HapticCue.light, HapticCue.heavy],
      );
    });

    test('quiet events give no cues', () {
      expect(
        HapticDirector.cuesFor(const [
          SausageSpawned(1),
          EnteredGoldenWindow(),
          LeftGoldenWindow(),
          FlareTelegraphStarted(0),
        ]),
        isEmpty,
      );
      expect(HapticDirector.cuesFor(const []), isEmpty);
    });
  });
}
