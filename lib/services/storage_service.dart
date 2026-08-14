import 'dart:convert';
import 'package:hive_flutter/hive_flutter.dart';
import '../models/cycle_models.dart';

class StorageService {
  static const String _logsBoxName = 'dailyLogs';
  static const String _settingsBoxName = 'settings';
  static final StorageService _instance = StorageService._internal();
  factory StorageService() => _instance;
  StorageService._internal();

  Box<String>? _logsBox;
  Box<String>? _settingsBox;

  Future<void> init() async {
    await Hive.initFlutter();
    _logsBox = await Hive.openBox<String>(_logsBoxName);
    _settingsBox = await Hive.openBox<String>(_settingsBoxName);
  }

  String _dateKey(DateTime d) => d.toIso8601String().split('T').first;

  Future<void> saveLog(DailyLog log) async {
    await _logsBox?.put(_dateKey(log.date), jsonEncode(log.toJson()));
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
                return DailyLog.fromJson(jsonDecode(raw) as Map<String, dynamic>);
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
