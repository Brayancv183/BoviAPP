import 'package:flutter_test/flutter_test.dart';

import 'package:ganaderia_app/main.dart';

void main() {
  testWidgets('Login page smoke test', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(const GanaderiaApp());
    await tester.pumpAndSettle();

    // Verify that the login page widgets are present.
    expect(find.text('Ganadería App'), findsOneWidget);
    expect(find.text('Administración de Finca Ganadera'), findsOneWidget);
    expect(find.text('INGRESAR'), findsOneWidget);
  });
}
