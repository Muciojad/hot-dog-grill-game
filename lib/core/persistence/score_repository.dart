/// Durable storage of the best streak (§2.6).
abstract interface class ScoreRepository {
  /// Stored best (≥ 0); a missing or unreadable value is reported as 0.
  Future<int> loadBest();

  /// Overwrites the stored best with [best] (≥ 0).
  Future<void> saveBest(int best);
}
