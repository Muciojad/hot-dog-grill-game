import 'game_config.dart';

/// Where the current run's config came from (shown in the menu, D-004).
enum ConfigSource { live, cachedLive, bundled }

final class ConfigLoadResult {
  const ConfigLoadResult(this.config, this.source);

  final GameConfig config;
  final ConfigSource source;
}

/// Provides a validated config at run start (spec §4).
abstract interface class GameConfigRepository {
  Future<ConfigLoadResult> load();
}

/// Raw config text from a single source (RuntimeDeck, asset).
/// Signals failure by throwing an [Exception].
abstract interface class ConfigSourceReader {
  Future<String> read();
}

/// Persistent store of the last valid live config (raw text).
abstract interface class ConfigCache {
  /// `null` when the cache is empty.
  Future<String?> read();

  Future<void> write(String raw);
}
