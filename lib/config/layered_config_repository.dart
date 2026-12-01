import 'dart:async';

import 'config_repository.dart';
import 'game_config.dart';

/// Live (z timeoutem) → ostatni poprawny live z cache → asset (D-004).
///
/// Do cache trafia wyłącznie tekst, który przeszedł walidację — także gdy
/// live odpowie po timeoucie (obowiązuje wtedy od następnego runu).
final class LayeredConfigRepository implements GameConfigRepository {
  /// [live] == `null` oznacza brak kluczy RuntimeDeck: od razu asset,
  /// bez sieci i bez cache.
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

    final liveConfig = await _fetchLive(
      live,
    ).timeout(_liveTimeout, onTimeout: () => null);
    if (liveConfig != null) {
      return ConfigLoadResult(liveConfig, ConfigSource.live);
    }
    final cached = await _loadCached();
    if (cached != null) return ConfigLoadResult(cached, ConfigSource.cachedLive);
    return _loadBundled();
  }

  /// Nigdy nie rzuca — każda porażka live (także [Error] z readera) to
  /// `null`, bo gra zawsze ma wystartować z fallbacku (D-004).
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

  /// Zapis nie blokuje startu, a jego błąd nie psuje wyniku live.
  void _writeCacheQuietly(String raw) {
    unawaited(
      Future<void>.sync(() => _cache.write(raw)).catchError((Object _) {}),
    );
  }

  /// Nigdy nie rzuca — nieczytelny cache oznacza przejście do assetu.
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
      // Asset jest częścią builda — niepoprawny to błąd builda, nie runtime.
      ConfigInvalid(:final error) => throw StateError(
        'Bundled config is invalid: $error',
      ),
    };
  }

  static GameConfig? _parseOrNull(String raw) => switch (GameConfig.parse(raw)) {
    ConfigParsed(:final config) => config,
    ConfigInvalid() => null,
  };
}
