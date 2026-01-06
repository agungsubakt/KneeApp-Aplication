import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../models/pressure_history.dart';

class DatabaseService {
  Database? _database;

  Future<Database> get database async {
    if (_database != null) {
      return _database!;
    }
    _database = await _initDatabase();
    return _database!;
  }

  Future<String> get fullPath async {
    const name = 'knee_app.db';
    final path = await getDatabasesPath();
    return join(path, name);
  }

  Future<Database> _initDatabase() async {
    final path = await fullPath;
    return await openDatabase(
      path,
      version: 1, 
      onCreate: _onCreate,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE history(
        id INTEGER PRIMARY KEY,
        pressure REAL,
        category TEXT,
        timestamp TEXT
      )
    ''');
  }

  Future<void> insertHistory(PressureHistory history) async {
    final db = await database;
    await db.insert('history', history.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<List<PressureHistory>> getHistory() async {
    final db = await database;
    final maps = await db.query(
      'history',
      orderBy: 'timestamp DESC',
    );

    return List.generate(maps.length, (i) {
      return PressureHistory.fromMap(maps[i]);
    });
  }

  Future<void> clearHistory() async {
    final db = await database;
    await db.delete('history');
  }
}