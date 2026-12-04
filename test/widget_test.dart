import 'package:flutter_test/flutter_test.dart';
import 'package:consultas_terapeuticas/main.dart';

void main() {
  testWidgets('muestra el inicio de sesión', (tester) async {
    await tester.pumpWidget(const ConsultasApp());
    await tester.pumpAndSettle();
    expect(find.text('Inicio de sesión'), findsWidgets);
  });
}