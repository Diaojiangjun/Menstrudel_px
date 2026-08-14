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

  static Future<Directory> _exportsDir() async {
    final base =
        await getExternalStorageDirectory() ?? await getApplicationDocumentsDirectory();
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
      buffer.writeln([
        log.date.toIso8601String().split('T').first,
        log.flow.intValue,
        log.painLevel.intValue,
        moods,
        symptoms,
        log.weight?.toString() ?? '',
        _escape(log.note ?? ''),
      ].join(','));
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
    files.sort((a, b) => b.statSync().modified.compareTo(a.statSync().modified));
    return files;
  }

  /// 从 CSV 文件解析出日志列表。
  static Future<List<DailyLog>> importCsv(File file) async {
    final content = await file.readAsString(encoding: utf8);
    final lines = content.split('\n');
    final logs = <DailyLog>[];
    for (var i = 0; i < lines.length; i++) {
      final raw = lines[i].trim();
      if (raw.isEmpty) continue;
      if (i == 0 && raw.startsWith('date,')) continue; // 跳过表头
      final fields = _parseLine(raw);
      if (fields.length < 4) continue;
      try {
        final date = DateTime.parse(fields[0]);
        final flow = FlowRate.values[(int.parse(fields[1])).clamp(0, 4)];
        final pain = PainLevel.values[(int.parse(fields[2])).clamp(0, 4)];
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
        final note = fields.length > 6 ? _unescape(fields[6]) : null;
        logs.add(DailyLog(
          date: date,
          flow: flow,
          painLevel: pain,
          moods: moods,
          symptoms: symptoms,
          weight: weight,
          note: note,
        ));
      } catch (_) {
        // 单行解析失败时跳过，避免整文件导入失败
        continue;
      }
    }
    return logs;
  }

  /// 导出完整备份（记录 + 偏好设置）为 JSON，返回生成的文件对象。
  static Future<File> exportBackup(
      List<DailyLog> logs, CycleSettings settings) async {
    final dir = await _exportsDir();
    final now = DateTime.now();
    final stamp =
        '${now.year}${_pad(now.month)}${_pad(now.day)}_${_pad(now.hour)}${_pad(now.minute)}${_pad(now.second)}';
    final file = File('${dir.path}/zhixu_backup_$stamp.json');
    final payload = {
      'app': '知序',
      'version': 1,
      'exportedAt': now.toIso8601String(),
      'settings': settings.toJson(),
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
    files.sort((a, b) => b.statSync().modified.compareTo(a.statSync().modified));
    return files;
  }

  /// 从 JSON 备份解析出 (设置, 日志列表)。
  static Future<(CycleSettings, List<DailyLog>)> importBackup(
      File file) async {
    final content = await file.readAsString(encoding: utf8);
    final data = jsonDecode(content) as Map<String, dynamic>;
    final settings =
        CycleSettings.fromJson(data['settings'] as Map<String, dynamic>);
    final rawLogs = (data['logs'] as List<dynamic>?) ?? [];
    final logs = rawLogs
        .map((e) => DailyLog.fromJson(e as Map<String, dynamic>))
        .toList();
    return (settings, logs);
  }

  static String _pad(int n) => n.toString().padLeft(2, '0');

  static String _escape(String s) {
    if (s.isEmpty) return '""';
    return '"${s.replaceAll('"', '""')}"';
  }

  static String _unescape(String s) {
    if (s.startsWith('"') && s.endsWith('"') && s.length >= 2) {
      return s.substring(1, s.length - 1).replaceAll('""', '"');
    }
    return s;
  }

  /// 简易 CSV 行解析，支持被双引号包裹、内部含逗号/换行转义的字段。
  static List<String> _parseLine(String line) {
    final out = <String>[];
    var cur = StringBuffer();
    var inQuotes = false;
    for (var i = 0; i < line.length; i++) {
      final c = line[i];
      if (inQuotes) {
        if (c == '"') {
          if (i + 1 < line.length && line[i + 1] == '"') {
            cur.write('"');
            i++;
          } else {
            inQuotes = false;
          }
        } else {
          cur.write(c);
        }
      } else {
        if (c == '"') {
          inQuotes = true;
        } else if (c == ',') {
          out.add(cur.toString());
          cur = StringBuffer();
        } else {
          cur.write(c);
        }
      }
    }
    out.add(cur.toString());
    return out;
  }
}
