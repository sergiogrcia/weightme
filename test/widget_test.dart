import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:weightme/app.dart';
import 'package:weightme/services/database_service.dart';

void main() {
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await DatabaseService().clearAllEntries();
  });

  Future<void> pumpAppReady(WidgetTester tester) async {
    await tester.pumpWidget(const WeightMeApp());
    for (var i = 0; i < 50; i++) {
      if (find.text('Bienvenido a WeightMe').evaluate().isNotEmpty ||
          find.text('Resumen').evaluate().isNotEmpty) {
        break;
      }
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump();
    }
    await tester.pumpAndSettle();
  }

  Future<void> completeOnboarding(WidgetTester tester, String weight) async {
    expect(find.text('Bienvenido a WeightMe'), findsOneWidget);
    await tester.enterText(find.byType(TextFormField), weight);
    await tester.tap(find.text('Comenzar'));
    for (var i = 0; i < 50; i++) {
      if (find.text('Resumen').evaluate().isNotEmpty) break;
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump();
    }
    await tester.pumpAndSettle();
  }

  testWidgets('La aplicación solicita peso inicial en onboarding y entra a Resumen', (WidgetTester tester) async {
    await pumpAppReady(tester);
    await completeOnboarding(tester, '75.0');

    expect(find.text('Resumen'), findsOneWidget);
  });

  testWidgets('Botón Añadir abre Añadir peso por defecto y permite cambiar a Historial', (WidgetTester tester) async {
    await pumpAppReady(tester);
    await completeOnboarding(tester, '75.0');

    await tester.tap(find.byIcon(Icons.add_rounded));
    await tester.pumpAndSettle();

    expect(find.text('Guardar registro'), findsOneWidget);
    expect(find.text('Historial'), findsOneWidget);

    await tester.tap(find.text('Historial'));
    await tester.pumpAndSettle();

    expect(find.text('75.0 kg'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.arrow_back));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.add_rounded));
    await tester.pumpAndSettle();

    expect(find.text('Guardar registro'), findsOneWidget);
  });
}
