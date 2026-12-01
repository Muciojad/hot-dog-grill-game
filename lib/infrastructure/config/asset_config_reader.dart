import 'package:flutter/services.dart';

import '../../config/config_repository.dart';

/// Lokalny fallback `assets/config/grill_config.json` (D-004).
final class AssetConfigReader implements ConfigSourceReader {
  const AssetConfigReader({required this._bundle, required this._assetPath});

  final AssetBundle _bundle;
  final String _assetPath;

  // `cache: false` — tekst czytamy raz na start, nie trzymamy go w pamięci bundla.
  @override
  Future<String> read() => _bundle.loadString(_assetPath, cache: false);
}
