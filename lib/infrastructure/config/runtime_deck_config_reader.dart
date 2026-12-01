import 'package:http/http.dart' as http;

import '../../config/config_repository.dart';

/// Odpowiedź RuntimeDeck inna niż 200 (401 zły klucz, 404 brak configu…).
final class ConfigFetchException implements Exception {
  const ConfigFetchException(this.statusCode);

  final int statusCode;

  @override
  String toString() => 'ConfigFetchException: HTTP $statusCode';
}

/// `GET {baseUrl}/runtime/configuration/{configKey}` z nagłówkiem `X-API-Key`
/// (docs/runtimedeckAPi.txt). Timeout nakłada `LayeredConfigRepository`;
/// nie anuluje on żądania, więc właściciel [http.Client] (bootstrap)
/// odpowiada za jego `close()`.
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
