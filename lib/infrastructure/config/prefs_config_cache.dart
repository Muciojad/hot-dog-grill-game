import 'package:shared_preferences/shared_preferences.dart';

import '../../config/config_repository.dart';

/// Ostatni poprawny live config w `shared_preferences` (localStorage na Web).
final class PrefsConfigCache implements ConfigCache {
  const PrefsConfigCache(this._prefs);

  static const _key = 'config.cachedLive.v1';

  final SharedPreferencesAsync _prefs;

  @override
  Future<String?> read() => _prefs.getString(_key);

  @override
  Future<void> write(String raw) => _prefs.setString(_key, raw);
}
