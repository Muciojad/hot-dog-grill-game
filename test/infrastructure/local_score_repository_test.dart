import 'package:flutter_test/flutter_test.dart';
import 'package:hot_dog_grill/infrastructure/persistence/local_score_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

const _key = 'score.best.v1';

void main() {
  LocalScoreRepository repositoryWith(Map<String, Object> data) {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.withData(data);
    return LocalScoreRepository(SharedPreferencesAsync());
  }

  tearDown(() => SharedPreferencesAsyncPlatform.instance = null);

  test('nothing stored reads as 0', () async {
    expect(await repositoryWith({}).loadBest(), 0);
  });

  test('a saved best reads back', () async {
    final repository = repositoryWith({});

    await repository.saveBest(42);

    expect(await repository.loadBest(), 42);
    expect(await LocalScoreRepository(SharedPreferencesAsync()).loadBest(), 42);
  });

  test('a value of the wrong type reads as 0', () async {
    expect(await repositoryWith({_key: 'twelve'}).loadBest(), 0);
    expect(await repositoryWith({_key: 3.5}).loadBest(), 0);
  });

  test('a negative value reads as 0', () async {
    expect(await repositoryWith({_key: -5}).loadBest(), 0);
  });

  test('a corrupt value stays until the next save overwrites it', () async {
    final repository = repositoryWith({_key: 'junk'});

    expect(await repository.loadBest(), 0);
    expect(await SharedPreferencesAsync().getString(_key), 'junk');

    await repository.saveBest(2);
    expect(await repository.loadBest(), 2);
  });

  test('saving a negative best fails the future and stores nothing', () async {
    final repository = repositoryWith({});

    await expectLater(repository.saveBest(-1), throwsArgumentError);
    expect(await repository.loadBest(), 0);
  });
}
