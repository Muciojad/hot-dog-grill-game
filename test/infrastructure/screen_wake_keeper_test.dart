import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:hot_dog_grill/infrastructure/platform/screen_wake_keeper.dart';
import 'package:hot_dog_grill/infrastructure/platform/screen_wake_lock_api.dart';

// The stream is closed in tearDown.
// ignore_for_file: close_sinks
final class _FakeApi implements ScreenWakeLockApi {
  _FakeApi({this.isSupported = true});

  @override
  final bool isSupported;

  final StreamController<void> visible = StreamController.broadcast();
  int requests = 0;
  int releases = 0;
  Object? refuseWith;
  Completer<void>? gate;

  @override
  Future<ReleaseWakeLock> request() async {
    requests++;
    final error = refuseWith;
    final pending = gate;
    if (pending != null) await pending.future;
    if (error != null) throw error;
    return () async => releases++;
  }

  @override
  Stream<void> get becameVisible => visible.stream;
}

void main() {
  late _FakeApi api;
  late List<Object> errors;
  late ScreenWakeKeeper keeper;

  setUp(() {
    api = _FakeApi();
    errors = [];
    keeper = ScreenWakeKeeper(api, onError: errors.add);
  });

  tearDown(() => api.visible.close());

  test('nothing is requested before the run starts', () async {
    api.visible.add(null);
    await pumpEventQueue();

    expect(api.requests, 0);
    expect(keeper.isHeld, isFalse);
  });

  test('keepOn takes the lock once, repeated calls do not stack', () async {
    keeper
      ..keepOn()
      ..keepOn();
    await pumpEventQueue();
    keeper.keepOn();
    await pumpEventQueue();

    expect(api.requests, 1);
    expect(keeper.isHeld, isTrue);
  });

  test('the lock is taken again each time the page becomes visible', () async {
    keeper.keepOn();
    await pumpEventQueue();
    api.visible.add(null);
    await pumpEventQueue();

    expect(api.requests, 2);
    api.visible.add(null);
    await pumpEventQueue();
    expect(api.requests, 3);
    expect(keeper.isHeld, isTrue);
  });

  test('a refused request is retried by the next keepOn (gesture)', () async {
    api.refuseWith = StateError('needs user activation');
    keeper.keepOn();
    await pumpEventQueue();
    expect(keeper.isHeld, isFalse);

    api.refuseWith = null;
    keeper.keepOn();
    await pumpEventQueue();

    expect(keeper.isHeld, isTrue);
    expect(api.requests, 2);
    expect(errors, [isA<StateError>()]);
  });

  test(
    'a refused request is reported and retried on the next visibility',
    () async {
      api.refuseWith = StateError('page hidden');
      keeper.keepOn();
      await pumpEventQueue();

      expect(keeper.isHeld, isFalse);
      expect(errors, [isA<StateError>()]);

      api.refuseWith = null;
      api.visible.add(null);
      await pumpEventQueue();
      expect(keeper.isHeld, isTrue);
    },
  );

  test(
    'visibility during a refused request still ends with a held lock',
    () async {
      final gate = api.gate = Completer<void>();
      api.refuseWith = StateError('page hidden');
      keeper.keepOn();
      await pumpEventQueue();
      api.visible.add(null);
      await pumpEventQueue();
      expect(api.requests, 1, reason: 'no second request while one is open');

      api
        ..refuseWith = null
        ..gate = null;
      gate.complete();
      await pumpEventQueue();

      expect(api.requests, 2);
      expect(keeper.isHeld, isTrue);
    },
  );

  test('every lock taken is given back by dispose', () async {
    keeper.keepOn();
    await pumpEventQueue();
    api.visible.add(null);
    await pumpEventQueue();
    await keeper.dispose();
    await pumpEventQueue();

    expect(api.requests, 2);
    expect(api.releases, api.requests);
  });

  test('keepOn after dispose and a second dispose do nothing', () async {
    await keeper.dispose();
    keeper.keepOn();
    await pumpEventQueue();
    await keeper.dispose();

    expect(api.requests, 0);
    expect(api.releases, 0);
  });

  test('an unsupported platform is a silent no-op', () async {
    final unsupported = _FakeApi(isSupported: false);
    final quiet = ScreenWakeKeeper(unsupported, onError: errors.add)..keepOn();
    await pumpEventQueue();

    expect(unsupported.requests, 0);
    expect(errors, isEmpty);
    await quiet.dispose();
  });

  test('dispose releases the held lock and stops listening', () async {
    keeper.keepOn();
    await pumpEventQueue();
    await keeper.dispose();

    expect(api.releases, 1);
    expect(keeper.isHeld, isFalse);
    expect(api.visible.hasListener, isFalse);
  });

  test('a lock granted after dispose is given straight back', () async {
    api.gate = Completer<void>();
    keeper.keepOn();
    await pumpEventQueue();
    await keeper.dispose();
    api.gate!.complete();
    await pumpEventQueue();

    expect(api.releases, 1);
    expect(keeper.isHeld, isFalse);
  });
}
