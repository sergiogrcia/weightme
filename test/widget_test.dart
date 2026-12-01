import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:weightme/app.dart';

void main() {
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  Future<void> pumpAppReady(WidgetTester tester) async {
    await tester.pumpWidget(const WeightMeApp());
    for (var i = 0; i < 50; i++) {
      if (find.text('Resumen').evaluate().isNotEmpty) break;
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump();
    }
    await tester.pumpAndSettle();
  }

  testWidgets('La aplicación se inicia', (WidgetTester tester) async {
    await pumpAppReady(tester);

    expect(find.text('Resumen'), findsOneWidget);
    expect(find.text('Inicio'), findsOneWidget);
    expect(find.text('Perfil'), findsOneWidget);
  });

  testWidgets('Botón Añadir abre Añadir peso por defecto y permite cambiar a Historial', (WidgetTester tester) async {
    await pumpAppReady(tester);

    await tester.tap(find.byIcon(Icons.add_rounded));
    await tester.pumpAndSettle();

    expect(find.text('Guardar registro'), findsOneWidget);
    expect(find.text('Historial'), findsOneWidget);

    await tester.tap(find.text('Historial'));
    await tester.pumpAndSettle();

    expect(find.text('No hay registros aún'), findsOneWidget);

    await tester.tap(find.text('Inicio'));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.add_rounded));
    await tester.pumpAndSettle();

    expect(find.text('Guardar registro'), findsOneWidget);
  });
}
