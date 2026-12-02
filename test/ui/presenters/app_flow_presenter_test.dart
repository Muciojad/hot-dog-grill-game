import 'package:flutter_test/flutter_test.dart';
import 'package:hot_dog_grill/core/simulation/game_event.dart';
import 'package:hot_dog_grill/core/simulation/round_rules.dart';
import 'package:hot_dog_grill/core/state/app_state.dart';
import 'package:hot_dog_grill/ui/presenters/app_flow_presenter.dart';

import 'fake_run.dart';

void main() {
  late int plays;
  late int retries;
  late AppFlowPresenter flow;

  setUp(() {
    plays = 0;
    retries = 0;
    flow = AppFlowPresenter(onPlay: () => plays++, onRetry: () => retries++);
  });

  tearDown(() => flow.dispose());

  void fail(FailReason reason, {int streak = 0}) =>
      flow.onRunTick(FakeRun(streak: streak), [RunFailed(reason)]);

  test('starts in the menu with the run paused', () {
    expect(flow.state.value, const StartMenu());
    expect(flow.isRunning, isFalse);
  });

  test('Push in the menu plays and locks the input choice once', () {
    flow.onIdlePush();

    expect(flow.state.value, const Playing());
    expect(flow.isRunning, isTrue);
    expect(plays, 1);
    expect(retries, 0);
  });

  test('PLAY while already playing changes nothing', () {
    flow
      ..play()
      ..play()
      ..onIdlePush();

    expect(plays, 1);
    expect(flow.state.value, const Playing());
  });

  test('RunFailed ends the run with the session streak and reason', () {
    flow.play();
    fail(FailReason.burnt, streak: 3);

    expect(
      flow.state.value,
      const RunSummary(streak: 3, reason: FailReason.burnt),
    );
    expect(flow.isRunning, isFalse);
  });

  test('every fail reason reaches the summary', () {
    for (final reason in FailReason.values) {
      flow.play();
      fail(reason);
      expect(flow.state.value, RunSummary(streak: 0, reason: reason));
      flow.retry();
    }
  });

  test('Push on the summary retries and restarts the run once', () {
    flow.play();
    fail(FailReason.timeout);
    flow.onIdlePush();

    expect(flow.state.value, const Playing());
    expect(retries, 1);
    expect(plays, 1, reason: 'retry must not lock the input again');
  });

  test('retry outside the summary does not restart the run', () {
    flow.retry();
    flow.play();
    flow.retry();

    expect(retries, 0);
    expect(flow.state.value, const Playing());
  });

  test('RunFailed in the menu is ignored', () {
    fail(FailReason.burnt, streak: 2);

    expect(flow.state.value, const StartMenu());
  });

  test('a second RunFailed in the same frame keeps the first result', () {
    flow.play();
    flow.onRunTick(FakeRun(streak: 4), const [
      RunFailed(FailReason.undercooked),
      RunFailed(FailReason.burnt),
    ]);

    expect(
      flow.state.value,
      const RunSummary(streak: 4, reason: FailReason.undercooked),
    );
  });

  test('other events while playing keep the run going', () {
    flow.play();
    flow.onRunTick(FakeRun(streak: 1), const [
      Packed(1),
      SausageSpawned(2),
      EnteredGoldenWindow(),
    ]);

    expect(flow.state.value, const Playing());
  });

  test('side effect runs before listeners see the new state', () {
    final seenRetries = <int>[];
    flow.play();
    fail(FailReason.burnt);
    flow.state.addListener(() => seenRetries.add(retries));

    flow.retry();

    expect(seenRetries, [1]);
  });
}
