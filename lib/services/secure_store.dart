import 'dart:io';

import 'package:sqflite_sqlcipher/sqflite.dart';

/// 本地加密存储后端抽象。
///
/// 生产使用 [SqlCipherStore]（SQLCipher 加密的 SQLite）；
/// 测试通过 `StorageService.debugStoreFactory` 注入 [MemoryStore]，
/// 避免依赖平台插件与原生加密库。
abstract class SecureStore {
  /// 打开（或创建）存储。
  ///
  /// [password] 为 SQLCipher 密码（由 Hive 数据密钥派生）。
  Future<void> open({required String path, required String password});

  /// 读取全部日志：日期键（yyyy-MM-dd）→ JSON 字符串。
  Future<Map<String, String>> readLogs();

  /// 读取设置 JSON；不存在时返回 null。
  Future<String?> readSettings();

  /// 写入单条日志（同日覆盖）。
  Future<void> writeLog(String dateKey, String payload);

  /// 批量写入日志（同日覆盖）。
  Future<void> writeLogs(Map<String, String> values);

  /// 删除某天的日志。
  Future<void> deleteLog(String dateKey);

  /// 写入设置 JSON。
  Future<void> writeSettings(String payload);

  /// 读取迁移标记等元数据。
  Future<String?> readMeta(String key);

  /// 写入元数据。
  Future<void> writeMeta(String key, String value);

  /// 清空全部日志与设置（保留库文件）。
  Future<void> clear();

  /// 关闭并删除整个加密库。
  Future<void> closeAndDelete();

  /// 仅关闭，不删除数据。
  Future<void> close();
}

/// 内存实现：仅用于单元 / Widget 测试。
class MemoryStore implements SecureStore {
  final Map<String, String> _logs = <String, String>{};
  final Map<String, String> _meta = <String, String>{};
  String? _settings;

  @override
  Future<void> open({required String path, required String password}) async {}

  @override
  Future<Map<String, String>> readLogs() async => Map<String, String>.of(_logs);

  @override
  Future<String?> readSettings() async => _settings;

  @override
  Future<void> writeLog(String dateKey, String payload) async {
    _logs[dateKey] = payload;
  }

  @override
  Future<void> writeLogs(Map<String, String> values) async {
    _logs.addAll(values);
  }

  @override
  Future<void> deleteLog(String dateKey) async {
    _logs.remove(dateKey);
  }

  @override
  Future<void> writeSettings(String payload) async {
    _settings = payload;
  }

  @override
  Future<String?> readMeta(String key) async => _meta[key];

  @override
  Future<void> writeMeta(String key, String value) async {
    _meta[key] = value;
  }

  @override
  Future<void> clear() async {
    _logs.clear();
    _settings = null;
  }

  @override
  Future<void> closeAndDelete() async {
    _logs.clear();
    _meta.clear();
    _settings = null;
  }

  @override
  Future<void> close() async {}
}

/// SQLCipher 加密的 SQLite 实现（Android / iOS / macOS）。
class SqlCipherStore implements SecureStore {
  static const int schemaVersion = 1;

  Database? _db;
  String? _path;

  Database get _requireDb {
    final db = _db;
    if (db == null) throw StateError('SQLCipher 数据库尚未打开');
    return db;
  }

  @override
  Future<void> open({required String path, required String password}) async {
    _path = path;
    _db = await openDatabase(
      path,
      password: password,
      version: schemaVersion,
      onCreate: (db, version) async {
        await _createTables(db);
      },
    );
    // 兼容异常中断 / 旧库：确保表存在。
    await _createTables(_requireDb);
  }

  static Future<void> _createTables(Database db) async {
    await db.execute(
      'CREATE TABLE IF NOT EXISTS daily_logs '
      '(date TEXT PRIMARY KEY, payload TEXT NOT NULL)',
    );
    await db.execute(
      'CREATE TABLE IF NOT EXISTS app_settings '
      '(id INTEGER PRIMARY KEY CHECK (id = 1), payload TEXT NOT NULL)',
    );
    await db.execute(
      'CREATE TABLE IF NOT EXISTS meta '
      '(key TEXT PRIMARY KEY, value TEXT NOT NULL)',
    );
  }

  @override
  Future<Map<String, String>> readLogs() async {
    final rows = await _requireDb.query('daily_logs', orderBy: 'date ASC');
    return <String, String>{
      for (final row in rows) row['date'] as String: row['payload'] as String,
    };
  }

  @override
  Future<String?> readSettings() async {
    final rows = await _requireDb.query(
      'app_settings',
      where: 'id = 1',
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return rows.first['payload'] as String?;
  }

  @override
  Future<void> writeLog(String dateKey, String payload) async {
    await _requireDb.insert('daily_logs', <String, Object?>{
      'date': dateKey,
      'payload': payload,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  @override
  Future<void> writeLogs(Map<String, String> values) async {
    if (values.isEmpty) return;
    final batch = _requireDb.batch();
    for (final entry in values.entries) {
      batch.insert('daily_logs', <String, Object?>{
        'date': entry.key,
        'payload': entry.value,
      }, conflictAlgorithm: ConflictAlgorithm.replace);
    }
    await batch.commit(noResult: true);
  }

  @override
  Future<void> deleteLog(String dateKey) async {
    await _requireDb.delete(
      'daily_logs',
      where: 'date = ?',
      whereArgs: <Object?>[dateKey],
    );
  }

  @override
  Future<void> writeSettings(String payload) async {
    await _requireDb.insert('app_settings', <String, Object?>{
      'id': 1,
      'payload': payload,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  @override
  Future<String?> readMeta(String key) async {
    final rows = await _requireDb.query(
      'meta',
      where: 'key = ?',
      whereArgs: <Object?>[key],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return rows.first['value'] as String?;
  }

  @override
  Future<void> writeMeta(String key, String value) async {
    await _requireDb.insert('meta', <String, Object?>{
      'key': key,
      'value': value,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  @override
  Future<void> clear() async {
    final db = _requireDb;
    await db.delete('daily_logs');
    await db.delete('app_settings');
  }

  @override
  Future<void> closeAndDelete() async {
    final path = _path;
    try {
      await _db?.close();
    } catch (_) {
      // 关闭失败也要继续尝试删除文件。
    }
    _db = null;
    if (path == null) return;
    try {
      await deleteDatabase(path);
    } catch (_) {
      // 文件不存在 / 已删除时忽略。
      try {
        final file = File(path);
        if (file.existsSync()) file.deleteSync();
      } catch (_) {
        // 删除失败留给下次安装 / 清数据流程。
      }
    }
  }

  @override
  Future<void> close() async {
    try {
      await _db?.close();
    } catch (_) {
      // 忽略关闭异常。
    }
    _db = null;
  }
}
