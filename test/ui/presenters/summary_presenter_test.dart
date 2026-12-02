import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hot_dog_grill/core/persistence/best_score_book.dart';
import 'package:hot_dog_grill/core/simulation/round_rules.dart';
import 'package:hot_dog_grill/core/state/app_state.dart';
import 'package:hot_dog_grill/ui/presenters/summary_presenter.dart';

import '../../core/persistence/fake_score_repository.dart';

const _storedBest = 10;

void main() {
  late ValueNotifier<AppState> flow;
  late int retries;
  late FakeScoreRepository repository;
  late BestScoreBook book;
  late SummaryPresenter summary;

  setUp(() {
    flow = ValueNotifier(const StartMenu());
    retries = 0;
    repository = FakeScoreRepository(stored: _storedBest);
    book = BestScoreBook(repository: repository, initialBest: _storedBest);
    summary = SummaryPresenter(
      flow: flow,
      bestScores: book,
      onRetry: () => retries++,
    );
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
      expect(
        summary.state.value,
        SummaryUiState(
          streak: 7,
          reason: reason,
          best: _storedBest,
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
      const SummaryUiState(
        streak: 0,
        reason: FailReason.timeout,
        best: _storedBest,
        isNewRecord: false,
      ),
    );
  });

  test('a record shows the badge; a worse retry shows the kept best', () async {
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

    flow.value = const Playing();
    flow.value = const RunSummary(streak: 4, reason: FailReason.timeout);
    expect(
      summary.state.value,
      const SummaryUiState(
        streak: 4,
        reason: FailReason.timeout,
        best: 12,
        isNewRecord: false,
      ),
    );
    await book.pendingSave;
    expect(repository.saves, [12]);
  });

  test('repeating the record score on retry is not a new record', () async {
    flow.value = const RunSummary(streak: 12, reason: FailReason.burnt);
    flow.value = const Playing();
    flow.value = const RunSummary(streak: 12, reason: FailReason.burnt);

    expect(summary.state.value?.isNewRecord, isFalse);
    await book.pendingSave;
    expect(repository.saves, [12]);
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
    SummaryPresenter(flow: flow, bestScores: book, onRetry: () {}).dispose();

    expect(
      () => flow.value = const RunSummary(streak: 1, reason: FailReason.burnt),
      returnsNormally,
    );
  });
}
