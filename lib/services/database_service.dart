import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import '../models/weight_entry.dart';

class DatabaseService {
  static final DatabaseService _instance = DatabaseService._internal();

  factory DatabaseService() => _instance;

  DatabaseService._internal();

  Database? _db;

  Future<Database> get database async {
    if (_db != null) return _db!;

    _db = await _initDatabase();
    return _db!;
  }

  Future<Database> _initDatabase() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, 'weightme_app.db');

    return openDatabase(
      path,
      version: 4,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE entries (
            id TEXT PRIMARY KEY,
            date TEXT NOT NULL,
            weightKg REAL NOT NULL,
            note TEXT,
            delta REAL NOT NULL DEFAULT 0.0,
            isAuto INTEGER NOT NULL DEFAULT 0
          )
        ''');
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 3) {
          await db.execute('DROP TABLE IF EXISTS profile');
        }
        if (oldVersion < 4) {
          try {
            await db.execute(
              'ALTER TABLE entries ADD COLUMN isAuto INTEGER NOT NULL DEFAULT 0',
            );
          } catch (_) {}
        }
      },
    );
  }

  Map<String, dynamic> _entryToRow(WeightEntry entry) {
    final row = entry.toJson();
    row['isAuto'] = entry.isAuto ? 1 : 0;
    return row;
  }

  // Entries CRUD

  Future<List<WeightEntry>> getEntries() async {
    final db = await database;

    final maps = await db.query('entries', orderBy: 'date DESC');

    return maps.map((map) => WeightEntry.fromJson(map)).toList();
  }

  Future<void> insertEntry(WeightEntry entry) async {
    final db = await database;

    await db.insert(
      'entries',
      _entryToRow(entry),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> insertEntries(List<WeightEntry> entries) async {
    final db = await database;
    final batch = db.batch();

    for (final entry in entries) {
      batch.insert(
        'entries',
        _entryToRow(entry),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }

    await batch.commit(noResult: true);
  }

  Future<void> updateEntry(WeightEntry entry) async {
    final db = await database;

    await db.update(
      'entries',
      _entryToRow(entry),
      where: 'id = ?',
      whereArgs: [entry.id],
    );
  }

  Future<void> deleteEntry(String id) async {
    final db = await database;

    await db.delete('entries', where: 'id = ?', whereArgs: [id]);
  }

  // Data management

  Future<void> replaceAllEntries(List<WeightEntry> entries) async {
    final db = await database;

    await db.transaction((txn) async {
      await txn.delete('entries');

      for (final entry in entries) {
        await txn.insert(
          'entries',
          _entryToRow(entry),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
    });
  }

  Future<void> clearAllEntries() async {
    final db = await database;

    await db.transaction((txn) async {
      await txn.delete('entries');
    });
  }
}
