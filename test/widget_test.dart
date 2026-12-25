import 'package:flutter_test/flutter_test.dart';
import 'package:nexusreader/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('sem pasta a estante convida a escolher uma', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const NexusReader());
    await tester.pumpAndSettle();
    expect(find.text('Sua estante começa numa pasta'), findsOneWidget);
    expect(find.text('Adicionar pasta'), findsWidgets);
  });
}
