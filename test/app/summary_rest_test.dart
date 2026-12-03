import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hot_dog_grill/app/summary_rest.dart';
import 'package:hot_dog_grill/core/simulation/round_rules.dart';
import 'package:hot_dog_grill/core/state/app_state.dart';

void main() {
  const summary = RunSummary(streak: 3, reason: FailReason.burnt);
  late ValueNotifier<AppState> flow;
  late ValueNotifier<bool> retryReady;
  late List<bool> calls;
  late SummaryRest rest;

  setUp(() {
    flow = ValueNotifier(const Playing());
    retryReady = ValueNotifier(true);
    calls = [];
    rest = SummaryRest(
      flow: flow,
      retryReady: retryReady,
      onChanged: calls.add,
    );
  });

  tearDown(() {
    rest.dispose();
    flow.dispose();
    retryReady.dispose();
  });

  test('the loop keeps running outside the summary', () {
    flow.value = const StartMenu();
    flow.value = const RunEnding(streak: 3, reason: FailReason.burnt);

    expect(calls, [false]);
  });

  test('rests only after the retry lock is over', () {
    retryReady.value = false;
    flow.value = summary;
    expect(calls, [false]);

    retryReady.value = true;
    expect(calls, [false, true]);
  });

  test('retry wakes the loop', () {
    flow.value = summary;
    flow.value = const Playing();

    expect(calls, [false, true, false]);
  });

  test('no updates after dispose', () {
    rest.dispose();
    flow.value = summary;

    expect(calls, [false]);
  });
}
