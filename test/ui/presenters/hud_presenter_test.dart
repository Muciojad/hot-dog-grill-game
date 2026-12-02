import 'package:flutter_test/flutter_test.dart';
import 'package:hot_dog_grill/core/feedback/feedback_policy.dart';
import 'package:hot_dog_grill/core/simulation/game_event.dart';
import 'package:hot_dog_grill/core/simulation/round_rules.dart';
import 'package:hot_dog_grill/core/simulation/run_observer.dart';
import 'package:hot_dog_grill/core/state/round_state.dart';
import 'package:hot_dog_grill/ui/presenters/hud_presenter.dart';

import 'fake_run.dart';

const _policy = FeedbackPolicy(dangerHeat: 2.5, dangerTimeLeftSec: 1.5);

HudPresenter _hud(RunReadout initial) =>
    HudPresenter(initial, policy: _policy);

void main() {
  test('before the first tick the HUD shows the initial run', () {
    final hud = _hud(
      FakeRun(roundState: const Spawning(), remainingSec: 9),
    );
    addTearDown(hud.dispose);

    expect(
      hud.state.value,
      const HudUiState(
        secondsLeft: 9,
        doneness: 0,
        targetMin: 0.7,
        targetMax: 0.85,
      ),
    );
  });

  test('a tick maps timer, doneness and the golden window', () {
    final hud = _hud(FakeRun());
    addTearDown(hud.dispose);

    hud.onRunTick(
      FakeRun(
        doneness: 0.42,
        remainingSec: 3.5,
        params: roundParams(targetMin: 0.8, targetMax: 0.88),
      ),
      const [],
    );

    expect(
      hud.state.value,
      const HudUiState(
        secondsLeft: 3.5,
        doneness: 0.42,
        targetMin: 0.8,
        targetMax: 0.88,
      ),
    );
  });

  test('an overrun timer is shown as zero', () {
    final hud = _hud(FakeRun(remainingSec: -0.02));
    addTearDown(hud.dispose);

    expect(hud.state.value.secondsLeft, 0);
  });

  test('an unchanged run does not notify listeners', () {
    final run = FakeRun(doneness: 0.3, remainingSec: 5);
    final hud = _hud(run);
    addTearDown(hud.dispose);
    var notifications = 0;
    hud.state.addListener(() => notifications++);

    hud
      ..onRunTick(run, const [])
      ..onRunTick(run, const [Packed(1)]);
    expect(notifications, 0);

    run.doneness = 0.31;
    hud.onRunTick(run, const []);
    expect(notifications, 1);
  });

  test('a restarted run resets the bar and the timer', () {
    final hud = _hud(FakeRun());
    addTearDown(hud.dispose);
    hud.onRunTick(FakeRun(doneness: 0.9, remainingSec: 1), const []);

    hud.onRunTick(
      FakeRun(roundState: const Spawning(), remainingSec: 10),
      const [SausageSpawned(1)],
    );

    expect(hud.state.value.doneness, 0);
    expect(hud.state.value.secondsLeft, 10);
  });

  group('pulse flags', () {
    HudUiState flagsOf(FakeRun run) {
      final hud = _hud(run);
      addTearDown(hud.dispose);
      return hud.state.value;
    }

    test('grilling in the window, overheating and late are all flagged', () {
      final state = flagsOf(
        FakeRun(doneness: 0.7, sausageHeat: 2.5, remainingSec: 1.5),
      );

      expect(state.inWindow, isTrue);
      expect(state.overheating, isTrue);
      expect(state.runningOut, isTrue);
    });

    test('nothing pulses just outside every threshold', () {
      final state = flagsOf(
        FakeRun(doneness: 0.69, sausageHeat: 2.49, remainingSec: 1.51),
      );

      expect(state.inWindow, isFalse);
      expect(state.overheating, isFalse);
      expect(state.runningOut, isFalse);
    });

    test('nothing pulses outside grilling (landing, packing, failed)', () {
      for (final round in const [
        Spawning(),
        Packing(),
        Failed(FailReason.burnt),
      ]) {
        final state = flagsOf(
          FakeRun(
            roundState: round,
            doneness: 0.8,
            sausageHeat: 9,
            remainingSec: 0,
          ),
        );

        expect(
          [state.inWindow, state.overheating, state.runningOut],
          [false, false, false],
          reason: '$round',
        );
      }
    });
  });
}
