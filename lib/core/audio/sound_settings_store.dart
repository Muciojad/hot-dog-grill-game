/// Remembers whether the player muted the game.
abstract interface class SoundSettingsStore {
  /// `true` when nothing was saved or the saved value is unreadable.
  Future<bool> loadSoundOn();

  Future<void> saveSoundOn(bool soundOn);
}
