import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hot_dog_grill/core/feedback/feedback_policy.dart';
import 'package:hot_dog_grill/core/feedback/haptics.dart';
import 'package:hot_dog_grill/core/input/controller_feedback_sink.dart';
import 'package:hot_dog_grill/core/input/controller_input_source.dart';
import 'package:hot_dog_grill/core/input/input_source_selector.dart';
import 'package:hot_dog_grill/core/simulation/game_event.dart';
import 'package:hot_dog_grill/core/simulation/round_rules.dart';
import 'package:hot_dog_grill/core/state/app_state.dart';
import 'package:hot_dog_grill/ui/presenters/controller_feedback_presenter.dart';

import 'fake_run.dart';

final class _FakeSink implements ControllerFeedbackSink {
  @override
  InputKind activeInput = InputKind.virtual;
  final List<ControllerFeedbackState> sent = [];
  Object? failWith;

  /// While set, every write waits for it.
  Completer<void>? gate;

  @override
  Future<void> sendFeedback(ControllerFeedbackState state) async {
    sent.add(state);
    await gate?.future;
    final error = failWith;
    if (error != null) throw error;
  }
}

final class _FakeHaptics implements HapticsPort {
  final List<HapticCue> played = [];

  @override
  void play(HapticCue cue) => played.add(cue);
}

void main() {
  late ValueNotifier<AppState> flow;
  late FakeRun run;
  late _FakeSink sink;
  late _FakeHaptics haptics;
  late ControllerFeedbackPresenter presenter;

  setUp(() {
    flow = ValueNotifier(const StartMenu());
    run = FakeRun();
    sink = _FakeSink();
    haptics = _FakeHaptics();
    presenter = ControllerFeedbackPresenter(
      flow: flow,
      run: run,
      policy: const FeedbackPolicy(dangerHeat: 2.5, dangerTimeLeftSec: 1.5),
      sink: sink,
      haptics: haptics,
    );
  });

  tearDown(() => flow.dispose());

  test('nothing is sent before the first loop step', () {
    expect(sink.sent, isEmpty);
  });

  test('same state over many ticks is sent once', () {
    flow.value = const Playing();
    for (var i = 0; i < 5; i++) {
      presenter
        ..advance(1 / 60)
        ..onRunTick(run, const []);
    }

    expect(sink.sent, [ControllerFeedbackState.cooking]);
  });

  test('state changes are sent in order', () async {
    presenter.advance(1 / 60);
    await pumpEventQueue();
    flow.value = const Playing();
    presenter.onRunTick(run, const []);
    await pumpEventQueue();
    run.doneness = 0.8;
    presenter.onRunTick(run, const []);
    await pumpEventQueue();
    flow.value = const RunEnding(streak: 2, reason: FailReason.burnt);
    presenter.onRunTick(run, const [RunFailed(FailReason.burnt)]);
    await pumpEventQueue();
    flow.value = const RunSummary(streak: 2, reason: FailReason.burnt);
    presenter.advance(1 / 60);
    await pumpEventQueue();

    expect(sink.sent, [
      ControllerFeedbackState.idle,
      ControllerFeedbackState.cooking,
      ControllerFeedbackState.sweetSpot,
      ControllerFeedbackState.dangerOrBurnt,
      ControllerFeedbackState.idle,
    ]);
  });

  test('switching input resends the current state to the new source', () async {
    presenter.advance(1 / 60);
    sink.activeInput = InputKind.bleController;
    presenter.advance(1 / 60);
    await pumpEventQueue();

    expect(sink.sent, [
      ControllerFeedbackState.idle,
      ControllerFeedbackState.idle,
    ]);
  });

  test('failed send is retried on the next step', () async {
    sink.failWith = StateError('GATT busy');
    presenter.advance(1 / 60);
    await pumpEventQueue();
    sink.failWith = null;
    presenter.advance(1 / 60);
    await pumpEventQueue();
    presenter.advance(1 / 60);

    expect(sink.sent, [
      ControllerFeedbackState.idle,
      ControllerFeedbackState.idle,
    ]);
  });

  test('a slow write is never overtaken; pending states collapse', () async {
    sink.gate = Completer<void>();
    presenter.advance(1 / 60);
    flow.value = const Playing();
    presenter.onRunTick(run, const []);
    run.doneness = 0.8;
    presenter.onRunTick(run, const []);
    expect(sink.sent, [ControllerFeedbackState.idle]);

    sink.gate!.complete();
    await pumpEventQueue();

    expect(sink.sent, [
      ControllerFeedbackState.idle,
      ControllerFeedbackState.sweetSpot,
    ]);
  });

  test('vibrates on run events when not on the BLE controller', () {
    flow.value = const Playing();
    presenter.onRunTick(run, const [Packed(1), GreaseIgnited(0)]);

    expect(haptics.played, [HapticCue.medium, HapticCue.light]);
  });

  test('no vibration while the BLE controller is played (user decision)', () {
    sink.activeInput = InputKind.bleController;
    flow.value = const Playing();
    presenter.onRunTick(run, const [Packed(1), RunFailed(FailReason.burnt)]);

    expect(haptics.played, isEmpty);
    expect(sink.sent, isNotEmpty);
  });
}
