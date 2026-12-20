import 'dart:convert';

import 'package:http/http.dart' as http;

/// Override with --dart-define=API_BASE_URL=https://your-service.onrender.com
const defaultApiBaseUrl = String.fromEnvironment(
  'API_BASE_URL',
  defaultValue: 'https://m-riche-ai.onrender.com',
);

class BackendStatus {
  const BackendStatus({
    required this.isOnline,
    required this.message,
    this.chatAvailable = false,
    this.imageAvailable = false,
    this.videoAvailable = false,
  });

  final bool isOnline;
  final String message;
  final bool chatAvailable;
  final bool imageAvailable;
  final bool videoAvailable;
}

abstract interface class BackendApi {
  Future<BackendStatus> checkStatus();
}

class RenderBackendApi implements BackendApi {
  RenderBackendApi({http.Client? client, String baseUrl = defaultApiBaseUrl})
      : _client = client ?? http.Client(),
        _baseUrl = baseUrl.replaceFirst(RegExp(r'/+$'), '');

  final http.Client _client;
  final String _baseUrl;

  @override
  Future<BackendStatus> checkStatus() async {
    try {
      final healthResponse = await _client
          .get(Uri.parse('$_baseUrl/health'))
          .timeout(const Duration(seconds: 15));
      if (healthResponse.statusCode != 200) {
        return BackendStatus(
          isOnline: false,
          message: 'Le serveur a répondu (code HTTP ${healthResponse.statusCode}).',
        );
      }
      final health = jsonDecode(healthResponse.body) as Map<String, dynamic>;
      if (health['status'] != 'ok') {
        return const BackendStatus(isOnline: false, message: 'Le serveur est momentanément indisponible.');
      }

      try {
        final response = await _client
            .get(Uri.parse('$_baseUrl/api/v1/system/capabilities'))
            .timeout(const Duration(seconds: 15));
        if (response.statusCode == 200) {
          final data = jsonDecode(response.body) as Map<String, dynamic>;
          final chat = data['chat'] as Map<String, dynamic>? ?? {};
          final image = data['image'] as Map<String, dynamic>? ?? {};
          final video = data['video'] as Map<String, dynamic>? ?? {};
          return BackendStatus(
            isOnline: true,
            message: 'Connecté au serveur M’RICHE AI',
            chatAvailable: chat['available'] == true,
            imageAvailable: image['available'] == true,
            videoAvailable: video['available'] == true,
          );
        }
      } catch (_) {
        // The health endpoint still confirms that the API is reachable.
      }
      return const BackendStatus(isOnline: true, message: 'Serveur connecté ; capacités non vérifiées.');
    } catch (_) {
      return const BackendStatus(isOnline: false, message: 'Connexion impossible. Vérifiez Internet puis réessayez.');
    }
  }

  void close() => _client.close();
}
