import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:hot_dog_grill/core/persistence/best_score_book.dart';
import 'package:hot_dog_grill/core/persistence/score_repository.dart';

import 'fake_score_repository.dart';

/// Saving [gatedValue] waits for [gate]; finished saves land in [order].
final class _GatedRepository implements ScoreRepository {
  _GatedRepository(this.order, {required this.gate, required this.gatedValue});

  final List<int> order;
  final Future<void> gate;
  final int gatedValue;

  @override
  Future<int> loadBest() async => 0;

  @override
  Future<void> saveBest(int best) async {
    if (best == gatedValue) await gate;
    order.add(best);
  }
}

void main() {
  late FakeScoreRepository repository;

  setUp(() => repository = FakeScoreRepository(stored: 3));

  Future<BestScoreBook> load({List<Object>? errors}) => BestScoreBook.load(
    repository,
    onSaveError: errors == null ? null : (e, _) => errors.add(e),
  );

  test('starts from the stored best', () async {
    expect((await load()).best, 3);
  });

  test('a failing load starts from 0', () async {
    repository.failLoad = true;
    expect((await load()).best, 0);
  });

  test('a negative initial best is treated as 0', () {
    final book = BestScoreBook(repository: repository, initialBest: -4);
    expect(book.best, 0);
    expect(book.record(0).isNewRecord, isFalse);
  });

  test('beating the best is a record and is saved once', () async {
    final book = await load();

    expect(book.record(5), const RecordResult(best: 5, isNewRecord: true));
    await book.pendingSave;

    expect(book.best, 5);
    expect(repository.saves, [5]);
  });

  test('a tie is not a record and is not saved', () async {
    final book = await load();

    expect(book.record(3), const RecordResult(best: 3, isNewRecord: false));
    await book.pendingSave;

    expect(repository.saves, isEmpty);
  });

  test('a worse run keeps the best and saves nothing', () async {
    final book = await load();

    expect(book.record(1), const RecordResult(best: 3, isNewRecord: false));
    await book.pendingSave;

    expect(repository.saves, isEmpty);
  });

  test('zero against an empty store is not a record', () async {
    repository.stored = 0;
    final book = await load();

    expect(book.record(0).isNewRecord, isFalse);
    await book.pendingSave;
    expect(repository.saves, isEmpty);
  });

  test('consecutive records are saved in call order', () async {
    final book = await load();

    book
      ..record(4)
      ..record(7);
    await book.pendingSave;

    expect(repository.saves, [4, 7]);
    expect(repository.stored, 7);
  });

  test('a failed save keeps the record in memory and is reported', () async {
    final errors = <Object>[];
    repository.failSave = true;
    final book = await load(errors: errors);

    expect(book.record(9).isNewRecord, isTrue);
    await book.pendingSave;

    expect(book.best, 9);
    expect(errors, hasLength(1));
    expect(book.record(9).isNewRecord, isFalse);
  });

  test('a throwing error handler does not stop later saves', () async {
    final book = BestScoreBook(
      repository: repository,
      initialBest: 3,
      onSaveError: (_, _) => throw StateError('handler failed'),
    );
    repository.failSave = true;
    book.record(4);
    await book.pendingSave;

    repository.failSave = false;
    book.record(6);
    await book.pendingSave;

    expect(repository.saves, [4, 6]);
    expect(repository.stored, 6);
  });

  test('a slow save is not overtaken by a later record', () async {
    final slow = Completer<void>();
    final order = <int>[];
    final book = BestScoreBook(
      repository: _GatedRepository(order, gate: slow.future, gatedValue: 4),
      initialBest: 3,
    );

    book
      ..record(4)
      ..record(7)
      ..record(5);
    await Future<void>.delayed(Duration.zero);
    slow.complete();
    await book.pendingSave;

    expect(order, [4, 7]);
  });

  test('a failed save does not block the next one', () async {
    final book = await load(errors: []);
    repository.failSave = true;
    book.record(4);
    await book.pendingSave;

    repository.failSave = false;
    book.record(6);
    await book.pendingSave;

    expect(repository.saves, [4, 6]);
    expect(repository.stored, 6);
  });
}
