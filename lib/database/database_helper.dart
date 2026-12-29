import 'package:flutter/foundation.dart';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';

class DatabaseHelper {
  DatabaseHelper._internal();

  static final DatabaseHelper instance = DatabaseHelper._internal();

  factory DatabaseHelper() => instance;

  static const String _databaseName = 'class_notes_organizer.db';
  static const int _databaseVersion = 2;

  Future<Database>? _database;

  Future<Database> getDatabase() {
    return _database ??= _initializeDatabase();
  }

  Future<Database> _initializeDatabase() async {
    try {
      if (kIsWeb) {
        databaseFactory = createDatabaseFactoryFfiWeb(
          options: SqfliteFfiWebOptions(indexedDbName: 'sqflite_databases'),
        );
      }

      final databasePath = join(await getDatabasesPath(), _databaseName);

      return await openDatabase(
        databasePath,
        version: _databaseVersion,
        onConfigure: _onConfigure,
        onCreate: _onCreate,
        onUpgrade: _onUpgrade,
      );
    } catch (_) {
      _database = null;
      rethrow;
    }
  }

  static Future<void> _onConfigure(Database database) async {
    await database.execute('PRAGMA foreign_keys = ON');
  }

  static Future<void> _onCreate(Database database, int version) async {
    await database.execute('''
      CREATE TABLE subjects (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        description TEXT,
        createdAt TEXT NOT NULL,
        updatedAt TEXT NOT NULL
      )
    ''');

    await database.execute('''
      CREATE TABLE notes (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        subjectId INTEGER NOT NULL,
        title TEXT NOT NULL,
        content TEXT NOT NULL,
        isPinned INTEGER NOT NULL DEFAULT 0,
        createdAt TEXT NOT NULL,
        updatedAt TEXT NOT NULL,
        FOREIGN KEY (subjectId) REFERENCES subjects (id) ON DELETE CASCADE
      )
    ''');

    await _createAuthenticationTables(database);
  }

  static Future<void> _onUpgrade(
    Database database,
    int oldVersion,
    int newVersion,
  ) async {
    if (oldVersion < 2) {
      await _createAuthenticationTables(database);
    }
  }

  static Future<void> _createAuthenticationTables(
    DatabaseExecutor database,
  ) async {
    await database.execute('''
      CREATE TABLE local_users (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        fullName TEXT NOT NULL,
        email TEXT NOT NULL COLLATE NOCASE UNIQUE,
        passwordSalt TEXT NOT NULL,
        passwordHash TEXT NOT NULL,
        createdAt TEXT NOT NULL
      )
    ''');

    await database.execute('''
      CREATE TABLE app_session (
        id INTEGER PRIMARY KEY CHECK (id = 1),
        userId INTEGER NOT NULL,
        FOREIGN KEY (userId) REFERENCES local_users (id) ON DELETE CASCADE
      )
    ''');
  }
}
