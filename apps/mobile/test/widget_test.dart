import 'package:flutter_test/flutter_test.dart';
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
  testWidgets('home screen shows tools and backend connection', (tester) async {
    await tester.pumpWidget(MRicheAiApp(backendApi: FakeBackendApi()));
    await tester.pumpAndSettle();
    expect(find.text("M'RICHE AI"), findsOneWidget);
    expect(find.text('Explorez vos outils'), findsOneWidget);
    expect(find.text('M’RICHE CHAT'), findsOneWidget);
    expect(find.text('Connecté au serveur M’RICHE AI'), findsOneWidget);
    expect(find.text('Chat : bientôt'), findsOneWidget);
  });
}
