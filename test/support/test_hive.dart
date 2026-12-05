// 测试用 Hive 初始化共享 helper（统一「同一 isolate 内 Hive 只初始化一次」）。
//
// 背景（QA 报告 Q5 · 修复轮追加项）：
//   `Hive.init(path)` 设置的是 Hive 单例上的**全局** `homePath`。若多个测试
//   文件（或同一文件内的多处初始化）各自 `Hive.init(不同临时目录)`，并行执行时
//   会互相把对方的 Box 根目录改掉，导致 `openBox` 落到错误目录 →
//   `setUpAll` 偶发失败（QA 复跑 3 次全量中偶发 1 次红）。
//
// 本 helper 的约定：
//   1. **Hive 只初始化一次**：`Hive.init()` 只在 [initPath] 里被调用；
//      常规路径由 `StorageService.init(hivePath: ...)` 统一完成。
//   2. **每个测试文件用独立临时目录**，目录路径一旦设定不可变更
//      （[initPath] 对不同路径直接抛错，把「偶发红」变成「确定性失败」）。
//   3. flutter_secure_storage 的平台通道 mock 也收敛到这里，
//      避免每个文件各写一份（widget 测试里未 mock 的平台调用永不返回）。
//
// 与 `test/support/fake_secure_storage.dart` 同目录，供全部测试文件复用。

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:menstrudel/services/hive_key_store.dart';
import 'package:menstrudel/services/pin_credential_store.dart';
import 'package:menstrudel/services/secure_store.dart';
import 'package:menstrudel/services/storage_service.dart';

import 'fake_secure_storage.dart';

/// 测试用 Hive + 安全存储的统一初始化入口。
class TestHive {
  TestHive._();

  /// flutter_secure_storage 的平台通道名（与插件实现一致）。
  static const MethodChannel secureChannel = MethodChannel(
    'plugins.it_nomads.com/flutter_secure_storage',
  );

  /// 内存版安全存储（各测试文件共享同一份，便于断言）。
  static final Map<String, String> secureStore = <String, String>{};

  /// 当前测试使用的 Hive 根目录（未创建时为 null）。
  static Directory? _dir;

  /// 是否已经调用过 `Hive.init()`。
  static bool _hiveInitCalled = false;

  /// 当前 Hive 根目录路径（未初始化时为 null）。
  static String? get path => _dir?.path;

  /// 创建独立临时目录（**不**初始化 Hive）。
  ///
  /// 仅迁移场景（需要先开未加密旧 Box）才需要单独用这个。
  static Future<Directory> createTempDir(String prefix) async {
    // 测试统一使用内存后端：不依赖 SQLCipher 原生插件。
    StorageService.debugStoreFactory = () => MemoryStore();
    final dir = await Directory.systemTemp.createTemp(prefix);
    _dir = dir;
    return dir;
  }

  /// 完成**唯一一次** `Hive.init()`，根目录指向 [dir]。
  ///
  /// 同一 isolate 内重复传入**同一路径**是安全的（直接跳过）；
  /// 传入**不同路径**会抛错 —— 与其让并行用例之间静默互相污染，
  /// 不如立刻给出确定性错误。
  static void initPath(Directory dir) {
    // 测试统一使用内存后端：不依赖 SQLCipher 原生插件。
    StorageService.debugStoreFactory = () => MemoryStore();
    if (_hiveInitCalled) {
      if (_dir?.path != dir.path) {
        throw StateError(
          'TestHive: 同一 isolate 内 Hive 根目录不可变更'
          '（${_dir?.path} → ${dir.path}）。请让每个测试文件只调用一次初始化。',
        );
      }
      return;
    }
    _dir = dir;
    _hiveInitCalled = true;
    Hive.init(dir.path);
  }

  /// 创建临时目录 + 初始化 Hive + 打开加密 Box（**幂等**）。
  ///
  /// [dataKey] 用于固定加密密钥（不依赖设备密钥），便于测试构造确定性数据。
  static Future<Directory> init({
    List<int>? dataKey,
    String prefix = 'zhixu_test_',
  }) async {
    installSecureStorageMock();
    _dir ??= await Directory.systemTemp.createTemp(prefix);
    initPath(_dir!);
    // Hive 的初始化由 StorageService 统一完成（此处不再手动 Hive.init）。
    await StorageService().init(dataKey: dataKey, hivePath: _dir!.path);
    return _dir!;
  }

  /// 安装 flutter_secure_storage 的内存 mock（幂等）。
  ///
  /// widget 测试里没有平台实现，未 mock 的调用**永远不返回**，
  /// 会让假异步区挂起 → 测试超时。
  static void installSecureStorageMock() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(secureChannel, (call) async {
          final args = call.arguments as Map<dynamic, dynamic>? ?? {};
          final key = args['key'] as String?;
          switch (call.method) {
            case 'read':
              return key == null ? null : secureStore[key];
            case 'readAll':
              return Map<String, String>.from(secureStore);
            case 'containsKey':
              return key != null && secureStore.containsKey(key);
            case 'write':
              if (key != null) secureStore[key] = args['value'] as String;
              return null;
            case 'delete':
              if (key != null) secureStore.remove(key);
              return null;
            case 'deleteAll':
              secureStore.clear();
              return null;
            default:
              return null;
          }
        });
  }

  /// 注入测试用 [HiveKeyStore]（复用生产代码既有的 `debugInstance` 注入口）。
  ///
  /// 用内存版安全存储实现（[FakeSecureStorage]），PIN 迭代次数调低以加快测试；
  /// 返回该实例，便于断言凭据的读写 / 清理。
  static FakeSecureStorage installKeyStore({int iterations = 1000}) {
    final secure = FakeSecureStorage();
    HiveKeyStore.debugInstance = HiveKeyStore(
      storage: secure,
      credentials: SecurePinCredentialStore(storage: secure),
      iterations: iterations,
    );
    return secure;
  }

  /// 还原默认 [HiveKeyStore]（tearDownAll）。
  static void resetKeyStore() => HiveKeyStore.debugInstance = null;

  /// 移除安全存储 mock（tearDownAll）。
  static void removeSecureStorageMock() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(secureChannel, null);
  }

  /// 清空内存安全存储（用例之间隔离）。
  static void clearSecureStore() => secureStore.clear();

  /// 释放资源：关闭存储后端并删除临时目录（tearDownAll）。
  static Future<void> dispose() async {
    final dir = _dir;
    _dir = null;
    _hiveInitCalled = false;
    StorageService.debugReset();
    try {
      await Hive.close();
    } catch (_) {
      // 未初始化过 Hive 时忽略。
    }
    if (dir != null && dir.existsSync()) {
      try {
        dir.deleteSync(recursive: true);
      } catch (_) {
        // 清理失败不影响测试结论。
      }
    }
  }
}
