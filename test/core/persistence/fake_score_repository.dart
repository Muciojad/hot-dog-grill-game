import 'package:hot_dog_grill/core/persistence/score_repository.dart';

/// Records every save; can be told to fail loads or saves.
final class FakeScoreRepository implements ScoreRepository {
  FakeScoreRepository({this.stored = 0});

  int stored;
  final List<int> saves = [];
  bool failLoad = false;
  bool failSave = false;

  @override
  Future<int> loadBest() async {
    if (failLoad) throw StateError('load failed');
    return stored;
  }

  @override
  Future<void> saveBest(int best) async {
    saves.add(best);
    if (failSave) throw StateError('save failed');
    stored = best;
  }
}
