import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hot_dog_grill/core/persistence/best_score_book.dart';
import 'package:hot_dog_grill/core/simulation/round_rules.dart';
import 'package:hot_dog_grill/core/state/app_state.dart';
import 'package:hot_dog_grill/ui/presenters/summary_presenter.dart';

const _noRecord = RecordResult(best: 10, isNewRecord: false);

void main() {
  late ValueNotifier<AppState> flow;
  late ValueNotifier<bool> retryReady;
  late int retries;
  late RecordResult record;
  late int recordReads;
  late SummaryPresenter summary;

  setUp(() {
    flow = ValueNotifier(const StartMenu());
    retryReady = ValueNotifier(true);
    retries = 0;
    record = _noRecord;
    recordReads = 0;
    summary = SummaryPresenter(
      flow: flow,
      retryReady: retryReady,
      lastRecord: () {
        recordReads++;
        return record;
      },
      onRetry: () => retries++,
    );
  });

  tearDown(() {
    summary.dispose();
    flow.dispose();
    retryReady.dispose();
  });

  group('retry prompt', () {
    const shown = RunSummary(streak: 2, reason: FailReason.burnt);

    test('locked summary shows a dimmed prompt, then a ready one', () {
      retryReady.value = false;
      flow.value = shown;
      expect(summary.state.value?.retryReady, isFalse);

      retryReady.value = true;

      expect(summary.state.value?.retryReady, isTrue);
      expect(summary.state.value?.streak, 2);
    });

    test('lock changes while hidden keep the summary hidden', () {
      retryReady.value = false;
      retryReady.value = true;

      expect(summary.state.value, isNull);
    });
  });

  test('hidden in the menu and while playing', () {
    expect(summary.state.value, isNull);
    flow.value = const Playing();
    expect(summary.state.value, isNull);
  });

  test('every fail reason and the streak reach the summary', () {
    for (final reason in FailReason.values) {
      flow.value = RunSummary(streak: 7, reason: reason);
      expect(
        summary.state.value,
        SummaryUiState(
          streak: 7,
          reason: reason,
          best: _noRecord.best,
          isNewRecord: false,
        ),
      );
      flow.value = const Playing();
    }
  });

  test('a zero streak is still a summary', () {
    flow.value = const RunSummary(streak: 0, reason: FailReason.timeout);

    expect(
      summary.state.value,
      SummaryUiState(
        streak: 0,
        reason: FailReason.timeout,
        best: _noRecord.best,
        isNewRecord: false,
      ),
    );
  });

  test('shows the record verdict of the run that just ended', () {
    record = const RecordResult(best: 12, isNewRecord: true);
    flow.value = const RunSummary(streak: 12, reason: FailReason.burnt);

    expect(
      summary.state.value,
      const SummaryUiState(
        streak: 12,
        reason: FailReason.burnt,
        best: 12,
        isNewRecord: true,
      ),
    );
  });

  test('reads the verdict only when a summary appears', () {
    flow.value = const Playing();
    expect(recordReads, 0);

    flow.value = const RunSummary(streak: 3, reason: FailReason.burnt);
    expect(recordReads, 1);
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
    SummaryPresenter(
      flow: flow,
      retryReady: retryReady,
      lastRecord: () => record,
      onRetry: () {},
    ).dispose();

    expect(
      () => flow.value = const RunSummary(streak: 1, reason: FailReason.burnt),
      returnsNormally,
    );
  });
}
