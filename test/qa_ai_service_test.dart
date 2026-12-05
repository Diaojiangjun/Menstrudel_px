// QA 独立测试（严过关 / Round 1）
// 角度：AIService 编排层 —— 工程师交付中此文件零测试覆盖。
//
// 测试环境说明：flutter_test 的 TestWidgetsFlutterBinding 会把所有 dart:io
// HTTP 请求强制返回 400（不真正联网）。因此：
//  - 若 confirmed:false 真的发起网络，会得到 400 → LlmException → 降级原因；
//    断言「预览结果无降级原因、无 400 字样」即可反证零网络请求。
//  - 若 confirmed:true 发起网络，400 会走完整降级链路；据此验证端到端降级。
// 成功的云端 200 响应在 qa_llm_client_test.dart 用注入 MockClient 覆盖。
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:menstrudel/models/cycle_models.dart';
import 'package:menstrudel/services/ai_service.dart';

import 'support/test_hive.dart';
import 'package:menstrudel/services/ai_credential_store.dart';
import 'package:menstrudel/services/storage_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  /// 共享 helper 的内存安全存储（统一 mock，见 test/support/test_hive.dart）。
  final Map<String, String> store = TestHive.secureStore;
  late Directory tmpDir;

  setUpAll(() async {
    tmpDir = await Directory.systemTemp.createTemp('zhixu_qa_ai_');
    // 统一走共享 helper：同一 isolate 内 Hive 只初始化一次（QA 报告 Q5）。
    tmpDir = await TestHive.init(
      dataKey: List<int>.generate(32, (i) => i + 1),
      prefix: 'zhixu_qa_ai_',
    );
  });

  tearDownAll(() async {
    await AIService.instance.revokeAuthorization();
    await Hive.close();
    if (tmpDir.existsSync()) tmpDir.deleteSync(recursive: true);
    TestHive.removeSecureStorageMock();
    await TestHive.dispose();
  });

  setUp(() async {
    store.clear();
    await AIService.instance.revokeAuthorization();
  });

  Future<void> enableCloud() async {
    final settings = StorageService().getSettings()
      ..aiCloudEnabled = true
      ..aiBaseUrl = 'https://qa.invalid/v1'
      ..aiModel = 'qa-model';
    await StorageService().saveSettings(settings);
    store[SecureAiCredentialStore.apiKeyKey] = 'sk-qa-123456';
    await AIService.instance.init();
  }

  group('QA·AIService 授权与零网络红线', () {
    test('已授权 + confirmed:false：只产脱敏预览，零网络（无降级/无 400）', () async {
      await enableCloud();
      expect(AIService.instance.cloudEnabled, isTrue);
      expect(AIService.instance.hasApiKey, isTrue);

      final result = await AIService.instance.ask('我经前头痛正常吗', confirmed: false);

      expect(result.isPreview, isTrue, reason: '已授权未确认应只产出预览');
      expect(result.previewPayload, isNotNull);
      expect(result.source, AiSource.local);
      // 关键反证：若内部真的发起了网络请求，测试环境会返回 400，
      // ask 会捕获成降级结果；此处无降级且无 400 字样 => 零网络请求。
      expect(result.isDegraded, isFalse, reason: '未确认时不应有任何网络降级');
      expect(result.degradedReason, isNull);
      expect(result.text, isNot(contains('400')));
      expect(result.text, contains('本次将发送以下数据'));
      final json = result.previewPayload!.toJson();
      expect(json.containsKey('note'), isFalse);
      expect(json.containsKey('date'), isFalse);
      expect(json.containsKey('apiKey'), isFalse);
    });

    test('未授权 + confirmed:false：直接本地解读，零网络、非预览', () async {
      final result = await AIService.instance.ask('最近身体如何', confirmed: false);
      expect(result.source, AiSource.local);
      expect(result.isPreview, isFalse);
      expect(result.isDegraded, isFalse);
      expect(result.degradedReason, isNull);
      expect(result.text, isNotEmpty);
    });

    test('confirmed:true 网络失败：端到端优雅降级，isDegraded=true 且原因非空', () async {
      await enableCloud();
      final result = await AIService.instance.ask('帮我分析', confirmed: true);
      // 测试环境强制网络 400，走完整 LlmException → 本地降级链路。
      expect(result.source, AiSource.local);
      expect(result.isDegraded, isTrue);
      expect(result.degradedReason, isNotNull);
      expect(result.degradedReason!.isNotEmpty, isTrue);
      expect(result.text, isNotEmpty, reason: '降级后仍返回本地解读，不留空白');
      expect(result.text, isNot(contains('400')));
      expect(result.degradedReason!.contains('sk-qa-123456'), isFalse,
          reason: '降级原因不得回显 Key');
    });

    test('无 Key 时 confirmed:true：降级本地并给出 Key 相关原因，不发网络', () async {
      await enableCloud();
      store.remove(SecureAiCredentialStore.apiKeyKey);
      await AIService.instance.init();
      expect(AIService.instance.hasApiKey, isFalse);
      final result = await AIService.instance.ask('hi', confirmed: true);
      expect(result.source, AiSource.local);
      expect(result.isDegraded, isTrue);
      expect(result.degradedReason, contains('Key'));
    });

    test('撤销授权：cloudEnabled/hasApiKey 归零、Key 删除、会话清空、立即回本地', () async {
      await enableCloud();
      await AIService.instance.ask('hi', confirmed: true); // 触发降级路径
      await AIService.instance.revokeAuthorization();

      expect(AIService.instance.cloudEnabled, isFalse);
      expect(AIService.instance.hasApiKey, isFalse);
      expect(AIService.instance.sessionActive, isFalse);
      expect(store.containsKey(SecureAiCredentialStore.apiKeyKey), isFalse,
          reason: '撤销必须删除安全存储中的 Key');
      expect(StorageService().getSettings().aiCloudEnabled, isFalse);

      final after = await AIService.instance.ask('hi', confirmed: true);
      expect(after.source, AiSource.local);
      expect(after.isDegraded, isTrue);
      expect(AIService.instance.cloudEnabled, isFalse);
    });
  });

  group('QA·内存会话语义', () {
    test('AiSession 仅内存：add/clear/isEmpty 行为正确（不落盘）', () {
      final session = AiSession();
      expect(session.isEmpty, isTrue);
      session.add(ChatMessage(role: 'user', content: '问题'));
      session.add(ChatMessage(role: 'assistant', content: '回答'));
      expect(session.isEmpty, isFalse);
      expect(session.messages.length, 2);
      expect(session.messages.first.role, 'user');
      session.clear();
      expect(session.isEmpty, isTrue);
      expect(session.messages, isEmpty);
    });

    test('clearSession 在任意状态下安全（退出 AI 页调用）', () {
      // 不应抛异常，也不应改变授权状态。
      AIService.instance.clearSession();
      expect(AIService.instance.sessionActive, isFalse);
      expect(AIService.instance.cloudEnabled, isFalse);
    });
  });
}
