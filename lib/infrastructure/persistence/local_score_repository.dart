import 'package:shared_preferences/shared_preferences.dart';

import '../../core/persistence/score_repository.dart';

/// Best score in `shared_preferences` (localStorage on Web).
///
/// A corrupt value (wrong type, negative) reads as 0 and is left in place
/// until the next record overwrites it.
final class LocalScoreRepository implements ScoreRepository {
  const LocalScoreRepository(this._prefs);

  static const _key = 'score.best.v1';

  final SharedPreferencesAsync _prefs;

  @override
  Future<int> loadBest() async {
    try {
      final stored = await _prefs.getInt(_key);
      return stored == null || stored < 0 ? 0 : stored;
    } on Object {
      return 0;
    }
  }

  @override
  Future<void> saveBest(int best) async {
    if (best < 0) throw ArgumentError.value(best, 'best', 'must be >= 0');
    await _prefs.setInt(_key, best);
  }
}
