import 'dart:convert';
import 'dart:io';

import 'package:cryptography/cryptography.dart';
import 'package:path_provider/path_provider.dart';

import '../l10n/l10n.dart';
import '../models/cycle_models.dart';
import '../utils/pin_hasher.dart';

/// 本地 CSV / JSON 备份与恢复（完全离线，不联网）。
///
/// 导出：把所有每日日志写入设备外部存储下的
///   `Documents/luna/menstrudel/zhixu_YYYYMMDD_HHmmss.csv` 文件
/// 导入：解析同目录下的 CSV / JSON 文件，返回 [DailyLog] 列表供上层写入存储。
class ExportService {
  static const String _dirName = 'Documents/luna/menstrudel';

  /// 备份格式版本；恢复时拒绝高于此版本的备份。
  static const int currentSchemaVersion = 2;

  /// 加密备份格式标识与版本。
  static const String encryptedFormat = 'zhixu-encrypted-backup';
  static const int encryptedVersion = 1;
  static const String encryptedExtension = 'zhixu';

  static final AesGcm _aesGcm = AesGcm.with256bits();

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
    buffer.writeln(
      'date,flow,pain,moods,symptoms,weight,note,clots,bbt,sleep,cervicalMucus,lhTest,symptomIntensity',
    );
    // 按日期排序，保证可读性
    final sorted = List<DailyLog>.from(logs)
      ..sort((a, b) => a.date.compareTo(b.date));
    for (final log in sorted) {
      final moods = log.moods.join(';');
      final symptoms = log.symptoms.join(';');
      final intensity = log.symptomIntensity.entries
          .map((e) => '${e.key}:${e.value}')
          .join(';');
      buffer.writeln(
        [
          log.date.toIso8601String().split('T').first,
          log.flow.intValue,
          log.painLevel.intValue,
          _escape(moods),
          _escape(symptoms),
          log.weight?.toString() ?? '',
          _escape(log.note ?? ''),
          log.clots ? 1 : 0,
          log.bbt?.toString() ?? '',
          log.sleepHours?.toString() ?? '',
          log.cervicalMucus?.intValue.toString() ?? '',
          log.lhTest?.intValue.toString() ?? '',
          _escape(intensity),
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
        // 新增列：旧版 CSV 没有这些列时全部回落默认值。
        final clots = fields.length > 7 && fields[7].trim() == '1';
        final bbtRaw = fields.length > 8 ? fields[8].trim() : '';
        final bbt = bbtRaw.isEmpty ? null : double.tryParse(bbtRaw);
        final sleepRaw = fields.length > 9 ? fields[9].trim() : '';
        final sleepHours = sleepRaw.isEmpty ? null : double.tryParse(sleepRaw);
        final mucusIndex = fields.length > 10
            ? int.tryParse(fields[10].trim())
            : null;
        final mucus =
            mucusIndex != null &&
                mucusIndex >= 0 &&
                mucusIndex < CervicalMucus.values.length
            ? CervicalMucus.values[mucusIndex]
            : null;
        final lhIndex = fields.length > 11
            ? int.tryParse(fields[11].trim())
            : null;
        final lh =
            lhIndex != null && lhIndex >= 0 && lhIndex < LhTest.values.length
            ? LhTest.values[lhIndex]
            : null;
        // 症状强度列：label:level;label:level；旧文件缺列时为空。
        final intensityRaw = fields.length > 12 ? fields[12] : '';
        final intensity = <String, int>{};
        for (final part in intensityRaw.split(';')) {
          final sep = part.lastIndexOf(':');
          if (sep <= 0) continue;
          final label = part.substring(0, sep).trim();
          final level = int.tryParse(part.substring(sep + 1).trim());
          if (label.isNotEmpty && level != null) {
            intensity[label] = level.clamp(0, 3);
          }
        }
        logs.add(
          DailyLog(
            date: date,
            flow: flow,
            painLevel: pain,
            moods: moods,
            symptoms: symptoms,
            symptomIntensity: intensity,
            weight: weight,
            note: noteRaw.isEmpty ? null : noteRaw,
            clots: clots,
            bbt: bbt,
            sleepHours: sleepHours,
            cervicalMucus: mucus,
            lhTest: lh,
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
  /// [dir] 仅供测试注入；生产写入应用导出目录。
  static Future<File> exportBackup(
    List<DailyLog> logs,
    CycleSettings settings, {
    String prefix = 'zhixu_backup',
    Directory? dir,
  }) async {
    final targetDir = dir ?? await _exportsDir();
    final now = DateTime.now();
    final stamp =
        '${now.year}${_pad(now.month)}${_pad(now.day)}_${_pad(now.hour)}${_pad(now.minute)}${_pad(now.second)}';
    final file = File('${targetDir.path}/${prefix}_$stamp.json');
    final payload = _backupPayload(logs, settings, now);
    await file.writeAsString(jsonEncode(payload), encoding: utf8);
    return file;
  }

  /// 备份内容：记录 + 设置（剔除 PIN 凭据，凭据只存在系统安全存储）。
  static Map<String, dynamic> _backupPayload(
    List<DailyLog> logs,
    CycleSettings settings,
    DateTime now,
  ) {
    final settingsJson = settings.toJson()
      ..remove('pinConfigured')
      ..remove('pinCode')
      ..remove('pinSalt')
      ..remove('pinHash')
      ..remove('pinVersion')
      ..remove('pinFailedAttempts')
      ..remove('pinLockedUntilEpochMs');
    return <String, dynamic>{
      'app': '知序',
      'version': 1,
      'schemaVersion': currentSchemaVersion,
      'exportedAt': now.toIso8601String(),
      'settings': settingsJson,
      'logs': logs.map((l) => l.toJson()).toList(),
    };
  }

  /// 导出加密备份（AES-GCM + 用户密码，PBKDF2-HMAC-SHA256 派生密钥）。
  ///
  /// 文件扩展名 `.zhixu`；恢复时必须提供同一密码，密码不落盘。
  static Future<File> exportEncryptedBackup(
    List<DailyLog> logs,
    CycleSettings settings,
    String password, {
    String prefix = 'zhixu_backup_enc',
    Directory? dir,
  }) async {
    if (password.isEmpty) {
      throw ArgumentError.value(password, 'password', tr('备份密码不能为空'));
    }
    final targetDir = dir ?? await _exportsDir();
    final now = DateTime.now();
    final stamp =
        '${now.year}${_pad(now.month)}${_pad(now.day)}_${_pad(now.hour)}${_pad(now.minute)}${_pad(now.second)}';
    final file = File('${targetDir.path}/${prefix}_$stamp.$encryptedExtension');

    final salt = generatePinSalt();
    final key = SecretKey(await derivePinHash(password, salt));
    final nonce = generatePinSalt(length: 12);
    final clear = utf8.encode(jsonEncode(_backupPayload(logs, settings, now)));
    final box = await _aesGcm.encrypt(clear, secretKey: key, nonce: nonce);

    final envelope = <String, dynamic>{
      'format': encryptedFormat,
      'version': encryptedVersion,
      'kdf': 'pbkdf2-hmac-sha256',
      'iterations': pinHashIterations,
      'salt': base64Encode(salt),
      'nonce': base64Encode(box.nonce),
      'cipherText': base64Encode(box.cipherText),
      'mac': base64Encode(box.mac.bytes),
      'exportedAt': now.toIso8601String(),
    };
    await file.writeAsString(jsonEncode(envelope), encoding: utf8);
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

  /// 列出所有加密备份（`.zhixu`，按修改时间倒序）。
  static Future<List<File>> listEncryptedBackups() async {
    final dir = await _exportsDir();
    final files = dir
        .listSync()
        .whereType<File>()
        .where((f) => f.path.toLowerCase().endsWith('.$encryptedExtension'))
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
      throw FormatException(tr('备份文件不是有效的 JSON：{error}', {'error': e}));
    }
    if (decoded is! Map<String, dynamic>) {
      throw FormatException(tr('备份文件格式不正确'));
    }
    return _decodeBackup(decoded);
  }

  /// 解密并解析加密备份（`.zhixu`）。
  ///
  /// 密码错误 / 文件被篡改会抛出 [FormatException]，不会写入任何数据。
  static Future<(CycleSettings, List<DailyLog>)> importEncryptedBackup(
    File file,
    String password,
  ) async {
    if (password.isEmpty) {
      throw FormatException(tr('请输入备份密码'));
    }
    final content = await file.readAsString(encoding: utf8);
    dynamic decoded;
    try {
      decoded = jsonDecode(content);
    } catch (e) {
      throw FormatException(tr('加密备份不是有效的 JSON：{error}', {'error': e}));
    }
    if (decoded is! Map<String, dynamic>) {
      throw FormatException(tr('加密备份格式不正确'));
    }
    if (decoded['format'] != encryptedFormat) {
      throw FormatException(tr('不是知序加密备份文件'));
    }
    final version = (decoded['version'] as num?)?.toInt() ?? encryptedVersion;
    if (version > encryptedVersion) {
      throw FormatException(
        tr('加密备份版本过新（{version}），请升级 App 后再恢复', {
          'version': version,
        }),
      );
    }

    final saltRaw = decoded['salt'];
    final nonceRaw = decoded['nonce'];
    final cipherRaw = decoded['cipherText'];
    final macRaw = decoded['mac'];
    if (saltRaw is! String ||
        nonceRaw is! String ||
        cipherRaw is! String ||
        macRaw is! String) {
      throw FormatException(tr('加密备份缺少必要字段'));
    }

    final List<int> salt;
    final List<int> nonce;
    final List<int> cipher;
    final List<int> mac;
    try {
      salt = base64Decode(saltRaw);
      nonce = base64Decode(nonceRaw);
      cipher = base64Decode(cipherRaw);
      mac = base64Decode(macRaw);
    } catch (_) {
      throw FormatException(tr('加密备份字段损坏'));
    }
    final iterations =
        (decoded['iterations'] as num?)?.toInt() ?? pinHashIterations;

    final List<int> clear;
    try {
      final key = SecretKey(
        await derivePinHash(password, salt, iterations: iterations),
      );
      clear = await _aesGcm.decrypt(
        SecretBox(cipher, nonce: nonce, mac: Mac(mac)),
        secretKey: key,
      );
    } on SecretBoxAuthenticationError {
      throw FormatException(tr('密码错误或备份文件已损坏'));
    } catch (e) {
      throw FormatException(tr('备份解密失败：{error}', {'error': e}));
    }

    dynamic payload;
    try {
      payload = jsonDecode(utf8.decode(clear));
    } catch (e) {
      throw FormatException(tr('备份内容格式不正确：{error}', {'error': e}));
    }
    if (payload is! Map<String, dynamic>) {
      throw FormatException(tr('备份内容格式不正确'));
    }
    return _decodeBackup(payload);
  }

  /// 校验并解析备份 payload（明文与加密备份共用）。
  static (CycleSettings, List<DailyLog>) _decodeBackup(
    Map<String, dynamic> decoded,
  ) {
    final app = decoded['app'];
    if (app != null && app != '知序') {
      throw FormatException(tr('不是知序的备份文件'));
    }

    final rawSchema = decoded['schemaVersion'] ?? decoded['version'] ?? 1;
    final schemaVersion = rawSchema is num
        ? rawSchema.toInt()
        : int.tryParse('$rawSchema') ?? 1;
    if (schemaVersion > currentSchemaVersion) {
      throw FormatException(
        tr('备份版本过新（{version}），请升级 App 后再恢复', {
          'version': schemaVersion,
        }),
      );
    }

    final rawSettings = decoded['settings'];
    if (rawSettings is! Map<String, dynamic>) {
      throw FormatException(tr('备份缺少有效的设置数据'));
    }
    final CycleSettings settings;
    try {
      settings = CycleSettings.fromJson(rawSettings);
    } catch (e) {
      throw FormatException(tr('设置数据解析失败：{error}', {'error': e}));
    }

    final rawLogs = decoded['logs'];
    if (rawLogs is! List) {
      throw FormatException(tr('备份缺少记录列表'));
    }
    final logs = <DailyLog>[];
    for (var i = 0; i < rawLogs.length; i++) {
      final raw = rawLogs[i];
      if (raw is! Map<String, dynamic>) {
        throw FormatException(tr('第 {n} 条记录格式不正确', {'n': i + 1}));
      }
      try {
        logs.add(DailyLog.fromJson(raw));
      } catch (e) {
        throw FormatException(
          tr('第 {n} 条记录解析失败：{error}', {'n': i + 1, 'error': e}),
        );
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
