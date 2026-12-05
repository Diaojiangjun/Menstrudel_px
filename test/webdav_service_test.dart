import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:menstrudel/models/cycle_models.dart';
import 'package:menstrudel/services/export_service.dart';
import 'package:menstrudel/services/webdav_credential_store.dart';
import 'package:menstrudel/services/webdav_service.dart';

/// 内存版凭据存储，避免测试依赖系统安全存储。
class _FakeCredentials implements WebDavCredentialStore {
  String? password;
  String? syncPassword;

  _FakeCredentials({this.password, this.syncPassword});

  @override
  Future<String?> readPassword() async => password;

  @override
  Future<void> writePassword(String value) async => password = value;

  @override
  Future<String?> readSyncPassword() async => syncPassword;

  @override
  Future<void> writeSyncPassword(String value) async => syncPassword = value;

  @override
  Future<void> clear() async {
    password = null;
    syncPassword = null;
  }
}

CycleSettings _settings() => CycleSettings()
  ..webdavUrl = 'https://dav.example.com/zhixu'
  ..webdavUsername = 'alice';

List<DailyLog> _logs() => <DailyLog>[
  DailyLog(
    date: DateTime(2026, 12, 5),
    flow: FlowRate.medium,
    symptoms: const <String>{'腹痛'},
    bbt: 36.6,
    lhTest: LhTest.peak,
  ),
];

String _basic(String user, String pass) =>
    'Basic ${base64Encode(utf8.encode('$user:$pass'))}';

void main() {
  final tempDirs = <Directory>[];

  Future<Directory> newTemp(String prefix) async {
    final dir = await Directory.systemTemp.createTemp(prefix);
    tempDirs.add(dir);
    return dir;
  }

  tearDown(() async {
    for (final dir in tempDirs) {
      try {
        if (dir.existsSync()) await dir.delete(recursive: true);
      } catch (_) {
        // 清理失败不影响结论。
      }
    }
    tempDirs.clear();
  });

  test('resolveFileUrl 拼接目录与固定文件名（容忍结尾斜杠）', () {
    final service = WebDavService(
      client: MockClient((_) async => http.Response('', 200)),
      credentials: _FakeCredentials(),
    );

    expect(
      service.resolveFileUrl('https://dav.example.com/zhixu').toString(),
      'https://dav.example.com/zhixu/zhixu_sync.zhixu',
    );
    expect(
      service.resolveFileUrl('https://dav.example.com/zhixu/').toString(),
      'https://dav.example.com/zhixu/zhixu_sync.zhixu',
    );
  });

  test('非法地址抛中文提示', () {
    final service = WebDavService(
      client: MockClient((_) async => http.Response('', 200)),
      credentials: _FakeCredentials(),
    );

    expect(
      () => service.resolveFileUrl('dav.example.com/zhixu'),
      throwsA(
        isA<WebDavException>().having(
          (e) => e.message,
          'message',
          contains('http://'),
        ),
      ),
    );
    expect(() => service.resolveFileUrl(''), throwsA(isA<WebDavException>()));
  });

  test('测试连接发送 PROPFIND + Basic 认证，207 视为成功', () async {
    late http.Request captured;
    final service = WebDavService(
      client: MockClient((request) async {
        captured = request;
        return http.Response('', 207);
      }),
      credentials: _FakeCredentials(),
    );

    await service.testConnection(
      url: 'https://dav.example.com/zhixu',
      username: 'alice',
      password: 'server-pass',
    );

    expect(captured.method, 'PROPFIND');
    expect(captured.headers['Depth'], '0');
    expect(captured.headers['authorization'], _basic('alice', 'server-pass'));
  });

  test('认证失败映射为中文提示', () async {
    final service = WebDavService(
      client: MockClient((_) async => http.Response('', 401)),
      credentials: _FakeCredentials(),
    );

    await expectLater(
      service.testConnection(
        url: 'https://dav.example.com/zhixu',
        username: 'alice',
        password: 'bad',
      ),
      throwsA(
        isA<WebDavException>().having(
          (e) => e.message,
          'message',
          contains('认证失败'),
        ),
      ),
    );
  });

  test('上传使用 PUT，且请求体可被同步密码解密回原数据', () async {
    List<int>? putBody;
    late http.Request captured;
    final service = WebDavService(
      client: MockClient((request) async {
        captured = request;
        putBody = request.bodyBytes;
        return http.Response('', 201);
      }),
      credentials: _FakeCredentials(
        password: 'server-pass',
        syncPassword: 'sync-pass-123',
      ),
    );

    await service.upload(logs: _logs(), settings: _settings());

    expect(captured.method, 'PUT');
    expect(captured.headers['authorization'], _basic('alice', 'server-pass'));
    expect(
      captured.url.toString(),
      'https://dav.example.com/zhixu/zhixu_sync.zhixu',
    );

    // 把上传的密文落到临时文件，用同步密码解密校验往返。
    final dir = await newTemp('webdav_put_');
    final file = File('${dir.path}/body.zhixu');
    await file.writeAsBytes(putBody!);
    final (restored, logs) = await ExportService.importEncryptedBackup(
      file,
      'sync-pass-123',
    );
    expect(restored.webdavUsername, 'alice');
    expect(logs.single.bbt, 36.6);
    expect(logs.single.symptoms, contains('腹痛'));
  });

  test('上传非 2xx 时抛出中文错误', () async {
    final service = WebDavService(
      client: MockClient((_) async => http.Response('', 403)),
      credentials: _FakeCredentials(
        password: 'server-pass',
        syncPassword: 'sync-pass-123',
      ),
    );

    await expectLater(
      service.upload(logs: _logs(), settings: _settings()),
      throwsA(
        isA<WebDavException>().having(
          (e) => e.message,
          'message',
          contains('拒绝访问'),
        ),
      ),
    );
  });

  test('缺少密码或同步密码时拒绝联网', () async {
    var called = false;
    final service = WebDavService(
      client: MockClient((_) async {
        called = true;
        return http.Response('', 200);
      }),
      credentials: _FakeCredentials(),
    );

    await expectLater(
      service.upload(logs: _logs(), settings: _settings()),
      throwsA(isA<WebDavException>()),
    );
    expect(called, isFalse);
  });

  test('下载成功后解密出原设置与记录', () async {
    final dir = await newTemp('webdav_download_');
    final encrypted = await ExportService.exportEncryptedBackup(
      _logs(),
      _settings(),
      'sync-pass-123',
      dir: dir,
    );
    final bytes = await encrypted.readAsBytes();

    late http.Request captured;
    final service = WebDavService(
      client: MockClient((request) async {
        captured = request;
        return http.Response.bytes(bytes, 200);
      }),
      credentials: _FakeCredentials(
        password: 'server-pass',
        syncPassword: 'sync-pass-123',
      ),
    );

    final (settings, logs) = await service.download(settings: _settings());

    expect(captured.method, 'GET');
    expect(captured.headers['authorization'], _basic('alice', 'server-pass'));
    expect(settings.webdavUsername, 'alice');
    expect(logs, hasLength(1));
    expect(logs.single.flow, FlowRate.medium);
  });

  test('云端没有文件时给出可操作提示', () async {
    final service = WebDavService(
      client: MockClient((_) async => http.Response('', 404)),
      credentials: _FakeCredentials(
        password: 'server-pass',
        syncPassword: 'sync-pass-123',
      ),
    );

    await expectLater(
      service.download(settings: _settings()),
      throwsA(
        isA<WebDavException>().having(
          (e) => e.message,
          'message',
          contains('云端还没有同步文件'),
        ),
      ),
    );
  });

  test('同步密码错误时拒绝恢复', () async {
    final dir = await newTemp('webdav_bad_pass_');
    final encrypted = await ExportService.exportEncryptedBackup(
      _logs(),
      _settings(),
      'sync-pass-123',
      dir: dir,
    );
    final bytes = await encrypted.readAsBytes();

    final service = WebDavService(
      client: MockClient((_) async => http.Response.bytes(bytes, 200)),
      credentials: _FakeCredentials(
        password: 'server-pass',
        syncPassword: 'wrong-pass',
      ),
    );

    await expectLater(
      service.download(settings: _settings()),
      throwsA(isA<FormatException>()),
    );
  });

  test('CycleSettings 的 WebDAV 字段可 JSON 往返且不含密码', () {
    final settings = _settings()..webdavLastSyncEpochMs = 1760000000000;
    final json = settings.toJson();

    expect(json.containsKey('webdavPassword'), isFalse);
    expect(json.containsKey('webdavSyncPassword'), isFalse);

    final restored = CycleSettings.fromJson(json);
    expect(restored.webdavUrl, 'https://dav.example.com/zhixu');
    expect(restored.webdavUsername, 'alice');
    expect(restored.webdavLastSyncEpochMs, 1760000000000);
  });
}
