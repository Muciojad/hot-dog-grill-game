import '../simulation/game_event.dart';

/// Strength of one phone vibration.
enum HapticCue { light, medium, heavy }

/// Phone vibration; platforms without it ignore the call.
abstract interface class HapticsPort {
  void play(HapticCue cue);
}

/// Maps run events to vibrations, in event order (D-006).
abstract final class HapticDirector {
  static List<HapticCue> cuesFor(Iterable<GameEvent> events) => [
    for (final event in events) ?_cueOf(event),
  ];

  static HapticCue? _cueOf(GameEvent event) => switch (event) {
    Packed() => HapticCue.medium,
    FlareActiveStarted() || GreaseIgnited() => HapticCue.light,
    RunFailed() => HapticCue.heavy,
    SausageSpawned() ||
    EnteredGoldenWindow() ||
    LeftGoldenWindow() ||
    FlareTelegraphStarted() => null,
  };
}
