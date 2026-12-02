import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hot_dog_grill/core/simulation/round_rules.dart';
import 'package:hot_dog_grill/core/state/app_state.dart';
import 'package:hot_dog_grill/ui/presenters/summary_presenter.dart';

void main() {
  late ValueNotifier<AppState> flow;
  late int retries;
  late SummaryPresenter summary;

  setUp(() {
    flow = ValueNotifier(const StartMenu());
    retries = 0;
    summary = SummaryPresenter(flow: flow, onRetry: () => retries++);
  });

  tearDown(() {
    summary.dispose();
    flow.dispose();
  });

  test('hidden in the menu and while playing', () {
    expect(summary.state.value, isNull);
    flow.value = const Playing();
    expect(summary.state.value, isNull);
  });

  test('every fail reason and the streak reach the summary', () {
    for (final reason in FailReason.values) {
      flow.value = RunSummary(streak: 7, reason: reason);
      expect(summary.state.value, SummaryUiState(streak: 7, reason: reason));
      flow.value = const Playing();
    }
  });

  test('a zero streak is still a summary', () {
    flow.value = const RunSummary(streak: 0, reason: FailReason.timeout);

    expect(
      summary.state.value,
      const SummaryUiState(streak: 0, reason: FailReason.timeout),
    );
  });

  test('retry hides the summary', () {
    flow.value = const RunSummary(streak: 2, reason: FailReason.burnt);
    flow.value = const Playing();

    expect(summary.state.value, isNull);
  });

  test('retry tap is forwarded to the flow', () {
    summary.retryTapped();

    expect(retries, 1);
  });

  test('after dispose flow changes are no longer observed', () {
    SummaryPresenter(flow: flow, onRetry: () {}).dispose();

    expect(
      () => flow.value = const RunSummary(streak: 1, reason: FailReason.burnt),
      returnsNormally,
    );
  });
}
