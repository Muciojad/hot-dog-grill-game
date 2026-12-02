import '../simulation/game_event.dart';
import '../simulation/round_rules.dart';

/// Short sound effects (R-025).
enum SfxCue { fireBurst, sausageIgnite, packDing, greaseDrip }

/// Plays a sound effect; a muted or unloaded output ignores the call.
abstract interface class SfxPort {
  void play(SfxCue cue);
}

/// Everything the app controls on the audio output besides single SFX.
abstract interface class AudioOutput implements SfxPort {
  /// Starts the looping music playlist; later calls do nothing.
  void startMusic();

  /// Silences music and SFX without stopping the playlist.
  void setMuted(bool muted);

  /// The app went to the background (`false`) or came back (`true`).
  void setActive(bool active);
}

/// Maps run events to sound effects, in event order (D-006). The pack ding is
/// not here: it plays when the sausage reaches the counter.
abstract final class SfxDirector {
  static List<SfxCue> cuesFor(Iterable<GameEvent> events) => [
    for (final event in events) ?_cueOf(event),
  ];

  static SfxCue? _cueOf(GameEvent event) => switch (event) {
    FlareActiveStarted() || GreaseIgnited() => SfxCue.fireBurst,
    RunFailed(reason: FailReason.burnt) => SfxCue.sausageIgnite,
    RunFailed() ||
    Packed() ||
    SausageSpawned() ||
    EnteredGoldenWindow() ||
    LeftGoldenWindow() ||
    FlareTelegraphStarted() => null,
  };
}
