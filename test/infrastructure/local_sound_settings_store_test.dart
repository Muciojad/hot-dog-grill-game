import 'package:flutter_test/flutter_test.dart';
import 'package:hot_dog_grill/infrastructure/persistence/local_sound_settings_store.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

const _key = 'audio.soundOn.v1';

void main() {
  LocalSoundSettingsStore storeWith(Map<String, Object> data) {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.withData(data);
    return LocalSoundSettingsStore(SharedPreferencesAsync());
  }

  tearDown(() => SharedPreferencesAsyncPlatform.instance = null);

  test('nothing stored reads as sound on', () async {
    expect(await storeWith({}).loadSoundOn(), isTrue);
  });

  test('a saved "off" reads back in a new store', () async {
    await storeWith({}).saveSoundOn(false);

    expect(
      await LocalSoundSettingsStore(SharedPreferencesAsync()).loadSoundOn(),
      isFalse,
    );
  });

  test('a value of the wrong type reads as sound on', () async {
    expect(await storeWith({_key: 'off'}).loadSoundOn(), isTrue);
    expect(await storeWith({_key: 0}).loadSoundOn(), isTrue);
  });
}
