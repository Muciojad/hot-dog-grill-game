import 'package:http/http.dart' as http;

import '../../config/config_repository.dart';

/// Non-200 RuntimeDeck response (401 bad key, 404 missing config…).
final class ConfigFetchException implements Exception {
  const ConfigFetchException(this.statusCode);

  final int statusCode;

  @override
  String toString() => 'ConfigFetchException: HTTP $statusCode';
}

/// `GET {baseUrl}/runtime/configuration/{configKey}` with an `X-API-Key` header
/// (docs/runtimedeckAPi.txt). `LayeredConfigRepository` applies the timeout;
/// it does not cancel the request, so the [http.Client] owner (bootstrap)
/// is responsible for calling `close()`.
final class RuntimeDeckConfigReader implements ConfigSourceReader {
  RuntimeDeckConfigReader({
    required this._client,
    required String baseUrl,
    required String apiKey,
    required String configKey,
  }) : _apiKey = apiKey.trim(),
       _uri = _configUri(baseUrl, configKey);

  final http.Client _client;
  final String _apiKey;
  final Uri _uri;

  @override
  Future<String> read() async {
    final response = await _client.get(
      _uri,
      headers: {'X-API-Key': _apiKey, 'Accept': 'application/json'},
    );
    if (response.statusCode != 200) {
      throw ConfigFetchException(response.statusCode);
    }
    return response.body;
  }

  static Uri _configUri(String baseUrl, String configKey) {
    final base = Uri.parse(baseUrl.trim());
    final basePath = base.pathSegments.where((s) => s.isNotEmpty);
    return base.replace(
      pathSegments: [
        ...basePath,
        'runtime',
        'configuration',
        configKey.trim(),
      ],
    );
  }
}
