import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../core/audio/sfx_port.dart';
import '../../core/audio/sound_settings_store.dart';

/// Sound on/off switch (saved between sessions) and the moments the audio
/// output must hear about: the first user gesture (Web only lets audio start
/// after one) and the app going to or back from the background.
final class SoundPresenter {
  SoundPresenter._(
    this._output,
    this._store,
    this._onSaveError,
    bool soundOn,
  ) : _soundOn = ValueNotifier(soundOn) {
    _output.setMuted(!soundOn);
  }

  /// A failed read keeps the sound on.
  static Future<SoundPresenter> load({
    required AudioOutput output,
    required SoundSettingsStore store,
    void Function(Object error)? onSaveError,
  }) async {
    bool soundOn;
    try {
      soundOn = await store.loadSoundOn();
    } on Object {
      soundOn = true;
    }
    return SoundPresenter._(output, store, onSaveError, soundOn);
  }

  final AudioOutput _output;
  final SoundSettingsStore _store;
  final void Function(Object error)? _onSaveError;
  final ValueNotifier<bool> _soundOn;

  ValueListenable<bool> get soundOn => _soundOn;

  /// The switch flips at once; saving runs in the background.
  void toggleTapped() {
    final on = !_soundOn.value;
    _soundOn.value = on;
    _output.setMuted(!on);
    unawaited(
      _store.saveSoundOn(on).catchError((Object e) => _onSaveError?.call(e)),
    );
  }

  void userGestured() => _output.startMusic();

  void appActiveChanged({required bool active}) => _output.setActive(active);

  void dispose() => _soundOn.dispose();
}
