import 'package:flutter_test/flutter_test.dart';
import 'package:m_riche_ai/main.dart';

void main() {
  testWidgets('home screen shows M\'RICHE AI tools', (tester) async {
    await tester.pumpWidget(const MRicheAiApp());

    expect(find.text("M'RICHE AI"), findsOneWidget);
    expect(find.text('Explorez vos outils'), findsOneWidget);
    expect(find.text('M’RICHE CHAT'), findsOneWidget);
  });
}
