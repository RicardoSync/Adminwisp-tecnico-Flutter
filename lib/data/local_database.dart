import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../models/app_log.dart';
import '../models/app_settings.dart';

class LocalDatabase {
  LocalDatabase._();

  static final LocalDatabase instance = LocalDatabase._();

  static const String _dbName = 'adminwisp_tecnico.db';
  static const int _dbVersion = 1;

  static const String settingsTable = 'app_settings';
  static const String logsTable = 'app_logs';

  Database? _database;

  Future<Database> get database async {
    final existing = _database;
    if (existing != null && existing.isOpen) {
      return existing;
    }
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final dbDir = await getDatabasesPath();
    final dbPath = p.join(dbDir, _dbName);

    return openDatabase(
      dbPath,
      version: _dbVersion,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE $settingsTable (
            id INTEGER PRIMARY KEY CHECK (id = 1),
            base_url TEXT NOT NULL,
            security_token TEXT NOT NULL,
            subdomain TEXT NOT NULL,
            technician_user_id INTEGER NOT NULL,
            updated_at TEXT NOT NULL
          )
        ''');

        await db.execute('''
          CREATE TABLE $logsTable (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            level TEXT NOT NULL,
            category TEXT NOT NULL,
            action TEXT NOT NULL,
            message TEXT NOT NULL,
            details TEXT,
            created_at TEXT NOT NULL,
            log_date TEXT NOT NULL
          )
        ''');

        await db.execute(
          'CREATE INDEX idx_app_logs_date_created ON $logsTable (log_date, created_at DESC)',
        );
      },
    );
  }

  Future<AppSettings?> getSettings() async {
    final db = await database;
    final rows = await db.query(
      settingsTable,
      where: 'id = ?',
      whereArgs: const [AppSettings.singletonId],
      limit: 1,
    );
    if (rows.isEmpty) {
      return null;
    }
    return AppSettings.fromMap(rows.first);
  }

  Future<AppSettings> upsertSettings(AppSettings settings) async {
    final db = await database;
    final normalized = AppSettings(
      id: AppSettings.singletonId,
      baseUrl: settings.baseUrl.trim(),
      securityToken: settings.securityToken.trim(),
      subdomain: settings.subdomain.trim(),
      technicianUserId: settings.technicianUserId,
      updatedAt: settings.updatedAt,
    );

    await db.insert(
      settingsTable,
      normalized.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    return normalized;
  }

  Future<int> deleteSettings() async {
    final db = await database;
    return db.delete(
      settingsTable,
      where: 'id = ?',
      whereArgs: const [AppSettings.singletonId],
    );
  }

  Future<int> insertLog(AppLog log) async {
    final db = await database;
    return db.insert(logsTable, log.toMap());
  }

  Future<List<AppLog>> getLogsByDate(
    DateTime date, {
    List<LogLevel>? levels,
  }) async {
    final db = await database;
    final dateKey = AppLog.formatDateKey(date);

    String whereClause = 'log_date = ?';
    final List<Object?> whereArgs = [dateKey];

    if (levels != null && levels.isNotEmpty) {
      final placeholders = List.filled(levels.length, '?').join(', ');
      whereClause = '$whereClause AND level IN ($placeholders)';
      whereArgs.addAll(levels.map((level) => level.dbValue));
    }

    final rows = await db.query(
      logsTable,
      where: whereClause,
      whereArgs: whereArgs,
      orderBy: 'created_at DESC, id DESC',
    );
    return rows.map(AppLog.fromMap).toList();
  }

  Future<int> deleteLogsByDate(DateTime date) async {
    final db = await database;
    final dateKey = AppLog.formatDateKey(date);
    return db.delete(
      logsTable,
      where: 'log_date = ?',
      whereArgs: [dateKey],
    );
  }

  Future<void> close() async {
    final db = _database;
    if (db != null && db.isOpen) {
      await db.close();
    }
    _database = null;
  }
}

