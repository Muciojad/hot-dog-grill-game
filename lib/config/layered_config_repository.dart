import 'dart:async';

import 'config_repository.dart';
import 'game_config.dart';

/// Live (with timeout) → last valid live config from cache → asset (D-004).
///
/// Only text that passed validation is cached — also when live responds
/// after the timeout (it then takes effect from the next run).
final class LayeredConfigRepository implements GameConfigRepository {
  /// [live] == `null` means no RuntimeDeck keys: straight to the asset,
  /// no network and no cache.
  LayeredConfigRepository({
    required this._live,
    required this._cache,
    required this._bundled,
    required this._liveTimeout,
  });

  final ConfigSourceReader? _live;
  final ConfigCache _cache;
  final ConfigSourceReader _bundled;
  final Duration _liveTimeout;

  @override
  Future<ConfigLoadResult> load() async {
    final live = _live;
    if (live == null) return _loadBundled();

    final liveConfig = await _fetchLive(live)
        .timeout(_liveTimeout, onTimeout: () => null);
    if (liveConfig != null) {
      return ConfigLoadResult(liveConfig, ConfigSource.live);
    }
    final cached = await _loadCached();
    if (cached != null) {
      return ConfigLoadResult(cached, ConfigSource.cachedLive);
    }
    return _loadBundled();
  }

  /// Never throws — any live failure (including an [Error] from the reader)
  /// yields `null`, because the game must always start from a fallback (D-004).
  Future<GameConfig?> _fetchLive(ConfigSourceReader live) async {
    final String raw;
    try {
      raw = await live.read();
    } on Object {
      return null;
    }
    final config = _parseOrNull(raw);
    if (config != null) _writeCacheQuietly(raw);
    return config;
  }

  /// The write does not block startup, and its failure does not spoil the live result.
  void _writeCacheQuietly(String raw) {
    unawaited(
      Future<void>.sync(() => _cache.write(raw)).catchError((Object _) {}),
    );
  }

  /// Never throws — an unreadable cache means falling through to the asset.
  Future<GameConfig?> _loadCached() async {
    final String? raw;
    try {
      raw = await _cache.read();
    } on Object {
      return null;
    }
    return raw == null ? null : _parseOrNull(raw);
  }

  Future<ConfigLoadResult> _loadBundled() async {
    final raw = await _bundled.read();
    return switch (GameConfig.parse(raw)) {
      ConfigParsed(:final config) => ConfigLoadResult(
        config,
        ConfigSource.bundled,
      ),
      // The asset ships with the build — if invalid, it's a build bug, not runtime.
      ConfigInvalid(:final error) => throw StateError(
        'Bundled config is invalid: $error',
      ),
    };
  }

  static GameConfig? _parseOrNull(String raw) =>
      switch (GameConfig.parse(raw)) {
        ConfigParsed(:final config) => config,
        ConfigInvalid() => null,
      };
}
