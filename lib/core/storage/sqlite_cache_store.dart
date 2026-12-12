import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import 'cache_store.dart';

class SqliteCacheStore implements CacheStore {
  SqliteCacheStore._(this._db);

  static const _fileName = 'klan_driver.db';
  static const _entries = 'cache_entries';
  static const _settings = 'settings';

  final Database _db;

  static Future<SqliteCacheStore> open([String? directory]) async {
    final base = directory ?? await getDatabasesPath();
    final db = await openDatabase(
      p.join(base, _fileName),
      version: 1,
      onConfigure: (db) async {
        try {
          await db.rawQuery('PRAGMA secure_delete = ON');
        } on Object {
          return;
        }
      },
      onCreate: (db, version) async {
        await db.execute(
          'CREATE TABLE $_entries ('
          'key TEXT PRIMARY KEY, '
          'etag TEXT, '
          'body TEXT NOT NULL, '
          'fetched_at INTEGER NOT NULL)',
        );
        await db.execute(
          'CREATE TABLE $_settings ('
          'key TEXT PRIMARY KEY, '
          'value TEXT NOT NULL)',
        );
      },
    );
    return SqliteCacheStore._(db);
  }

  static Future<void> discard([String? directory]) async {
    try {
      final base = directory ?? await getDatabasesPath();
      await deleteDatabase(p.join(base, _fileName));
    } on Object {
      return;
    }
  }

  @override
  Future<CacheEntry?> read(String key) async {
    final rows = await _db.query(
      _entries,
      where: 'key = ?',
      whereArgs: [key],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    final row = rows.first;
    return CacheEntry(
      key: key,
      etag: row['etag'] as String?,
      body: row['body']! as String,
      fetchedAt: DateTime.fromMillisecondsSinceEpoch(
        row['fetched_at']! as int,
        isUtc: true,
      ),
    );
  }

  @override
  Future<void> write(CacheEntry entry) => _db.insert(_entries, {
    'key': entry.key,
    'etag': entry.etag,
    'body': entry.body,
    'fetched_at': entry.fetchedAt.toUtc().millisecondsSinceEpoch,
  }, conflictAlgorithm: ConflictAlgorithm.replace);

  @override
  Future<void> clearEntries() async {
    await _db.delete(_entries);
    await _compact();
  }

  Future<void> _compact() async {
    try {
      await _db.execute('VACUUM');
    } on Object {
      return;
    }
  }

  @override
  Future<String?> readSetting(String key) async {
    final rows = await _db.query(
      _settings,
      where: 'key = ?',
      whereArgs: [key],
      limit: 1,
    );
    return rows.isEmpty ? null : rows.first['value']! as String;
  }

  @override
  Future<void> writeSetting(String key, String value) => _db.insert(_settings, {
    'key': key,
    'value': value,
  }, conflictAlgorithm: ConflictAlgorithm.replace);

  @override
  Future<void> clearAll() async {
    await _db.delete(_entries);
    await _db.delete(_settings);
    await _compact();
  }
}
