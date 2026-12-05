import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:path_provider/path_provider.dart';
import 'package:sqflite_sqlcipher/sqflite.dart' show deleteDatabase;

import '../models/cycle_models.dart';
import 'hive_key_store.dart';
import 'secure_store.dart';

/// 本地持久化：SQLCipher 加密 SQLite + 内存缓存。
///
/// - 生产：日志 / 设置写入 `zhixu_secure.db`（SQLCipher），密码由 Hive 数据密钥派生；
/// - 缓存：启动时一次性载入内存，读接口保持同步（页面 build 直接读取）；
/// - 迁移：首次启动自动把旧版 Hive Box（加密 / 明文）导入 SQLite，成功后删除旧 Box。
class StorageService {
  static const String _dbFileName = 'zhixu_secure.db';

  /// 旧版加密 Box。
  static const String _logsBoxName = 'dailyLogsEnc';
  static const String _settingsBoxName = 'settingsEnc';

  /// 更早的明文 Box。
  static const String _legacyLogsBoxName = 'dailyLogs';
  static const String _legacySettingsBoxName = 'settings';

  static const String _migrationMetaKey = 'hive_migrated';

  static final StorageService _instance = StorageService._internal();
  factory StorageService() => _instance;

  StorageService._internal();

  /// 测试注入：为 null 时使用 [SqlCipherStore]。
  @visibleForTesting
  static SecureStore Function()? debugStoreFactory;

  SecureStore? _store;
  final Map<String, DailyLog> _logs = <String, DailyLog>{};
  CycleSettings? _settings;
  String? _dbPath;
  bool _initialized = false;
  bool _hiveInitialized = false;

  /// 打开加密数据库并载入缓存。
  ///
  /// [dataKey] / [hivePath] 仅供测试注入；生产使用设备 / PIN 解锁出的数据密钥。
  Future<void> init({List<int>? dataKey, String? hivePath}) async {
    if (_initialized) return;
    final key =
        dataKey ??
        HiveKeyStore.instance.dataKey ??
        await HiveKeyStore.instance.unlockWithDevice();
    final store = debugStoreFactory?.call() ?? SqlCipherStore();
    final path = hivePath != null
        ? '$hivePath/$_dbFileName'
        : '${(await getApplicationDocumentsDirectory()).path}/$_dbFileName';
    await store.open(path: path, password: base64Encode(key));
    _store = store;
    _dbPath = path;
    try {
      await _migrateHive(store, hivePath, key);
      await _loadCache(store);
      _initialized = true;
    } catch (_) {
      await store.close();
      _store = null;
      _dbPath = null;
      rethrow;
    }
  }

  /// 把旧版 Hive Box 一次性导入 SQLCipher。
  ///
  /// 先读明文旧 Box，再读加密 Box（更新的数据覆盖旧数据）；
  /// 成功后写入迁移标记并删除旧 Box，失败则保留旧 Box、下次启动重试。
  Future<void> _migrateHive(
    SecureStore store,
    String? hivePath,
    List<int> key,
  ) async {
    if (await store.readMeta(_migrationMetaKey) != null) return;

    await _ensureHive(hivePath);
    final hasEncryptedLogs = await Hive.boxExists(_logsBoxName);
    final hasEncryptedSettings = await Hive.boxExists(_settingsBoxName);
    final hasLegacyLogs = await Hive.boxExists(_legacyLogsBoxName);
    final hasLegacySettings = await Hive.boxExists(_legacySettingsBoxName);
    final hasAny =
        hasEncryptedLogs ||
        hasEncryptedSettings ||
        hasLegacyLogs ||
        hasLegacySettings;
    if (!hasAny) {
      await store.writeMeta(
        _migrationMetaKey,
        DateTime.now().toIso8601String(),
      );
      return;
    }

    final logs = <String, String>{};
    String? settingsRaw;

    Future<Map<String, String>> readBox(
      String name, {
      bool encrypted = false,
    }) async {
      final box = encrypted
          ? await Hive.openBox<String>(
              name,
              encryptionCipher: HiveAesCipher(key),
            )
          : await Hive.openBox<String>(name);
      final values = Map<String, String>.from(box.toMap());
      await box.close();
      return values;
    }

    try {
      if (hasLegacyLogs) logs.addAll(await readBox(_legacyLogsBoxName));
      if (hasLegacySettings) {
        final values = await readBox(_legacySettingsBoxName);
        settingsRaw = values['settings'] ?? settingsRaw;
      }
      if (hasEncryptedLogs) {
        logs.addAll(await readBox(_logsBoxName, encrypted: true));
      }
      if (hasEncryptedSettings) {
        final values = await readBox(_settingsBoxName, encrypted: true);
        settingsRaw = values['settings'] ?? settingsRaw;
      }
      await store.writeLogs(logs);
      if (settingsRaw != null) {
        await store.writeSettings(settingsRaw);
      }
      await store.writeMeta(
        _migrationMetaKey,
        DateTime.now().toIso8601String(),
      );
    } catch (e) {
      debugPrint('旧 Hive 数据迁移到 SQLCipher 失败: $e');
      // 保留旧 Box，交给启动错误页提示；避免静默丢数据。
      rethrow;
    }

    // 迁移成功后再删除旧 Box。
    for (final name in <String>[
      _logsBoxName,
      _settingsBoxName,
      _legacyLogsBoxName,
      _legacySettingsBoxName,
    ]) {
      try {
        if (await Hive.boxExists(name)) {
          await Hive.deleteBoxFromDisk(name);
        }
      } catch (e) {
        debugPrint('清理旧 Hive Box $name 失败: $e');
      }
    }
  }

  Future<void> _ensureHive(String? hivePath) async {
    if (_hiveInitialized) return;
    if (hivePath != null) {
      Hive.init(hivePath);
    } else {
      await Hive.initFlutter();
    }
    _hiveInitialized = true;
  }

  Future<void> _loadCache(SecureStore store) async {
    _logs.clear();
    final rawLogs = await store.readLogs();
    rawLogs.forEach((key, payload) {
      try {
        final decoded = jsonDecode(payload);
        if (decoded is Map) {
          _logs[key] = DailyLog.fromJson(Map<String, dynamic>.from(decoded));
        }
      } catch (e) {
        debugPrint('日志解析失败（$key）: $e');
      }
    });
    _settings = _parseSettings(await store.readSettings());
  }

  CycleSettings _parseSettings(String? raw) {
    if (raw == null) return CycleSettings();
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) {
        debugPrint('设置解析警告：顶层不是 JSON 对象，已按默认设置继续');
        return CycleSettings();
      }
      return CycleSettings.fromJson(Map<String, dynamic>.from(decoded));
    } catch (e) {
      debugPrint('设置解析警告：$e；已按默认设置继续');
      return CycleSettings();
    }
  }

  String _dateKey(DateTime d) => d.toIso8601String().split('T').first;

  Future<void> saveLog(DailyLog log) async {
    final key = _dateKey(log.date);
    _logs[key] = log;
    await _store?.writeLog(key, jsonEncode(log.toJson()));
  }

  /// 批量写入日志（同日覆盖）。
  Future<void> saveLogs(List<DailyLog> logs) async {
    if (logs.isEmpty) return;
    final map = <String, String>{};
    for (final log in logs) {
      final key = _dateKey(log.date);
      _logs[key] = log;
      map[key] = jsonEncode(log.toJson());
    }
    await _store?.writeLogs(map);
  }

  /// 清空日志与设置；数据库文件保留。
  Future<void> clearAll() async {
    _logs.clear();
    _settings = null;
    await _store?.clear();
  }

  DailyLog? getLog(DateTime date) => _logs[_dateKey(date)];

  List<DailyLog> getAllLogs() => List<DailyLog>.from(_logs.values);

  Future<void> deleteLog(DateTime date) async {
    final key = _dateKey(date);
    _logs.remove(key);
    await _store?.deleteLog(key);
  }

  /// 读取设置（内存缓存；解析失败已在载入时回落默认）。
  CycleSettings getSettings() => _settings ?? CycleSettings();

  Future<void> saveSettings(CycleSettings settings) async {
    _settings = settings;
    await _store?.writeSettings(jsonEncode(settings.toJson()));
  }

  /// 删除全部本地数据（SQLCipher 库 + 旧版 Hive Box）。
  Future<void> wipe() async {
    final store = _store;
    final path = _dbPath;
    _store = null;
    _dbPath = null;
    _initialized = false;
    _logs.clear();
    _settings = null;

    if (store != null) {
      await store.closeAndDelete();
    } else if (path != null) {
      await _deleteDbFile(path);
    } else {
      try {
        final dir = await getApplicationDocumentsDirectory();
        await _deleteDbFile('${dir.path}/$_dbFileName');
      } catch (e) {
        debugPrint('删除 SQLCipher 数据库失败: $e');
      }
    }

    // 兜底清理旧 Hive Box（迁移失败 / 升级残留）。
    try {
      await _ensureHive(null);
      for (final name in <String>[
        _logsBoxName,
        _settingsBoxName,
        _legacyLogsBoxName,
        _legacySettingsBoxName,
      ]) {
        if (await Hive.boxExists(name)) {
          await Hive.deleteBoxFromDisk(name);
        }
      }
    } catch (e) {
      debugPrint('删除旧 Hive Box 失败: $e');
    }
  }

  Future<void> _deleteDbFile(String path) async {
    try {
      await deleteDatabase(path);
    } catch (_) {
      try {
        final file = File(path);
        if (file.existsSync()) file.deleteSync();
      } catch (e) {
        debugPrint('删除数据库文件失败: $e');
      }
    }
  }

  /// 测试用：直接写入原始设置 JSON，模拟存储被污染。
  @visibleForTesting
  Future<void> debugWriteRawSettings(String raw) async {
    _settings = _parseSettings(raw);
    await _store?.writeSettings(raw);
  }

  /// 测试用：重置单例缓存与注入的后端。
  @visibleForTesting
  static void debugReset() {
    final storage = _instance;
    storage._store = null;
    storage._dbPath = null;
    storage._initialized = false;
    storage._hiveInitialized = false;
    storage._logs.clear();
    storage._settings = null;
    debugStoreFactory = null;
  }
}
