import 'package:flutter_test/flutter_test.dart';
import 'package:hot_dog_grill/core/input/controller_input_source.dart';
import 'package:hot_dog_grill/core/persistence/best_score_book.dart';
import 'package:hot_dog_grill/core/simulation/game_event.dart';
import 'package:hot_dog_grill/core/simulation/round_rules.dart';
import 'package:hot_dog_grill/core/simulation/run_input_gate.dart';
import 'package:hot_dog_grill/core/state/app_state.dart';
import 'package:hot_dog_grill/ui/presenters/app_flow_presenter.dart';

import '../../core/persistence/fake_score_repository.dart';
import 'fake_run.dart';

const _storedBest = 5;

void main() {
  late int plays;
  late int retries;
  late FakeScoreRepository repository;
  late BestScoreBook book;
  late AppFlowPresenter flow;

  setUp(() {
    plays = 0;
    retries = 0;
    repository = FakeScoreRepository(stored: _storedBest);
    book = BestScoreBook(repository: repository, initialBest: _storedBest);
    flow = AppFlowPresenter(
      onPlay: () => plays++,
      onRetry: () => retries++,
      retryLockSec: 0,
      failRevealSec: 0,
      bestScores: book,
    );
  });

  tearDown(() => flow.dispose());

  void fail(FailReason reason, {int streak = 0}) =>
      flow.onRunTick(FakeRun(streak: streak), [RunFailed(reason)]);

  test('starts in the menu with the run paused', () {
    expect(flow.state.value, const StartMenu());
    expect(flow.isRunning, isFalse);
  });

  test('without a lock the summary is ready for retry at once', () {
    flow.play();
    fail(FailReason.burnt);

    expect(flow.state.value, isA<RunSummary>());
    expect(flow.retryReady.value, isTrue);
  });

  test('Enter in the menu plays and locks the input choice once', () {
    flow.onConfirmKey();

    expect(flow.state.value, const Playing());
    expect(flow.isRunning, isTrue);
    expect(plays, 1);
    expect(retries, 0);
  });

  group('Push outside the run (§2.6)', () {
    const push = InputSnapshot(tilt: 0, push: true);

    test('Push in the menu does not start the run', () {
      expect(RunInputGate.admit(flow, push), isNull);

      expect(flow.state.value, const StartMenu());
      expect(plays, 0);
    });

    test('Push on the summary does not retry', () {
      flow.play();
      fail(FailReason.burnt);

      expect(RunInputGate.admit(flow, push), isNull);

      expect(flow.state.value, isA<RunSummary>());
      expect(retries, 0);
    });

    test('Push while playing reaches the run', () {
      flow.play();

      expect(RunInputGate.admit(flow, push), push);
    });
  });

  test('PLAY while already playing changes nothing', () {
    flow
      ..play()
      ..play()
      ..onConfirmKey();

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

  test('Enter on the summary retries and restarts the run once', () {
    flow.play();
    fail(FailReason.timeout);
    flow.onConfirmKey();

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

  group('best score', () {
    test('before any run the verdict is the stored best, no record', () {
      expect(
        flow.lastRecord,
        const RecordResult(best: _storedBest, isNewRecord: false),
      );
    });

    test('a beaten best is a record, visible when the summary shows', () {
      final seen = <RecordResult>[];
      flow
        ..play()
        ..state.addListener(() => seen.add(flow.lastRecord));
      fail(FailReason.burnt, streak: 8);

      expect(seen, [const RecordResult(best: 8, isNewRecord: true)]);
    });

    test('a tie or a worse run keeps the best without a record', () async {
      for (final streak in [_storedBest, 1]) {
        flow.play();
        fail(FailReason.timeout, streak: streak);
        expect(
          flow.lastRecord,
          const RecordResult(best: _storedBest, isNewRecord: false),
        );
        flow.retry();
      }
      await book.pendingSave;
      expect(repository.saves, isEmpty);
    });

    test('each failed run is counted once, then the next one', () async {
      flow.play();
      fail(FailReason.burnt, streak: 9);
      fail(FailReason.burnt, streak: 9);
      flow.retry();
      fail(FailReason.undercooked, streak: 9);

      expect(flow.lastRecord.isNewRecord, isFalse);
      await book.pendingSave;
      expect(repository.saves, [9]);
    });

    test('RunFailed outside a run is not counted', () async {
      fail(FailReason.burnt, streak: 99);

      expect(flow.lastRecord.best, _storedBest);
      await book.pendingSave;
      expect(repository.saves, isEmpty);
    });
  });

  group('retry lock', () {
    const lockSec = 0.25;
    late AppFlowPresenter locked;

    setUp(() {
      locked = AppFlowPresenter(
        onPlay: () => plays++,
        onRetry: () => retries++,
        retryLockSec: lockSec,
        failRevealSec: 0,
        bestScores: book,
      );
    });

    tearDown(() => locked.dispose());

    void failLocked() => locked.onRunTick(FakeRun(streak: 2), const [
      RunFailed(FailReason.burnt),
    ]);

    test('retryReady drops as the summary shows and returns with the lock', () {
      final seenOnSummary = <bool>[];
      locked.state.addListener(() {
        if (locked.state.value is RunSummary) {
          seenOnSummary.add(locked.retryReady.value);
        }
      });
      expect(locked.retryReady.value, isTrue);

      locked.play();
      failLocked();
      expect(seenOnSummary, [false]);

      locked.advance(0.1);
      expect(locked.retryReady.value, isFalse);
      locked.advance(0.15);
      expect(locked.retryReady.value, isTrue);
    });

    test('PLAY in the menu is never locked', () {
      locked.onConfirmKey();

      expect(locked.state.value, const Playing());
      expect(plays, 1);
    });

    test('retry spam right after a failure keeps the summary', () {
      locked.play();
      failLocked();
      locked
        ..onConfirmKey()
        ..advance(0.1)
        ..onConfirmKey()
        ..retry();

      expect(locked.state.value, isA<RunSummary>());
      expect(retries, 0);
    });

    test('retry is accepted once the lock has fully elapsed', () {
      locked.play();
      failLocked();
      locked
        ..advance(0.125)
        ..advance(0.125)
        ..onConfirmKey();

      expect(locked.state.value, const Playing());
      expect(retries, 1);
    });

    test('retry just before the lock ends is still ignored', () {
      locked.play();
      failLocked();
      locked
        ..advance(0.124)
        ..advance(0.124)
        ..retry();

      expect(retries, 0);
    });

    test('one long frame releases the lock', () {
      locked.play();
      failLocked();
      locked
        ..advance(5)
        ..retry();

      expect(retries, 1);
    });

    test('zero, negative and non-finite dt do not release the lock', () {
      locked.play();
      failLocked();
      for (final dt in [0.0, -1.0, double.nan, double.infinity]) {
        locked.advance(dt);
      }
      locked.retry();

      expect(retries, 0);
    });

    test('every failure re-arms the lock', () {
      locked.play();
      failLocked();
      locked
        ..advance(lockSec)
        ..retry();
      failLocked();
      locked.retry();

      expect(retries, 1);
      expect(locked.state.value, isA<RunSummary>());
    });
  });

  group('failure reveal', () {
    const revealSec = 1.0;
    const lockSec = 0.25;
    late AppFlowPresenter revealing;

    setUp(() {
      revealing = AppFlowPresenter(
        onPlay: () => plays++,
        onRetry: () => retries++,
        retryLockSec: lockSec,
        failRevealSec: revealSec,
        bestScores: book,
      )..play();
    });

    tearDown(() => revealing.dispose());

    void failRevealing({int streak = 2}) => revealing.onRunTick(
      FakeRun(streak: streak),
      const [RunFailed(FailReason.burnt)],
    );

    test('a failure first plays out with the run still ticking', () {
      failRevealing();

      expect(
        revealing.state.value,
        const RunEnding(streak: 2, reason: FailReason.burnt),
      );
      expect(revealing.isRunning, isTrue);
    });

    test('the summary shows once the reveal has fully elapsed', () {
      failRevealing();
      revealing.advance(0.5);
      expect(revealing.state.value, isA<RunEnding>());

      revealing.advance(0.5);
      expect(
        revealing.state.value,
        const RunSummary(streak: 2, reason: FailReason.burnt),
      );
      expect(revealing.isRunning, isFalse);
    });

    test('Enter and retry during the reveal are ignored', () {
      failRevealing();
      revealing
        ..advance(0.3)
        ..onConfirmKey()
        ..retry();

      expect(revealing.state.value, isA<RunEnding>());
      expect(retries, 0);
    });

    test('retry lock starts with the summary, not with the failure', () {
      failRevealing();
      revealing
        ..advance(revealSec)
        ..retry();
      expect(retries, 0);

      revealing
        ..advance(lockSec)
        ..retry();
      expect(retries, 1);
    });

    test('the best score is recorded when the summary shows', () async {
      failRevealing(streak: 9);
      expect(revealing.lastRecord.isNewRecord, isFalse);

      revealing.advance(revealSec);
      expect(revealing.lastRecord.isNewRecord, isTrue);
      await book.pendingSave;
      expect(repository.saves, [9]);
    });

    test('a repeated RunFailed during the reveal does not restart it', () {
      failRevealing();
      revealing.advance(0.6);
      failRevealing(streak: 0);
      revealing.advance(0.4);

      expect(
        revealing.state.value,
        const RunSummary(streak: 2, reason: FailReason.burnt),
      );
    });

    test('a failure after retry plays a full reveal again', () {
      failRevealing();
      revealing
        ..advance(revealSec)
        ..advance(lockSec)
        ..retry();
      expect(revealing.state.value, const Playing());

      failRevealing(streak: 1);
      revealing.advance(revealSec - 0.01);
      expect(revealing.state.value, isA<RunEnding>());
      revealing.advance(0.01);
      expect(revealing.state.value, isA<RunSummary>());
    });

    test('one long frame ends the reveal but not the following lock', () {
      failRevealing();
      revealing
        ..advance(5)
        ..retry();

      expect(revealing.state.value, isA<RunSummary>());
      expect(retries, 0);
    });

    test('Packed and RunFailed in one frame end the run once', () {
      revealing.onRunTick(FakeRun(streak: 4), const [
        Packed(4),
        RunFailed(FailReason.timeout),
        RunFailed(FailReason.burnt),
      ]);

      expect(
        revealing.state.value,
        const RunEnding(streak: 4, reason: FailReason.timeout),
      );
    });

    test('zero, negative and non-finite dt do not end the reveal', () {
      failRevealing();
      for (final dt in [0.0, -1.0, double.nan, double.infinity]) {
        revealing.advance(dt);
      }

      expect(revealing.state.value, isA<RunEnding>());
    });
  });
}
