import 'dart:convert';
import 'package:http/http.dart' as http;

class ModelManagerApi {
  ModelManagerApi({required String baseUrl, http.Client? client})
      : _baseUrl = baseUrl.replaceFirst(RegExp(r'/+$'), ''),
        _client = client ?? http.Client();

  final String _baseUrl;
  final http.Client _client;

  Uri _uri(String path) => Uri.parse('$_baseUrl/api/v1/model-manager/$path');

  Future<List<Map<String, dynamic>>> getModels({String? family}) async {
    final uri = _uri('models').replace(
      queryParameters: family == null || family.isEmpty ? null : {'family': family},
    );
    final response = await _client.get(uri).timeout(const Duration(seconds: 20));
    _check(response);
    return (jsonDecode(response.body) as List).cast<Map<String, dynamic>>();
  }

  Future<List<Map<String, dynamic>>> getProfiles() async {
    final response = await _client.get(_uri('profiles')).timeout(const Duration(seconds: 20));
    _check(response);
    return (jsonDecode(response.body) as List).cast<Map<String, dynamic>>();
  }

  Future<List<Map<String, dynamic>>> getProviders() async {
    final response = await _client.get(_uri('providers')).timeout(const Duration(seconds: 20));
    _check(response);
    return (jsonDecode(response.body) as List).cast<Map<String, dynamic>>();
  }

  Future<List<Map<String, dynamic>>> getInstallations() async {
    final response = await _client.get(_uri('installations')).timeout(const Duration(seconds: 20));
    _check(response);
    return (jsonDecode(response.body) as List).cast<Map<String, dynamic>>();
  }

  Future<Map<String, dynamic>> getRegistry() async {
    final response = await _client.get(_uri('registry')).timeout(const Duration(seconds: 20));
    _check(response);
    return jsonDecode(response.body) as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> getMonitoring() async {
    final response = await _client.get(_uri('monitoring')).timeout(const Duration(seconds: 20));
    _check(response);
    return jsonDecode(response.body) as Map<String, dynamic>;
  }

  Future<void> startInstallation({
    required String token,
    required String modelId,
    required String revision,
  }) async {
    final response = await _client.post(
      _uri('installations'),
      headers: {'Content-Type': 'application/json', 'Authorization': 'Bearer $token'},
      body: jsonEncode({'model_id': modelId, 'revision': revision}),
    ).timeout(const Duration(seconds: 30));
    _check(response);
  }

  Future<Map<String, dynamic>> testInstallation({
    required String token,
    required String installationId,
    required String prompt,
  }) async {
    final response = await _client.post(
      _uri('installations/$installationId/test'),
      headers: {'Content-Type': 'application/json', 'Authorization': 'Bearer $token'},
      body: jsonEncode({'prompt': prompt, 'max_new_tokens': 48}),
    ).timeout(const Duration(minutes: 6));
    _check(response);
    return jsonDecode(response.body) as Map<String, dynamic>;
  }

  Future<void> activateInstallation({
    required String token,
    required String installationId,
  }) async {
    final response = await _client.post(
      _uri('installations/$installationId/activate'),
      headers: {'Authorization': 'Bearer $token'},
    ).timeout(const Duration(seconds: 30));
    _check(response);
  }

  Future<void> createProfile({
    required String token,
    required String name,
    required String modelId,
    required String providerId,
    required String revision,
  }) async {
    final response = await _client.post(
      _uri('profiles'),
      headers: {'Content-Type': 'application/json', 'Authorization': 'Bearer $token'},
      body: jsonEncode({
        'name': name,
        'model_id': modelId,
        'runtime_provider_id': providerId,
        'revision': revision,
      }),
    ).timeout(const Duration(seconds: 20));
    _check(response);
  }

  void _check(http.Response response) {
    if (response.statusCode >= 200 && response.statusCode < 300) return;
    var message = 'Erreur HTTP ${response.statusCode}';
    try {
      message = (jsonDecode(response.body) as Map<String, dynamic>)['detail']?.toString() ?? message;
    } catch (_) {}
    throw Exception(message);
  }

  void close() => _client.close();
}
