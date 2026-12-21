import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:m_riche_ai/core/network/backend_api.dart';
import 'package:m_riche_ai/main.dart';

class FakeBackendApi implements BackendApi {
  @override
  Future<BackendStatus> checkStatus() async => const BackendStatus(
        isOnline: true,
        message: 'Connecté au serveur M’RICHE AI',
        chatAvailable: false,
        imageAvailable: false,
        videoAvailable: false,
      );
}

void main() {
  group('RenderBackendApi', () {
    test('reports server health and available capabilities', () async {
      final client = MockClient((request) async {
        if (request.url.path == '/health') {
          return http.Response(
            jsonEncode({'status': 'ok', 'service': 'm-riche-ai-api'}),
            200,
          );
        }
        if (request.url.path == '/api/v1/system/capabilities') {
          return http.Response(
            jsonEncode({
              'chat': {'available': true},
              'image': {'available': false},
              'video': {'available': false},
            }),
            200,
          );
        }
        return http.Response('Not found', 404);
      });

      final api = RenderBackendApi(
        client: client,
        baseUrl: 'https://example.onrender.com/',
      );
      final status = await api.checkStatus();

      expect(status.isOnline, isTrue);
      expect(status.chatAvailable, isTrue);
      expect(status.imageAvailable, isFalse);
      expect(status.videoAvailable, isFalse);
      expect(status.message, contains('Connecté'));
    });

    test('reports an offline server when health check fails', () async {
      final client = MockClient(
        (_) async => http.Response('Unavailable', 503),
      );
      final api = RenderBackendApi(
        client: client,
        baseUrl: 'https://example.onrender.com',
      );

      final status = await api.checkStatus();

      expect(status.isOnline, isFalse);
      expect(status.message, contains('503'));
    });
  });

  testWidgets('home screen shows tools and backend connection', (tester) async {
    await tester.pumpWidget(MRicheAiApp(backendApi: FakeBackendApi()));
    await tester.pumpAndSettle();
    expect(find.text("M'RICHE AI"), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Explorez vos outils'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    expect(find.text('Explorez vos outils'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('M’RICHE CHAT'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    expect(find.text('M’RICHE CHAT'), findsOneWidget);
  });
}
