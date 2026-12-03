import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:hot_dog_grill/infrastructure/audio/music_playlist.dart';

final class _FakeTrackPlayer implements TrackPlayer {
  final StreamController<void> _completions = StreamController.broadcast(
    sync: true,
  );
  final List<(String, double)> plays = [];
  final List<double> volumes = [];
  int pauses = 0;
  int resumes = 0;
  bool disposed = false;
  bool failPlay = false;

  void complete() => _completions.add(null);

  @override
  Stream<void> get onComplete => _completions.stream;

  @override
  Future<void> play(String asset, {required double volume}) async {
    plays.add((asset, volume));
    if (failPlay) throw StateError('no audio device');
  }

  @override
  Future<void> setVolume(double volume) async => volumes.add(volume);

  @override
  Future<void> pause() async => pauses++;

  @override
  Future<void> resume() async => resumes++;

  @override
  Future<void> dispose() async => disposed = true;
}

void main() {
  late _FakeTrackPlayer player;
  late List<Object> errors;

  MusicPlaylist playlist({List<String> tracks = const ['a.mp3', 'b.mp3']}) =>
      MusicPlaylist(
        player: player,
        tracks: tracks,
        volume: 0.65,
        onError: errors.add,
      );

  setUp(() {
    player = _FakeTrackPlayer();
    errors = [];
  });

  test('nothing plays before start', () {
    playlist();

    expect(player.plays, isEmpty);
  });

  test('start plays the first track at the music volume', () {
    playlist().start();

    expect(player.plays, [('a.mp3', 0.65)]);
  });

  test('tracks follow each other and loop back to the first', () {
    playlist().start();
    player
      ..complete()
      ..complete()
      ..complete();

    expect(player.plays.map((p) => p.$1), ['a.mp3', 'b.mp3', 'a.mp3', 'b.mp3']);
  });

  test('a single track loops on itself', () {
    playlist(tracks: ['a.mp3']).start();
    player.complete();

    expect(player.plays.map((p) => p.$1), ['a.mp3', 'a.mp3']);
  });

  test('a second start (next gesture) does not restart the music', () {
    final music = playlist()..start();
    player.complete();

    music.start();

    expect(player.plays.map((p) => p.$1), ['a.mp3', 'b.mp3']);
  });

  test('no tracks → ArgumentError', () {
    expect(() => playlist(tracks: []), throwsArgumentError);
  });

  group('mute', () {
    test('muted before start → the first track starts silent', () {
      playlist()
        ..setMuted(true)
        ..start();

      expect(player.plays, [('a.mp3', 0.0)]);
      expect(player.volumes, isEmpty);
    });

    test('muting while playing only drops the volume, no restart', () {
      playlist()
        ..start()
        ..setMuted(true);

      expect(player.volumes, [0.0]);
      expect(player.plays, hasLength(1));
    });

    test('unmuting restores the music volume', () {
      playlist()
        ..start()
        ..setMuted(true)
        ..setMuted(false);

      expect(player.volumes, [0.0, 0.65]);
      expect(player.plays, hasLength(1));
    });

    test('the next track keeps playing silent while muted', () {
      playlist()
        ..start()
        ..setMuted(true);
      player.complete();

      expect(player.plays.last, ('b.mp3', 0.0));
    });

    test('repeating the same mute state changes nothing', () {
      playlist()
        ..start()
        ..setMuted(false)
        ..setMuted(true)
        ..setMuted(true);

      expect(player.volumes, [0.0]);
    });
  });

  group('background', () {
    test('going to the background pauses, coming back resumes', () {
      playlist()
        ..start()
        ..setActive(false)
        ..setActive(true);

      expect(player.pauses, 1);
      expect(player.resumes, 1);
      expect(player.plays, hasLength(1));
    });

    test('before start the background state does not touch the player', () {
      playlist()
        ..setActive(false)
        ..setActive(true);

      expect(player.pauses, 0);
      expect(player.resumes, 0);
    });

    test('repeated background events pause only once', () {
      playlist()
        ..start()
        ..setActive(false)
        ..setActive(false);

      expect(player.pauses, 1);
    });
  });

  group('dispose', () {
    test('releases the player', () async {
      await (playlist()..start()).dispose();

      expect(player.disposed, isTrue);
    });

    test('a completion after dispose plays nothing', () async {
      final music = playlist()..start();
      await music.dispose();

      player.complete();

      expect(player.plays, hasLength(1));
    });

    test('start, mute and background after dispose are ignored', () async {
      final music = playlist();
      await music.dispose();

      music
        ..start()
        ..setMuted(true)
        ..setActive(false);

      expect(player.plays, isEmpty);
      expect(player.volumes, isEmpty);
      expect(player.pauses, 0);
    });
  });

  test('a refused first play is retried by the next gesture', () async {
    player.failPlay = true;
    final music = playlist()..start();
    await pumpEventQueue();
    player.failPlay = false;

    music.start();
    await pumpEventQueue();
    music.start();

    expect(player.plays.map((p) => p.$1), ['a.mp3', 'a.mp3']);
    expect(errors, hasLength(1));
  });

  test(
    'a failing play is reported, not thrown, and the loop goes on',
    () async {
      player.failPlay = true;
      playlist().start();
      await pumpEventQueue();
      player.complete();
      await pumpEventQueue();

      expect(errors, hasLength(2));
      expect(player.plays.map((p) => p.$1), ['a.mp3', 'b.mp3']);
    },
  );
}
