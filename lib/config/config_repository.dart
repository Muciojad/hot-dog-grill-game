import 'game_config.dart';

/// Skąd pochodzi config bieżącego runu (pokazywane w menu, D-004).
enum ConfigSource { live, cachedLive, bundled }

final class ConfigLoadResult {
  const ConfigLoadResult(this.config, this.source);

  final GameConfig config;
  final ConfigSource source;
}

/// Dostarcza zwalidowany config na start runu (spec §4).
abstract interface class GameConfigRepository {
  Future<ConfigLoadResult> load();
}

/// Surowy tekst configu z jednego źródła (RuntimeDeck, asset).
/// Niepowodzenie sygnalizuje wyjątkiem ([Exception]).
abstract interface class ConfigSourceReader {
  Future<String> read();
}

/// Trwały zapis ostatniego poprawnego live configu (surowy tekst).
abstract interface class ConfigCache {
  /// `null`, gdy cache jest pusty.
  Future<String?> read();

  Future<void> write(String raw);
}
