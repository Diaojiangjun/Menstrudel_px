import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:hive_flutter/hive_flutter.dart';

import '../models/cycle_models.dart';
import 'hive_key_store.dart';

class StorageService {
  /// 加密后的 Box 名称。
  static const String _logsBoxName = 'dailyLogsEnc';
  static const String _settingsBoxName = 'settingsEnc';

  /// 旧版未加密 Box 名称，仅用于一次性迁移。
  static const String _legacyLogsBoxName = 'dailyLogs';
  static const String _legacySettingsBoxName = 'settings';

  static final StorageService _instance = StorageService._internal();
  factory StorageService() => _instance;

  StorageService._internal();

  Box<String>? _logsBox;
  Box<String>? _settingsBox;
  bool _hiveInitialized = false;

  /// 打开加密 Box。
  ///
  /// 正常情况下启动流程已经通过 [HiveKeyStore] 解锁数据密钥；
  /// 若尚未解锁（例如无 PIN 场景），则使用设备密钥完成解锁。
  ///
  /// [hivePath] 仅供测试注入临时目录，为空时使用应用文档目录。
  Future<void> init({List<int>? dataKey, String? hivePath}) async {
    if (_logsBox != null && _settingsBox != null) return;
    // Hive 只允许初始化一次；启动失败重试时跳过重复初始化。
    if (!_hiveInitialized) {
      if (hivePath != null) {
        Hive.init(hivePath);
      } else {
        await Hive.initFlutter();
      }
      _hiveInitialized = true;
    }

    final key =
        dataKey ??
        HiveKeyStore.instance.dataKey ??
        await HiveKeyStore.instance.unlockWithDevice();
    final cipher = HiveAesCipher(key);
    _logsBox = await Hive.openBox<String>(
      _logsBoxName,
      encryptionCipher: cipher,
    );
    _settingsBox = await Hive.openBox<String>(
      _settingsBoxName,
      encryptionCipher: cipher,
    );

    await _migrateLegacyBoxes();
  }

  /// 删除全部本地 Box（仅用于用户确认后的数据重置）。
  Future<void> wipe() async {
    if (!_hiveInitialized) {
      await Hive.initFlutter();
      _hiveInitialized = true;
    }
    try {
      if (_logsBox?.isOpen ?? false) await _logsBox!.close();
      if (_settingsBox?.isOpen ?? false) await _settingsBox!.close();
    } catch (e) {
      debugPrint('关闭 Hive Box 失败: $e');
    }
    _logsBox = null;
    _settingsBox = null;

    for (final name in [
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
        debugPrint('删除 Hive Box $name 失败: $e');
      }
    }
  }

  /// 把旧版未加密 `dailyLogs` / `settings` 迁移到加密 Box。
  ///
  /// 先复制数据到新 Box，再删除旧 Box；中途失败会保留旧 Box，下次启动重试。
  Future<void> _migrateLegacyBoxes() async {
    final hasLegacyLogs = await Hive.boxExists(_legacyLogsBoxName);
    final hasLegacySettings = await Hive.boxExists(_legacySettingsBoxName);
    if (!hasLegacyLogs && !hasLegacySettings) return;

    Box<String>? legacyLogs;
    Box<String>? legacySettings;
    var migrated = false;
    try {
      if (hasLegacyLogs) {
        legacyLogs = await Hive.openBox<String>(_legacyLogsBoxName);
        if (legacyLogs.isNotEmpty) {
          await _logsBox?.putAll(Map<String, String>.from(legacyLogs.toMap()));
        }
      }
      if (hasLegacySettings) {
        legacySettings = await Hive.openBox<String>(_legacySettingsBoxName);
        if (legacySettings.isNotEmpty) {
          await _settingsBox?.putAll(
            Map<String, String>.from(legacySettings.toMap()),
          );
        }
      }
      migrated = true;
    } catch (e) {
      debugPrint('旧 Hive 数据迁移失败: $e');
    }

    if (!migrated) {
      // 迁移失败时回退到旧 Box，保证本次仍能读写原数据；下次启动重试。
      if (legacyLogs != null) _logsBox = legacyLogs;
      if (legacySettings != null) _settingsBox = legacySettings;
      return;
    }

    await legacyLogs?.close();
    await legacySettings?.close();

    try {
      if (hasLegacyLogs) {
        await Hive.deleteBoxFromDisk(_legacyLogsBoxName);
      }
      if (hasLegacySettings) {
        await Hive.deleteBoxFromDisk(_legacySettingsBoxName);
      }
    } catch (e) {
      debugPrint('旧 Hive Box 清理失败: $e');
    }
  }

  String _dateKey(DateTime d) => d.toIso8601String().split('T').first;

  Future<void> saveLog(DailyLog log) async {
    await _logsBox?.put(_dateKey(log.date), jsonEncode(log.toJson()));
  }

  /// 批量写入日志（同日覆盖），使用一次 putAll 完成。
  Future<void> saveLogs(List<DailyLog> logs) async {
    if (logs.isEmpty) return;
    final map = <String, String>{
      for (final log in logs) _dateKey(log.date): jsonEncode(log.toJson()),
    };
    await _logsBox?.putAll(map);
  }

  /// 清空日志与设置；Box 实例保留，读取设置会得到默认值。
  Future<void> clearAll() async {
    await _logsBox?.clear();
    await _settingsBox?.clear();
  }

  DailyLog? getLog(DateTime date) {
    final raw = _logsBox?.get(_dateKey(date));
    if (raw == null) return null;
    try {
      return DailyLog.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }

  List<DailyLog> getAllLogs() {
    return _logsBox?.values
            .map((raw) {
              try {
                return DailyLog.fromJson(
                  jsonDecode(raw) as Map<String, dynamic>,
                );
              } catch (_) {
                return null;
              }
            })
            .whereType<DailyLog>()
            .toList() ??
        [];
  }

  Future<void> deleteLog(DateTime date) async {
    await _logsBox?.delete(_dateKey(date));
  }

  CycleSettings getSettings() {
    final raw = _settingsBox?.get('settings');
    if (raw == null) return CycleSettings();
    try {
      return CycleSettings.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return CycleSettings();
    }
  }

  Future<void> saveSettings(CycleSettings settings) async {
    await _settingsBox?.put('settings', jsonEncode(settings.toJson()));
  }
}
