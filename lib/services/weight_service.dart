import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/weight_entry.dart';
import 'database_service.dart';

class WeightService extends ChangeNotifier {
  WeightService() {
    init();
  }

  static const _legacyEntriesKey = 'weightme_entries_v1';
  static const _legacyProfileKey = 'weightme_profile_v1';
  static const _autoFilledUntilKey = 'weightme_last_autofill_day_v1';

  final DatabaseService _db = DatabaseService();

  List<WeightEntry> _entries = [];
  bool _isInitialized = false;

  bool get isInitialized => _isInitialized;

  List<WeightEntry> get entries => List.unmodifiable(_entries);

  // INICIALIZACIÓN

  Future<void> init() async {
    final dbEntries = await _db.getEntries();

    if (dbEntries.isNotEmpty) {
      _entries = dbEntries;
    } else {
      final prefs = await SharedPreferences.getInstance();
      final entriesJson = prefs.getString(_legacyEntriesKey);

      if (entriesJson != null) {
        try {
          final decoded = jsonDecode(entriesJson);

          if (decoded is List) {
            final migratedEntries = decoded.map((item) {
              if (item is! Map<String, dynamic>) {
                throw const FormatException('Registro no válido');
              }

              return WeightEntry.fromJson(item);
            }).toList();

            _validateEntries(migratedEntries);

            await _db.insertEntries(migratedEntries);
            _entries = migratedEntries;

            await prefs.remove(_legacyEntriesKey);
          }
        } catch (_) {
          // Se conservan los datos antiguos si la migración falla.
        }
      }

      await prefs.remove(_legacyProfileKey);
    }

    _sortEntriesAndCalculateDeltas();
    await _fillMissingPastDays();

    _isInitialized = true;
    notifyListeners();
  }

  Future<void> checkMissingPastDays() async {
    if (!_isInitialized) return;

    final added = await _fillMissingPastDays();
    if (added) {
      notifyListeners();
    }
  }

  Future<bool> _fillMissingPastDays() async {
    if (_entries.isEmpty) return false;

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = DateTime(today.year, today.month, today.day - 1);

    final prefs = await SharedPreferences.getInstance();
    final lastProcessedRaw = prefs.getString(_autoFilledUntilKey);
    DateTime? lastProcessedDay;
    if (lastProcessedRaw != null) {
      final parsed = DateTime.tryParse(lastProcessedRaw);
      if (parsed != null) {
        lastProcessedDay = DateTime(parsed.year, parsed.month, parsed.day);
      }
    }

    if (lastProcessedDay != null && !lastProcessedDay.isBefore(yesterday)) {
      return false;
    }

    final latestEntry = _entries.first;
    final latestDay = DateTime(
      latestEntry.date.year,
      latestEntry.date.month,
      latestEntry.date.day,
    );

    if (!latestDay.isBefore(yesterday)) {
      await prefs.setString(_autoFilledUntilKey, yesterday.toIso8601String());
      return false;
    }

    var startDay = DateTime(latestDay.year, latestDay.month, latestDay.day + 1);
    if (lastProcessedDay != null && !lastProcessedDay.isBefore(latestDay)) {
      startDay = DateTime(
        lastProcessedDay.year,
        lastProcessedDay.month,
        lastProcessedDay.day + 1,
      );
    }

    final missingEntries = <WeightEntry>[];
    var day = startDay;

    while (!day.isAfter(yesterday)) {
      final monthStr = day.month.toString().padLeft(2, '0');
      final dayStr = day.day.toString().padLeft(2, '0');
      missingEntries.add(
        WeightEntry(
          id: 'auto_${day.year}_${monthStr}_$dayStr',
          date: day,
          weightKg: latestEntry.weightKg,
          isAuto: true,
        ),
      );
      day = DateTime(day.year, day.month, day.day + 1);
    }

    await prefs.setString(_autoFilledUntilKey, yesterday.toIso8601String());

    if (missingEntries.isNotEmpty) {
      await _db.insertEntries(missingEntries);
      _entries.addAll(missingEntries);
      _sortEntriesAndCalculateDeltas();
      return true;
    }

    return false;
  }

  // REGISTROS

  Future<void> addEntry({
    required double weightKg,
    required DateTime date,
    String? note,
  }) async {
    final autoEntriesForDay = _entries
        .where(
          (entry) =>
              entry.isAuto &&
              entry.date.year == date.year &&
              entry.date.month == date.month &&
              entry.date.day == date.day,
        )
        .toList();

    for (final autoEntry in autoEntriesForDay) {
      await _db.deleteEntry(autoEntry.id);
      _entries.removeWhere((entry) => entry.id == autoEntry.id);
    }

    final newEntry = WeightEntry(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      date: date,
      weightKg: weightKg,
      note: note,
    );

    await _db.insertEntry(newEntry);

    _entries.add(newEntry);
    _sortEntriesAndCalculateDeltas();

    notifyListeners();
  }

  Future<void> deleteEntry(String id) async {
    await _db.deleteEntry(id);

    _entries.removeWhere((entry) => entry.id == id);
    _sortEntriesAndCalculateDeltas();

    notifyListeners();
  }

  Future<void> restoreEntry(WeightEntry entry) async {
    await _db.insertEntry(entry);

    _entries.add(entry);
    _sortEntriesAndCalculateDeltas();

    notifyListeners();
  }

  Future<void> updateEntry({
    required String id,
    required double weightKg,
    DateTime? date,
    String? note,
  }) async {
    final index = _entries.indexWhere((entry) => entry.id == id);

    if (index == -1) return;

    final updated = _entries[index].copyWith(
      weightKg: weightKg,
      date: date ?? _entries[index].date,
      note: note,
      isAuto: false,
    );

    await _db.updateEntry(updated);

    _entries[index] = updated;
    _sortEntriesAndCalculateDeltas();

    notifyListeners();
  }

  // CÁLCULOS

  double get currentWeight {
    if (_entries.isEmpty) return 0.0;
    return _entries.first.weightKg;
  }

  double get weeklyChange {
    if (_entries.length < 2) return 0.0;

    final now = DateTime.now();
    final weekAgo = now.subtract(const Duration(days: 7));

    WeightEntry? oldestInWeek;

    for (final entry in _entries.reversed) {
      if (!entry.date.isBefore(weekAgo)) {
        oldestInWeek = entry;
        break;
      }
    }

    if (oldestInWeek == null) return 0.0;

    return currentWeight - oldestInWeek.weightKg;
  }

  List<MonthEntries> get historyByMonth {
    final Map<String, List<WeightEntry>> grouped = {};

    const months = [
      'Enero',
      'Febrero',
      'Marzo',
      'Abril',
      'Mayo',
      'Junio',
      'Julio',
      'Agosto',
      'Septiembre',
      'Octubre',
      'Noviembre',
      'Diciembre',
    ];

    for (final entry in _entries) {
      final monthName = '${months[entry.date.month - 1]} ${entry.date.year}';

      grouped.putIfAbsent(monthName, () => []).add(entry);
    }

    return grouped.entries
        .map((item) => MonthEntries(month: item.key, entries: item.value))
        .toList();
  }

  // EXPORTAR JSON

  Future<String?> exportBackupFile() async {
    final backupMap = {
      'version': 2,
      'exportedAt': DateTime.now().toIso8601String(),
      'entries': _entries.map((entry) => entry.toJson()).toList(),
    };

    final content = const JsonEncoder.withIndent('  ').convert(backupMap);
    final bytes = Uint8List.fromList(utf8.encode(content));

    final result = await FilePickerPlatform.instance.saveFile(
      dialogTitle: 'Guardar copia de seguridad',
      fileName: 'weightme_backup.json',
      mimeType: 'application/json',
      bytes: bytes,
    );

    return result?.toString();
  }

  // IMPORTAR JSON

  Future<bool> importBackupFromFile() async {
    final files = await FilePickerPlatform.instance.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['json'],
    );

    if (files.isEmpty) return false;

    final file = files.first;

    if (file.path == null || file.path!.isEmpty) return false;

    try {
      final content = await File(file.path!).readAsString();
      final decoded = jsonDecode(content);

      if (decoded is! Map<String, dynamic>) return false;

      final entriesJson = decoded['entries'];

      if (entriesJson is! List) return false;

      final importedEntries = entriesJson.map((item) {
        if (item is! Map<String, dynamic>) {
          throw const FormatException('Registro no válido');
        }

        return WeightEntry.fromJson(item);
      }).toList();

      _validateEntries(importedEntries);

      await _db.replaceAllEntries(importedEntries);

      _entries = importedEntries;
      _sortEntriesAndCalculateDeltas();

      notifyListeners();
      return true;
    } catch (_) {
      return false;
    }
  }

  // EXPORTAR CSV

  Future<String?> exportCsvFile() async {
    final rows = <List<String>>[
      ['date', 'weightKg', 'note'],
    ];

    for (final entry in _entries) {
      rows.add([
        entry.date.toIso8601String(),
        entry.weightKg.toString(),
        entry.note ?? '',
      ]);
    }

    final content = rows.map(_encodeCsvRow).join('\r\n');
    final bytes = Uint8List.fromList(utf8.encode(content));

    final result = await FilePickerPlatform.instance.saveFile(
      dialogTitle: 'Exportar registros CSV',
      fileName: 'weightme_records.csv',
      mimeType: 'text/csv',
      bytes: bytes,
    );

    return result?.toString();
  }

  // IMPORTAR CSV

  Future<bool> importCsvFromFile() async {
    final files = await FilePickerPlatform.instance.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['csv'],
    );

    if (files.isEmpty) return false;

    final file = files.first;

    if (file.path == null || file.path!.isEmpty) return false;

    try {
      final content = await File(file.path!).readAsString();
      final rows = _parseCsv(content);

      if (rows.isEmpty) return false;

      final headers = rows.first
          .map((header) => header.trim().toLowerCase())
          .toList();

      final dateIndex = headers.indexOf('date');
      final weightIndex = headers.indexOf('weightkg');
      final noteIndex = headers.indexOf('note');

      if (dateIndex == -1 || weightIndex == -1) return false;

      final importedEntries = <WeightEntry>[];

      for (var i = 1; i < rows.length; i++) {
        final row = rows[i];

        if (row.length != headers.length) {
          throw const FormatException('Fila CSV no válida');
        }

        final date = DateTime.parse(row[dateIndex]);
        final weight = double.parse(row[weightIndex]);

        importedEntries.add(
          WeightEntry(
            id: '${DateTime.now().microsecondsSinceEpoch}_$i',
            date: date,
            weightKg: weight,
            note: noteIndex == -1 || row[noteIndex].isEmpty
                ? null
                : row[noteIndex],
          ),
        );
      }

      _validateEntries(importedEntries);

      await _db.replaceAllEntries(importedEntries);

      _entries = importedEntries;
      _sortEntriesAndCalculateDeltas();

      notifyListeners();
      return true;
    } catch (_) {
      return false;
    }
  }

  // RESTABLECER DATOS

  Future<void> resetAllData() async {
    await _db.clearAllEntries();

    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_legacyEntriesKey);
    await prefs.remove(_legacyProfileKey);
    await prefs.remove(_autoFilledUntilKey);

    _entries = [];

    notifyListeners();
  }

  // UTILIDADES PRIVADAS

  void _validateEntries(List<WeightEntry> entries) {
    final ids = <String>{};

    for (final entry in entries) {
      if (entry.id.isEmpty ||
          !entry.weightKg.isFinite ||
          entry.weightKg <= 0 ||
          !ids.add(entry.id)) {
        throw const FormatException('Los registros no son válidos');
      }
    }
  }

  String _encodeCsvRow(List<String> values) {
    return values
        .map((value) {
          final escaped = value.replaceAll('"', '""');

          if (value.contains(',') ||
              value.contains('"') ||
              value.contains('\n') ||
              value.contains('\r')) {
            return '"$escaped"';
          }

          return escaped;
        })
        .join(',');
  }

  List<List<String>> _parseCsv(String content) {
    final rows = <List<String>>[];
    var row = <String>[];
    var field = StringBuffer();
    var insideQuotes = false;

    for (var i = 0; i < content.length; i++) {
      final char = content[i];

      if (char == '"') {
        if (insideQuotes && i + 1 < content.length && content[i + 1] == '"') {
          field.write('"');
          i++;
        } else {
          insideQuotes = !insideQuotes;
        }
      } else if (char == ',' && !insideQuotes) {
        row.add(field.toString());
        field = StringBuffer();
      } else if ((char == '\n' || char == '\r') && !insideQuotes) {
        if (char == '\r' && i + 1 < content.length && content[i + 1] == '\n') {
          i++;
        }

        row.add(field.toString());

        if (row.any((value) => value.isNotEmpty)) {
          rows.add(row);
        }

        row = [];
        field = StringBuffer();
      } else {
        field.write(char);
      }
    }

    if (insideQuotes) {
      throw const FormatException('CSV con comillas sin cerrar');
    }

    if (field.isNotEmpty || row.isNotEmpty) {
      row.add(field.toString());

      if (row.any((value) => value.isNotEmpty)) {
        rows.add(row);
      }
    }

    return rows;
  }

  void _sortEntriesAndCalculateDeltas() {
    _entries.sort((a, b) => b.date.compareTo(a.date));

    for (var i = 0; i < _entries.length; i++) {
      if (i == _entries.length - 1) {
        _entries[i] = _entries[i].copyWith(delta: 0.0);
      } else {
        final previousWeight = _entries[i + 1].weightKg;
        final delta = _entries[i].weightKg - previousWeight;

        _entries[i] = _entries[i].copyWith(
          delta: double.parse(delta.toStringAsFixed(1)),
        );
      }
    }
  }
}
