import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rentaya/features/rent_requests/presentation/screens/rent_request_screen.dart';

void main() {
  group('RentRequestScreen Widget Tests', () {
    testWidgets('renderiza los requisitos y botón de envío', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(home: RentRequestScreen()),
      );

      expect(find.text('Solicitud de Renta'), findsOneWidget);
      expect(find.text('Documentación requerida'), findsOneWidget);
      expect(
        find.text('Identificación Oficial (INE/Pasaporte)'),
        findsOneWidget,
      );
      expect(find.text('Comprobante de Ingresos'), findsOneWidget);
      expect(find.text('Subir'), findsOneWidget);
      expect(find.text('Enviar Solicitud'), findsOneWidget);
    });

    testWidgets(
        'muestra advertencia si se intenta enviar sin adjuntar comprobante',
        (tester) async {
      await tester.pumpWidget(
        const MaterialApp(home: RentRequestScreen()),
      );

      await tester.tap(find.text('Enviar Solicitud'));
      await tester.pump();

      expect(
        find.text('Adjunta tu comprobante de ingresos para continuar'),
        findsOneWidget,
      );
    });

    testWidgets('permite adjuntar comprobante de ingresos y escribir mensaje',
        (tester) async {
      await tester.pumpWidget(
        const MaterialApp(home: RentRequestScreen()),
      );

      await tester.tap(find.text('Subir'));
      await tester.pump();

      expect(find.text('Subir'), findsNothing);
      expect(
        find.text('Comprobante adjuntado correctamente'),
        findsOneWidget,
      );

      await tester.enterText(
        find.byType(TextField),
        'Me interesa rentar a partir del próximo mes.',
      );
      expect(
        find.text('Me interesa rentar a partir del próximo mes.'),
        findsOneWidget,
      );
    });

    testWidgets('permite alternar la verificación de INE', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(home: RentRequestScreen()),
      );

      expect(find.byIcon(Icons.check_circle), findsOneWidget);
      expect(find.byIcon(Icons.radio_button_unchecked), findsNothing);

      await tester.tap(find.text('Identificación Oficial (INE/Pasaporte)'));
      await tester.pump();

      expect(find.byIcon(Icons.radio_button_unchecked), findsOneWidget);
    });
  });
}