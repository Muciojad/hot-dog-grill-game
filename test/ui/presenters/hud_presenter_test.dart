import 'package:flutter_test/flutter_test.dart';
import 'package:hot_dog_grill/core/simulation/game_event.dart';
import 'package:hot_dog_grill/core/state/round_state.dart';
import 'package:hot_dog_grill/ui/presenters/hud_presenter.dart';

import 'fake_run.dart';

void main() {
  test('before the first tick the HUD shows the initial run', () {
    final hud = HudPresenter(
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
    final hud = HudPresenter(FakeRun());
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
    final hud = HudPresenter(FakeRun(remainingSec: -0.02));
    addTearDown(hud.dispose);

    expect(hud.state.value.secondsLeft, 0);
  });

  test('an unchanged run does not notify listeners', () {
    final run = FakeRun(doneness: 0.3, remainingSec: 5);
    final hud = HudPresenter(run);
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
    final hud = HudPresenter(FakeRun());
    addTearDown(hud.dispose);
    hud.onRunTick(FakeRun(doneness: 0.9, remainingSec: 1), const []);

    hud.onRunTick(
      FakeRun(roundState: const Spawning(), remainingSec: 10),
      const [SausageSpawned(1)],
    );

    expect(hud.state.value.doneness, 0);
    expect(hud.state.value.secondsLeft, 10);
  });
}
