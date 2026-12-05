import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../l10n/l10n.dart';
import '../models/cycle_models.dart';
import 'export_service.dart';
import 'webdav_credential_store.dart';

/// WebDAV 操作失败（message 为可直接展示的中文提示）。
class WebDavException implements Exception {
  final String message;

  const WebDavException(this.message);

  @override
  String toString() => message;
}

/// WebDAV 云同步：连接测试 / 上传 / 下载。
///
/// 设计要点：
/// - **只在用户主动点击时联网**，不做后台自动同步；
/// - 上传内容复用本地加密备份格式（AES-GCM + 同步密码），云端始终是密文；
/// - WebDAV 密码与同步密码只从系统安全存储读取，不进入设置 JSON / 备份。
class WebDavService {
  /// 云端固定文件名（覆盖式同步，不产生多版本）。
  static const String remoteFileName = 'zhixu_sync.zhixu';

  /// 单次网络请求超时。
  static const Duration _timeout = Duration(seconds: 20);

  /// 默认单例。
  static final WebDavService instance = WebDavService();

  final http.Client _client;
  final WebDavCredentialStore _credentials;

  WebDavService({http.Client? client, WebDavCredentialStore? credentials})
    : _client = client ?? http.Client(),
      _credentials = credentials ?? SecureWebDavCredentialStore();

  /// 把配置的目录地址解析为云端文件地址。
  ///
  /// 例：`https://dav.example.com/zhixu` → `.../zhixu/zhixu_sync.zhixu`；
  /// 已带结尾斜杠时不会产生双斜杠。
  Uri resolveFileUrl(String baseUrl) {
    final uri = _parseBaseUrl(baseUrl);
    final dir = uri.path.endsWith('/') ? uri.path : '${uri.path}/';
    return uri.replace(path: '$dir$remoteFileName');
  }

  Uri _parseBaseUrl(String raw) {
    final text = raw.trim();
    if (text.isEmpty) {
      throw WebDavException(tr('请先填写 WebDAV 地址'));
    }
    final uri = Uri.tryParse(text);
    if (uri == null ||
        uri.host.isEmpty ||
        (uri.scheme != 'http' && uri.scheme != 'https')) {
      throw WebDavException(tr('WebDAV 地址需以 http:// 或 https:// 开头'));
    }
    return uri;
  }

  Map<String, String> _authHeaders(String username, String password) {
    final token = base64Encode(utf8.encode('$username:$password'));
    return <String, String>{'Authorization': 'Basic $token'};
  }

  /// 测试连接：对配置的目录发 PROPFIND（Depth 0）。
  ///
  /// 接受 200 / 207；401 / 403 / 404 等映射为中文提示。
  Future<void> testConnection({
    required String url,
    required String username,
    required String password,
  }) async {
    final uri = _parseBaseUrl(url);
    final request = http.Request('PROPFIND', uri)
      ..headers.addAll(<String, String>{
        ..._authHeaders(username, password),
        'Depth': '0',
        'Content-Type': 'application/xml; charset=utf-8',
      });
    final response = await _send(request, action: '连接测试');
    if (response.statusCode == 200 || response.statusCode == 207) return;
    throw _statusError(response.statusCode, action: '连接测试');
  }

  /// 上传：本地加密备份 → PUT 覆盖云端文件。
  ///
  /// [settings] 提供地址与用户名；密码 / 同步密码从安全存储读取。
  Future<void> upload({
    required List<DailyLog> logs,
    required CycleSettings settings,
  }) async {
    final username = settings.webdavUsername.trim();
    if (username.isEmpty) {
      throw WebDavException(tr('请先填写 WebDAV 用户名'));
    }
    final password = await _requireCredential(
      _credentials.readPassword,
      '请先保存 WebDAV 密码',
    );
    final syncPassword = await _requireCredential(
      _credentials.readSyncPassword,
      '请先设置同步密码（至少 6 位）',
    );
    final uri = resolveFileUrl(settings.webdavUrl);

    final temp = await Directory.systemTemp.createTemp('zhixu_sync_up_');
    try {
      final file = await ExportService.exportEncryptedBackup(
        logs,
        settings,
        syncPassword,
        prefix: 'zhixu_sync',
        dir: temp,
      );
      final bytes = await file.readAsBytes();
      final request = http.Request('PUT', uri)
        ..headers.addAll(<String, String>{
          ..._authHeaders(username, password),
          'Content-Type': 'application/octet-stream',
        })
        ..bodyBytes = bytes;
      final response = await _send(request, action: '上传');
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw _statusError(response.statusCode, action: '上传');
      }
    } finally {
      await _deleteQuietly(temp);
    }
  }

  /// 下载并解密云端备份，返回（设置, 记录）。
  ///
  /// 密码错误 / 文件损坏时抛出 [FormatException]（来自 [ExportService]）。
  Future<(CycleSettings, List<DailyLog>)> download({
    required CycleSettings settings,
  }) async {
    final username = settings.webdavUsername.trim();
    if (username.isEmpty) {
      throw WebDavException(tr('请先填写 WebDAV 用户名'));
    }
    final password = await _requireCredential(
      _credentials.readPassword,
      '请先保存 WebDAV 密码',
    );
    final syncPassword = await _requireCredential(
      _credentials.readSyncPassword,
      '请先设置同步密码（至少 6 位）',
    );
    final uri = resolveFileUrl(settings.webdavUrl);

    final request = http.Request('GET', uri)
      ..headers.addAll(_authHeaders(username, password));
    final response = await _send(request, action: '下载');
    if (response.statusCode != 200) {
      throw _statusError(response.statusCode, action: '下载');
    }

    final temp = await Directory.systemTemp.createTemp('zhixu_sync_down_');
    try {
      final file = File('${temp.path}/$remoteFileName');
      await file.writeAsBytes(response.bodyBytes, flush: true);
      return await ExportService.importEncryptedBackup(file, syncPassword);
    } finally {
      await _deleteQuietly(temp);
    }
  }

  Future<String> _requireCredential(
    Future<String?> Function() read,
    String hint,
  ) async {
    final value = await read();
    if (value == null || value.isEmpty) {
      throw WebDavException(tr(hint));
    }
    return value;
  }

  Future<http.Response> _send(
    http.BaseRequest request, {
    required String action,
  }) async {
    try {
      final streamed = await _client.send(request).timeout(_timeout);
      return await http.Response.fromStream(streamed).timeout(_timeout);
    } on TimeoutException {
      throw WebDavException(
        tr('{action}超时，请检查网络或服务器地址', {'action': tr(action)}),
      );
    } on SocketException catch (e) {
      throw WebDavException(
        tr('{action}失败：无法连接服务器（{error}）', {
          'action': tr(action),
          'error': e.message,
        }),
      );
    } on http.ClientException catch (e) {
      throw WebDavException(
        tr('{action}失败：{error}', {'action': tr(action), 'error': e.message}),
      );
    }
  }

  WebDavException _statusError(int status, {required String action}) {
    switch (status) {
      case 401:
        return WebDavException(tr('认证失败：请检查用户名或密码'));
      case 403:
        return WebDavException(tr('服务器拒绝访问：请检查目录权限'));
      case 404:
        if (action == '下载') {
          return WebDavException(tr('云端还没有同步文件，请先上传'));
        }
        return WebDavException(
          tr('云端目录不存在：请检查地址，或在服务器上先创建该目录'),
        );
      case 405:
      case 501:
        return WebDavException(
          tr('服务器不支持 WebDAV，请确认地址是 WebDAV 服务'),
        );
      case 507:
        return WebDavException(tr('云端空间不足，无法上传'));
      default:
        return WebDavException(
          tr('{action}失败：服务器返回状态码 {status}', {
            'action': tr(action),
            'status': status,
          }),
        );
    }
  }

  Future<void> _deleteQuietly(Directory dir) async {
    try {
      await dir.delete(recursive: true);
    } catch (_) {
      // 临时目录清理失败不影响主流程。
    }
  }
}
