import 'package:flutter_test/flutter_test.dart';
import 'package:hot_dog_grill/infrastructure/config/runtime_deck_config_reader.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  late http.Request captured;

  RuntimeDeckConfigReader reader(
    http.Response response, {
    String baseUrl = 'https://deck.example.dev',
    String configKey = 'grill-config',
  }) => RuntimeDeckConfigReader(
    client: MockClient((request) async {
      captured = request;
      return response;
    }),
    baseUrl: baseUrl,
    apiKey: ' secret-key ',
    configKey: configKey,
  );

  test('200 returns raw body from the configuration endpoint', () async {
    final body = await reader(http.Response('{"a":1}', 200)).read();

    expect(body, '{"a":1}');
    expect(captured.method, 'GET');
    expect(
      captured.url.toString(),
      'https://deck.example.dev/runtime/configuration/grill-config',
    );
    expect(captured.headers['X-API-Key'], 'secret-key');
    expect(captured.headers['Accept'], 'application/json');
  });

  test('trailing slash and base path in baseUrl are handled', () async {
    await reader(
      http.Response('{}', 200),
      baseUrl: ' https://deck.example.dev/api/ ',
    ).read();

    expect(
      captured.url.toString(),
      'https://deck.example.dev/api/runtime/configuration/grill-config',
    );
  });

  test('config key is encoded as a single path segment', () async {
    await reader(http.Response('{}', 200), configKey: 'a b/c').read();

    expect(
      captured.url.toString(),
      'https://deck.example.dev/runtime/configuration/a%20b%2Fc',
    );
  });

  for (final status in [204, 302, 401, 404, 500]) {
    test('HTTP $status throws ConfigFetchException', () async {
      await expectLater(
        reader(http.Response('error', status)).read(),
        throwsA(
          isA<ConfigFetchException>().having(
            (e) => e.statusCode,
            'statusCode',
            status,
          ),
        ),
      );
    });
  }
}
