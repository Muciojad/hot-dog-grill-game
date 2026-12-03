import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hot_dog_grill/config/config_repository.dart';
import 'package:hot_dog_grill/config/layered_config_repository.dart';

const _assetPath = 'assets/config/grill_config.json';
const _timeout = Duration(milliseconds: 20);

final String _bundledText = File(_assetPath).readAsStringSync();

/// Valid config with a recognizable `physics.tiltForce`, so the test can tell
/// which source won (the asset has 28.0).
String _validConfig(double tiltForce) {
  final json = jsonDecode(_bundledText) as Map<String, Object?>;
  (json['physics']! as Map<String, Object?>)['tiltForce'] = tiltForce;
  return jsonEncode(json);
}

/// Well-formed JSON rejected by validation (unsupported schema).
String _invalidSchemaConfig() {
  final json = jsonDecode(_bundledText) as Map<String, Object?>;
  json['schemaVersion'] = 999;
  return jsonEncode(json);
}

final String _liveText = _validConfig(31);
final String _cachedText = _validConfig(29);
const _bundledTilt = 28.0;

class _FakeReader implements ConfigSourceReader {
  _FakeReader.text(String text) : _read = (() async => text);
  _FakeReader.error(Object e) : _read = (() async => throw e);
  _FakeReader.future(Future<String> Function() read) : _read = read;

  final Future<String> Function() _read;
  int calls = 0;

  @override
  Future<String> read() {
    calls++;
    return _read();
  }
}

class _FakeCache implements ConfigCache {
  _FakeCache([this.stored]);

  String? stored;
  Object? readError;
  bool failWrite = false;

  /// When set, a write completes only after `writeGate.complete()`.
  Completer<void>? writeGate;
  int reads = 0;
  int writes = 0;

  @override
  Future<String?> read() async {
    reads++;
    final error = readError;
    if (error != null) throw error;
    return stored;
  }

  @override
  Future<void> write(String raw) async {
    writes++;
    if (failWrite) throw Exception('disk full');
    final gate = writeGate;
    if (gate != null) await gate.future;
    stored = raw;
  }
}

LayeredConfigRepository _repo({
  required ConfigSourceReader? live,
  required _FakeCache cache,
  ConfigSourceReader? bundled,
}) => LayeredConfigRepository(
  live: live,
  cache: cache,
  bundled: bundled ?? _FakeReader.text(_bundledText),
  liveTimeout: _timeout,
);

void main() {
  group('live succeeds', () {
    test('returns live config and caches its raw text', () async {
      final cache = _FakeCache(_cachedText);

      final result = await _repo(
        live: _FakeReader.text(_liveText),
        cache: cache,
      ).load();

      expect(result.source, ConfigSource.live);
      expect(result.config.physics.tiltForce, 31);
      expect(cache.stored, _liveText);
    });

    test('cache write failure does not break live result', () async {
      final cache = _FakeCache()..failWrite = true;

      final result = await _repo(
        live: _FakeReader.text(_liveText),
        cache: cache,
      ).load();
      await pumpEventQueue();

      expect(result.source, ConfigSource.live);
      expect(cache.writes, 1);
    });

    test('slow cache write does not delay the live result', () async {
      final gate = Completer<void>();
      final cache = _FakeCache(_cachedText)..writeGate = gate;

      final result = await _repo(
        live: _FakeReader.text(_liveText),
        cache: cache,
      ).load();

      expect(result.source, ConfigSource.live);
      expect(cache.stored, _cachedText, reason: 'write still pending');

      gate.complete();
      await pumpEventQueue();
      expect(cache.stored, _liveText);
    });
  });

  group('live fails → cached live', () {
    test('timeout falls back to cache', () async {
      final never = Completer<String>();
      final cache = _FakeCache(_cachedText);

      final result = await _repo(
        live: _FakeReader.future(() => never.future),
        cache: cache,
      ).load();

      expect(result.source, ConfigSource.cachedLive);
      expect(result.config.physics.tiltForce, 29);
    });

    for (final status in [401, 404, 500]) {
      test('HTTP $status falls back to cache', () async {
        final result = await _repo(
          live: _FakeReader.error(HttpException('status $status')),
          cache: _FakeCache(_cachedText),
        ).load();

        expect(result.source, ConfigSource.cachedLive);
      });
    }

    test(
      'reader throwing an Error (not Exception) falls back to cache',
      () async {
        final result = await _repo(
          live: _FakeReader.error(StateError('reader bug')),
          cache: _FakeCache(_cachedText),
        ).load();

        expect(result.source, ConfigSource.cachedLive);
      },
    );

    test('malformed live JSON does not overwrite cache', () async {
      final cache = _FakeCache(_cachedText);

      final result = await _repo(
        live: _FakeReader.text('{"schemaVersion": 1, "heat": '),
        cache: cache,
      ).load();
      await pumpEventQueue();

      expect(result.source, ConfigSource.cachedLive);
      expect(cache.writes, 0);
      expect(cache.stored, _cachedText);
    });

    test('live JSON rejected by validation does not overwrite cache', () async {
      final cache = _FakeCache(_cachedText);

      final result = await _repo(
        live: _FakeReader.text(_invalidSchemaConfig()),
        cache: cache,
      ).load();
      await pumpEventQueue();

      expect(result.source, ConfigSource.cachedLive);
      expect(cache.writes, 0);
    });
  });

  group('late live response', () {
    test('valid live arriving after timeout is cached for next run', () async {
      final late = Completer<String>();
      final cache = _FakeCache(_cachedText);

      final result = await _repo(
        live: _FakeReader.future(() => late.future),
        cache: cache,
      ).load();
      late.complete(_liveText);
      await pumpEventQueue();

      expect(result.source, ConfigSource.cachedLive);
      expect(result.config.physics.tiltForce, 29);
      expect(cache.stored, _liveText);
    });

    test('invalid live arriving after timeout is not cached', () async {
      final late = Completer<String>();
      final cache = _FakeCache(_cachedText);

      await _repo(
        live: _FakeReader.future(() => late.future),
        cache: cache,
      ).load();
      late.complete(_invalidSchemaConfig());
      await pumpEventQueue();

      expect(cache.stored, _cachedText);
    });

    for (final failure in <Object>[
      const SocketException('connection reset'),
      StateError('reader bug'),
    ]) {
      test(
        'late ${failure.runtimeType} leaves cache intact, no uncaught error',
        () async {
          final uncaught = <Object>[];
          final cache = _FakeCache(_cachedText);

          await runZonedGuarded(() async {
            final late = Completer<String>();
            await _repo(
              live: _FakeReader.future(() => late.future),
              cache: cache,
            ).load();
            late.completeError(failure);
            await pumpEventQueue();
          }, (error, _) => uncaught.add(error));

          expect(uncaught, isEmpty);
          expect(cache.writes, 0);
          expect(cache.stored, _cachedText);
        },
      );
    }
  });

  group('cache unusable → bundled', () {
    final failingLive = _FakeReader.error(const SocketException('offline'));

    test('empty cache', () async {
      final result = await _repo(live: failingLive, cache: _FakeCache()).load();

      expect(result.source, ConfigSource.bundled);
      expect(result.config.physics.tiltForce, _bundledTilt);
    });

    test('malformed cached text', () async {
      final result = await _repo(
        live: failingLive,
        cache: _FakeCache('not json at all'),
      ).load();

      expect(result.source, ConfigSource.bundled);
    });

    test('cached config rejected by validation', () async {
      final result = await _repo(
        live: failingLive,
        cache: _FakeCache(_invalidSchemaConfig()),
      ).load();

      expect(result.source, ConfigSource.bundled);
    });

    for (final failure in <Object>[
      const FormatException('corrupted prefs'),
      StateError('prefs bug'),
    ]) {
      test('cache read throws ${failure.runtimeType}', () async {
        final cache = _FakeCache(_cachedText)..readError = failure;

        final result = await _repo(live: failingLive, cache: cache).load();

        expect(result.source, ConfigSource.bundled);
      });
    }
  });

  group('no RuntimeDeck keys', () {
    test('goes straight to bundled without touching cache', () async {
      final cache = _FakeCache(_cachedText);

      final result = await _repo(live: null, cache: cache).load();

      expect(result.source, ConfigSource.bundled);
      expect(cache.reads, 0);
      expect(cache.writes, 0);
    });
  });

  group('bundled asset', () {
    test('invalid bundled config is a fatal build error', () async {
      final repo = _repo(
        live: null,
        cache: _FakeCache(),
        bundled: _FakeReader.text('{}'),
      );

      await expectLater(repo.load(), throwsStateError);
    });
  });
}
