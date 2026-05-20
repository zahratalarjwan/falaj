import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

class DatabaseService {
  static final DatabaseService _instance = DatabaseService._internal();
  static Database? _db;

  factory DatabaseService() => _instance;
  DatabaseService._internal();

  Future<Database> get db async {
    if (_db != null) return _db!;
    _db = await _initDB();
    return _db!;
  }

  Future<Database> _initDB() async {
    final path = join(await getDatabasesPath(), 'falaj.db');
    return await openDatabase(
      path,
      version: 2,
      onCreate: (db, version) {
        db.execute('''
          CREATE TABLE turns (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            owner_name TEXT NOT NULL,
            falaj_name TEXT,
            start_time TEXT NOT NULL,
            duration_minutes INTEGER NOT NULL,
            reminder_minutes INTEGER NOT NULL DEFAULT 30,
            notes TEXT,
            created_at TEXT DEFAULT CURRENT_TIMESTAMP
          )
        ''');
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await db.execute('ALTER TABLE turns ADD COLUMN reminder_minutes INTEGER NOT NULL DEFAULT 30');
        }
      },
    );
  }

  Future<int> insertTurn(Map<String, dynamic> turn) async {
    final database = await db;
    return await database.insert('turns', turn);
  }

  Future<List<Map<String, dynamic>>> getAllTurns() async {
    final database = await db;
    return await database.query('turns', orderBy: 'start_time ASC');
  }

  Future<void> updateTurn(int id, Map<String, dynamic> turn) async {
    final database = await db;
    await database.update('turns', turn, where: 'id = ?', whereArgs: [id]);
  }

  Future<void> deleteTurn(int id) async {
    final database = await db;
    await database.delete('turns', where: 'id = ?', whereArgs: [id]);
  }
}
