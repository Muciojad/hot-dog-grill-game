import 'package:shared_preferences/shared_preferences.dart';

import '../../core/audio/sound_settings_store.dart';

/// Mute switch in `shared_preferences` (localStorage on Web); a missing or
/// corrupt value reads as sound on.
final class LocalSoundSettingsStore implements SoundSettingsStore {
  const LocalSoundSettingsStore(this._prefs);

  static const _key = 'audio.soundOn.v1';

  final SharedPreferencesAsync _prefs;

  @override
  Future<bool> loadSoundOn() async {
    try {
      return await _prefs.getBool(_key) ?? true;
    } on Object {
      return true;
    }
  }

  @override
  Future<void> saveSoundOn(bool soundOn) => _prefs.setBool(_key, soundOn);
}
