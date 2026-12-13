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

  test('Rellena varios días consecutivos, huecos intermedios y usa el peso anterior', () async {
    final now = DateTime.now();
    final fourDaysAgo = DateTime(now.year, now.month, now.day - 4);
    final twoDaysAgo = DateTime(now.year, now.month, now.day - 2);
    final yesterday = DateTime(now.year, now.month, now.day - 1);

    await DatabaseService().insertEntries([
      WeightEntry(id: 'm_4', date: fourDaysAgo, weightKg: 82.0),
      WeightEntry(id: 'm_2', date: twoDaysAgo, weightKg: 80.0),
    ]);

    final service = WeightService();
    for (var i = 0; i < 50; i++) {
      if (service.isInitialized) break;
      await Future<void>.delayed(const Duration(milliseconds: 20));
    }

    expect(service.isInitialized, isTrue);
    // 4 días atrás (82.0), 3 días atrás (auto 82.0), 2 días atrás (80.0), ayer (auto 80.0)
    expect(service.entries.length, 4);
    expect(service.entries[0].date.day, yesterday.day);
    expect(service.entries[0].weightKg, 80.0);
    expect(service.entries[0].isAuto, isTrue);

    expect(service.entries[1].id, 'm_2');
    expect(service.entries[1].weightKg, 80.0);
    expect(service.entries[1].isAuto, isFalse);

    expect(service.entries[2].weightKg, 82.0);
    expect(service.entries[2].isAuto, isTrue);

    expect(service.entries[3].id, 'm_4');
    expect(service.entries[3].weightKg, 82.0);
    expect(service.entries[3].isAuto, isFalse);

    // Sustitución de automático por manual sin duplicados
    await service.addEntry(weightKg: 79.2, date: yesterday);
    expect(service.entries.length, 4);
    expect(service.entries.first.weightKg, 79.2);
    expect(service.entries.first.isAuto, isFalse);

    // Persistencia de deltas en SQLite tras modificar registros
    final dbEntries = await DatabaseService().getEntries();
    expect(dbEntries.first.delta, -0.8);

    // Reinicio del servicio mantiene los registros automáticos y manuales
    service.dispose();
    final restarted = WeightService();
    for (var i = 0; i < 50; i++) {
      if (restarted.isInitialized) break;
      await Future<void>.delayed(const Duration(milliseconds: 20));
    }
    expect(restarted.entries.length, 4);
    expect(restarted.entries.first.weightKg, 79.2);
    restarted.dispose();
  });

  test('Al eliminar un registro pasado se autorrellena posteriormente y no sobrescribe manuales', () async {
    final now = DateTime.now();
    final twoDaysAgo = DateTime(now.year, now.month, now.day - 2);
    final yesterday = DateTime(now.year, now.month, now.day - 1);

    await DatabaseService().insertEntries([
      WeightEntry(id: 'seed_2', date: twoDaysAgo, weightKg: 80.0),
      WeightEntry(id: 'seed_1', date: yesterday, weightKg: 79.0),
    ]);

    final service1 = WeightService();
    for (var i = 0; i < 50; i++) {
      if (service1.isInitialized) break;
      await Future<void>.delayed(const Duration(milliseconds: 20));
    }

    // No sobrescribe el registro manual existente de ayer
    expect(service1.entries.length, 2);
    expect(service1.entries.first.weightKg, 79.0);
    expect(service1.entries.first.isAuto, isFalse);

    // Eliminar el registro de ayer y comprobar autorrelleno posterior (checkMissingPastDays)
    await service1.deleteEntry('seed_1');
    expect(service1.entries.length, 1);

    await service1.checkMissingPastDays();
    expect(service1.entries.length, 2);
    expect(service1.entries.first.weightKg, 80.0);
    expect(service1.entries.first.isAuto, isTrue);

    service1.dispose();
  });

  test('Compatibilidad con registros anteriores a la migración v4 (sin isAuto)', () {
    final legacyJson = {
      'id': 'legacy_1',
      'date': DateTime(2026, 1, 10).toIso8601String(),
      'weightKg': 75.5,
      'note': 'Antiguo',
      'delta': 0.0,
    };
    final entry = WeightEntry.fromJson(legacyJson);
    expect(entry.isAuto, isFalse);
    expect(entry.weightKg, 75.5);

    final sqliteRowV3 = {
      'id': 'legacy_2',
      'date': DateTime(2026, 1, 11).toIso8601String(),
      'weightKg': 75.0,
      'note': null,
      'delta': -0.5,
      'isAuto': 0,
    };
    final entryFromRow = WeightEntry.fromJson(sqliteRowV3);
    expect(entryFromRow.isAuto, isFalse);
  });
}
