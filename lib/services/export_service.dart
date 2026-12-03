import 'dart:convert';
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import '../models/cycle_models.dart';

/// 本地 CSV / JSON 备份与恢复（完全离线，不联网）。
///
/// 导出：把所有每日日志写入设备外部存储下的
///   `Documents/luna/menstrudel/zhixu_YYYYMMDD_HHmmss.csv` 文件
/// 导入：解析同目录下的 CSV / JSON 文件，返回 [DailyLog] 列表供上层写入存储。
class ExportService {
  static const String _dirName = 'Documents/luna/menstrudel';

  /// 备份格式版本；恢复时拒绝高于此版本的备份。
  static const int currentSchemaVersion = 2;

  static Future<Directory> _exportsDir() async {
    final base =
        await getExternalStorageDirectory() ??
        await getApplicationDocumentsDirectory();
    final dir = Directory('${base.path}/$_dirName');
    if (!await dir.exists()) await dir.create(recursive: true);
    return dir;
  }

  /// 导出日志为 CSV，返回生成的文件对象。
  static Future<File> exportCsv(List<DailyLog> logs) async {
    final dir = await _exportsDir();
    final now = DateTime.now();
    final stamp =
        '${now.year}${_pad(now.month)}${_pad(now.day)}_${_pad(now.hour)}${_pad(now.minute)}${_pad(now.second)}';
    final file = File('${dir.path}/zhixu_$stamp.csv');

    final buffer = StringBuffer();
    buffer.writeln('date,flow,pain,moods,symptoms,weight,note');
    // 按日期排序，保证可读性
    final sorted = List<DailyLog>.from(logs)
      ..sort((a, b) => a.date.compareTo(b.date));
    for (final log in sorted) {
      final moods = log.moods.join(';');
      final symptoms = log.symptoms.join(';');
      buffer.writeln(
        [
          log.date.toIso8601String().split('T').first,
          log.flow.intValue,
          log.painLevel.intValue,
          _escape(moods),
          _escape(symptoms),
          log.weight?.toString() ?? '',
          _escape(log.note ?? ''),
        ].join(','),
      );
    }
    await file.writeAsString(buffer.toString(), encoding: utf8);
    return file;
  }

  /// 列出所有已导出的 CSV 文件（按修改时间倒序）。
  static Future<List<File>> listExports() async {
    final dir = await _exportsDir();
    final files = dir
        .listSync()
        .whereType<File>()
        .where((f) => f.path.toLowerCase().endsWith('.csv'))
        .toList();
    files.sort(
      (a, b) => b.statSync().modified.compareTo(a.statSync().modified),
    );
    return files;
  }

  /// 从 CSV 文件解析出日志列表。
  static Future<List<DailyLog>> importCsv(File file) async {
    var content = await file.readAsString(encoding: utf8);
    if (content.startsWith('\uFEFF')) {
      content = content.substring(1); // 去除 UTF-8 BOM
    }
    final rows = _parseCsv(content);
    final logs = <DailyLog>[];
    for (var i = 0; i < rows.length; i++) {
      final fields = rows[i];
      if (fields.isEmpty) continue;
      if (i == 0 && fields[0].trim().toLowerCase() == 'date') {
        continue; // 跳过表头
      }
      if (fields.length < 4) continue;
      try {
        final date = DateTime.parse(fields[0].trim());
        final flow = FlowRate.values[(int.parse(fields[1].trim())).clamp(0, 4)];
        final pain =
            PainLevel.values[(int.parse(fields[2].trim())).clamp(0, 4)];
        final moods = <String>{};
        for (final part in fields[3].split(';')) {
          final t = part.trim();
          if (t.isNotEmpty) moods.add(t);
        }
        final symptoms = <String>{};
        final symRaw = fields.length > 4 ? fields[4] : '';
        for (final part in symRaw.split(';')) {
          final t = part.trim();
          if (t.isNotEmpty) symptoms.add(t);
        }
        final weightRaw = fields.length > 5 ? fields[5].trim() : '';
        final weight = weightRaw.isEmpty ? null : double.tryParse(weightRaw);
        final noteRaw = fields.length > 6 ? fields[6] : '';
        logs.add(
          DailyLog(
            date: date,
            flow: flow,
            painLevel: pain,
            moods: moods,
            symptoms: symptoms,
            weight: weight,
            note: noteRaw.isEmpty ? null : noteRaw,
          ),
        );
      } catch (_) {
        // 单条记录解析失败时跳过，避免整文件导入失败
        continue;
      }
    }
    return logs;
  }

  /// 导出完整备份（记录 + 偏好设置）为 JSON，返回生成的文件对象。
  ///
  /// [prefix] 用于区分普通备份与恢复前的自动备份（`pre_restore`）。
  static Future<File> exportBackup(
    List<DailyLog> logs,
    CycleSettings settings, {
    String prefix = 'zhixu_backup',
  }) async {
    final dir = await _exportsDir();
    final now = DateTime.now();
    final stamp =
        '${now.year}${_pad(now.month)}${_pad(now.day)}_${_pad(now.hour)}${_pad(now.minute)}${_pad(now.second)}';
    final file = File('${dir.path}/${prefix}_$stamp.json');
    // PIN 凭据属于设备安全存储，不写入备份文件。
    final settingsJson = settings.toJson()
      ..remove('pinConfigured')
      ..remove('pinCode')
      ..remove('pinSalt')
      ..remove('pinHash')
      ..remove('pinVersion')
      ..remove('pinFailedAttempts')
      ..remove('pinLockedUntilEpochMs');
    final payload = {
      'app': '知序',
      'version': 1,
      'schemaVersion': currentSchemaVersion,
      'exportedAt': now.toIso8601String(),
      'settings': settingsJson,
      'logs': logs.map((l) => l.toJson()).toList(),
    };
    await file.writeAsString(jsonEncode(payload), encoding: utf8);
    return file;
  }

  /// 列出所有已导出的 JSON 备份（按修改时间倒序）。
  static Future<List<File>> listBackups() async {
    final dir = await _exportsDir();
    final files = dir
        .listSync()
        .whereType<File>()
        .where((f) => f.path.toLowerCase().endsWith('.json'))
        .toList();
    files.sort(
      (a, b) => b.statSync().modified.compareTo(a.statSync().modified),
    );
    return files;
  }

  /// 从 JSON 备份解析出 (设置, 日志列表)。
  ///
  /// 先完整校验再返回；任何一条记录或设置不合法都会抛出 [FormatException]，
  /// 调用方不会写入半份数据。
  static Future<(CycleSettings, List<DailyLog>)> importBackup(File file) async {
    final content = await file.readAsString(encoding: utf8);
    dynamic decoded;
    try {
      decoded = jsonDecode(content);
    } catch (e) {
      throw FormatException('备份文件不是有效的 JSON：$e');
    }
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('备份文件格式不正确');
    }

    final app = decoded['app'];
    if (app != null && app != '知序') {
      throw const FormatException('不是知序的备份文件');
    }

    final rawSchema = decoded['schemaVersion'] ?? decoded['version'] ?? 1;
    final schemaVersion = rawSchema is num
        ? rawSchema.toInt()
        : int.tryParse('$rawSchema') ?? 1;
    if (schemaVersion > currentSchemaVersion) {
      throw FormatException('备份版本过新（$schemaVersion），请升级 App 后再恢复');
    }

    final rawSettings = decoded['settings'];
    if (rawSettings is! Map<String, dynamic>) {
      throw const FormatException('备份缺少有效的设置数据');
    }
    final CycleSettings settings;
    try {
      settings = CycleSettings.fromJson(rawSettings);
    } catch (e) {
      throw FormatException('设置数据解析失败：$e');
    }

    final rawLogs = decoded['logs'];
    if (rawLogs is! List) {
      throw const FormatException('备份缺少记录列表');
    }
    final logs = <DailyLog>[];
    for (var i = 0; i < rawLogs.length; i++) {
      final raw = rawLogs[i];
      if (raw is! Map<String, dynamic>) {
        throw FormatException('第 ${i + 1} 条记录格式不正确');
      }
      try {
        logs.add(DailyLog.fromJson(raw));
      } catch (e) {
        throw FormatException('第 ${i + 1} 条记录解析失败：$e');
      }
    }
    return (settings, logs);
  }

  static String _pad(int n) => n.toString().padLeft(2, '0');

  static String _escape(String s) {
    if (s.isEmpty) return '""';
    return '"${s.replaceAll('"', '""')}"';
  }

  /// 解析完整 CSV 内容，支持引号包裹、字段内逗号与换行、`""` 转义。
  static List<List<String>> _parseCsv(String content) {
    final rows = <List<String>>[];
    var row = <String>[];
    final field = StringBuffer();
    var inQuotes = false;

    void endField() {
      row.add(field.toString());
      field.clear();
    }

    void endRow() {
      endField();
      rows.add(row);
      row = <String>[];
    }

    for (var i = 0; i < content.length; i++) {
      final c = content[i];
      if (inQuotes) {
        if (c == '"') {
          if (i + 1 < content.length && content[i + 1] == '"') {
            field.write('"');
            i++;
          } else {
            inQuotes = false;
          }
        } else {
          field.write(c);
        }
      } else if (c == '"') {
        inQuotes = true;
      } else if (c == ',') {
        endField();
      } else if (c == '\n' || c == '\r') {
        if (c == '\r' && i + 1 < content.length && content[i + 1] == '\n') {
          i++;
        }
        endRow();
      } else {
        field.write(c);
      }
    }
    if (field.isNotEmpty || row.isNotEmpty) {
      endRow();
    }
    return rows;
  }
}
