import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:weightme/app.dart';
import 'package:weightme/models/weight_entry.dart';
import 'package:weightme/services/database_service.dart';
import 'package:weightme/services/weight_service.dart';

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

  test('Rellena automáticamente días pasados sin registro con el peso anterior', () async {
    final now = DateTime.now();
    final twoDaysAgo = DateTime(now.year, now.month, now.day - 2);
    final yesterday = DateTime(now.year, now.month, now.day - 1);

    await DatabaseService().insertEntry(
      WeightEntry(
        id: 'seed_two_days_ago',
        date: twoDaysAgo,
        weightKg: 80.0,
      ),
    );

    final service = WeightService();
    for (var i = 0; i < 50; i++) {
      if (service.isInitialized) break;
      await Future<void>.delayed(const Duration(milliseconds: 20));
    }

    expect(service.isInitialized, isTrue);
    expect(service.entries.length, 2);
    expect(service.entries.first.weightKg, 80.0);
    expect(service.entries.first.isAuto, isTrue);
    expect(service.entries.first.date.year, yesterday.year);
    expect(service.entries.first.date.month, yesterday.month);
    expect(service.entries.first.date.day, yesterday.day);

    // Al introducir el peso real de ayer, sustituye el automático sin duplicar
    await service.addEntry(weightKg: 79.2, date: yesterday);
    expect(service.entries.length, 2);
    expect(service.entries.first.weightKg, 79.2);
    expect(service.entries.first.isAuto, isFalse);

    service.dispose();
  });

  test('No regenera un registro automático eliminado manualmente al reiniciar', () async {
    final now = DateTime.now();
    final twoDaysAgo = DateTime(now.year, now.month, now.day - 2);

    await DatabaseService().insertEntry(
      WeightEntry(
        id: 'seed_two_days_ago',
        date: twoDaysAgo,
        weightKg: 80.0,
      ),
    );

    final service1 = WeightService();
    for (var i = 0; i < 50; i++) {
      if (service1.isInitialized) break;
      await Future<void>.delayed(const Duration(milliseconds: 20));
    }

    expect(service1.entries.length, 2);
    await service1.deleteEntry(service1.entries.first.id);
    expect(service1.entries.length, 1);
    service1.dispose();

    final service2 = WeightService();
    for (var i = 0; i < 50; i++) {
      if (service2.isInitialized) break;
      await Future<void>.delayed(const Duration(milliseconds: 20));
    }

    expect(service2.entries.length, 1);
    service2.dispose();
  });
}
