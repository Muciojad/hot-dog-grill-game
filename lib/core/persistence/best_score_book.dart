import 'score_repository.dart';

typedef SaveErrorHandler = void Function(Object error, StackTrace stackTrace);

/// Outcome of one finished run against the best score.
final class RecordResult {
  const RecordResult({required this.best, required this.isNewRecord});

  /// Best score after this run was counted.
  final int best;

  /// Strictly beat the previous best (a tie is not a record).
  final bool isNewRecord;

  @override
  bool operator ==(Object other) =>
      other is RecordResult &&
      other.best == best &&
      other.isNewRecord == isNewRecord;

  @override
  int get hashCode => Object.hash(best, isNewRecord);

  @override
  String toString() => 'RecordResult(best: $best, new: $isNewRecord)';
}

/// In-memory best score; the verdict is immediate, persisting runs behind.
///
/// Saves happen only on improvement, one after another in call order, and a
/// failed save never undoes the in-memory record.
final class BestScoreBook {
  BestScoreBook({
    required this._repository,
    required int initialBest,
    this._onSaveError,
  }) : _best = initialBest < 0 ? 0 : initialBest;

  /// Reads the stored best; a failing repository starts from 0.
  static Future<BestScoreBook> load(
    ScoreRepository repository, {
    SaveErrorHandler? onSaveError,
  }) async {
    int initial;
    try {
      initial = await repository.loadBest();
    } on Object {
      initial = 0;
    }
    return BestScoreBook(
      repository: repository,
      initialBest: initial,
      onSaveError: onSaveError,
    );
  }

  final ScoreRepository _repository;
  final SaveErrorHandler? _onSaveError;
  int _best;
  Future<void> _pendingSave = Future.value();

  int get best => _best;

  /// Completes once every save requested so far has finished (or failed).
  Future<void> get pendingSave => _pendingSave;

  RecordResult record(int streak) {
    if (streak <= _best) {
      return RecordResult(best: _best, isNewRecord: false);
    }
    _best = streak;
    _pendingSave = _save(_pendingSave, streak);
    return RecordResult(best: streak, isNewRecord: true);
  }

  Future<void> _save(Future<void> previous, int value) async {
    await previous;
    try {
      await _repository.saveBest(value);
    } on Object catch (error, stackTrace) {
      try {
        _onSaveError?.call(error, stackTrace);
      } on Object {
        // A throwing handler must not break the chain of later saves.
      }
    }
  }
}
