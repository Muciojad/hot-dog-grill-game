import 'package:flutter_test/flutter_test.dart';
import 'package:hot_dog_grill/core/audio/sfx_port.dart';
import 'package:hot_dog_grill/core/audio/sound_settings_store.dart';
import 'package:hot_dog_grill/ui/presenters/sound_presenter.dart';

final class _FakeOutput implements AudioOutput {
  final List<bool> muted = [];
  final List<bool> active = [];
  int musicStarts = 0;

  @override
  void play(SfxCue cue) {}

  @override
  void startMusic() => musicStarts++;

  @override
  void setMuted(bool muted) => this.muted.add(muted);

  @override
  void setActive(bool active) => this.active.add(active);
}

final class _FakeStore implements SoundSettingsStore {
  _FakeStore({
    this.stored = true,
    this.failLoad = false,
    this.failSave = false,
  });

  bool stored;
  final bool failLoad;
  final bool failSave;
  final List<bool> saves = [];

  @override
  Future<bool> loadSoundOn() async {
    if (failLoad) throw StateError('storage unavailable');
    return stored;
  }

  @override
  Future<void> saveSoundOn(bool soundOn) async {
    saves.add(soundOn);
    if (failSave) throw StateError('quota exceeded');
    stored = soundOn;
  }
}

void main() {
  late _FakeOutput output;

  setUp(() => output = _FakeOutput());

  Future<SoundPresenter> presenterWith(
    _FakeStore store, {
    List<Object>? saveErrors,
  }) => SoundPresenter.load(
    output: output,
    store: store,
    onSaveError: saveErrors?.add,
  );

  group('load', () {
    test('saved "on" → sound on and output unmuted', () async {
      final sound = await presenterWith(_FakeStore());

      expect(sound.soundOn.value, isTrue);
      expect(output.muted, [false]);
    });

    test('saved "off" → output muted before anything can play', () async {
      final sound = await presenterWith(_FakeStore(stored: false));

      expect(sound.soundOn.value, isFalse);
      expect(output.muted, [true]);
    });

    test('a failing read keeps the sound on', () async {
      final sound = await presenterWith(_FakeStore(failLoad: true));

      expect(sound.soundOn.value, isTrue);
      expect(output.muted, [false]);
    });
  });

  group('toggle', () {
    test('mutes everything, notifies and saves', () async {
      final store = _FakeStore();
      final sound = await presenterWith(store);
      var notified = 0;
      sound.soundOn.addListener(() => notified++);

      sound.toggleTapped();
      await pumpEventQueue();

      expect(sound.soundOn.value, isFalse);
      expect(output.muted.last, isTrue);
      expect(notified, 1);
      expect(store.saves, [false]);
    });

    test('a second toggle unmutes and saves again', () async {
      final store = _FakeStore();
      final sound = await presenterWith(store);

      sound
        ..toggleTapped()
        ..toggleTapped();
      await pumpEventQueue();

      expect(sound.soundOn.value, isTrue);
      expect(output.muted, [false, true, false]);
      expect(store.saves, [false, true]);
    });

    test('the choice survives a restart', () async {
      final store = _FakeStore();
      (await presenterWith(store)).toggleTapped();
      await pumpEventQueue();

      final restarted = await presenterWith(store);

      expect(restarted.soundOn.value, isFalse);
    });

    test('a failing save is reported and the switch still flips', () async {
      final errors = <Object>[];
      final sound = await presenterWith(
        _FakeStore(failSave: true),
        saveErrors: errors,
      );

      sound.toggleTapped();
      await pumpEventQueue();

      expect(sound.soundOn.value, isFalse);
      expect(output.muted.last, isTrue);
      expect(errors, hasLength(1));
    });
  });

  test('a user gesture starts the music', () async {
    final sound = await presenterWith(_FakeStore());

    sound.userGestured();

    expect(output.musicStarts, 1);
  });

  test('the app going to and from the background reaches the output', () async {
    final sound = await presenterWith(_FakeStore());

    sound
      ..appActiveChanged(active: false)
      ..appActiveChanged(active: true);

    expect(output.active, [false, true]);
  });
}
