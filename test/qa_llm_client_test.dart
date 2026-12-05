// QA 独立测试（严过关 / Round 1）
// 角度：网络层 OpenAiCompatClient —— 工程师交付中此文件零测试覆盖。
// 重点：降级路径（401/403/5xx/超时/无网络/JSON 解析失败）、
//       异常原因不得泄漏 payload / Key、请求体仅含脱敏白名单字段、端点规范化。
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:menstrudel/services/llm_client.dart';
import 'package:menstrudel/utils/ai_payload_builder.dart';

const String _secretKey = 'sk-qa-super-secret-0001';

AiPayload _payload() => AiPayload(
      schema: 1,
      cycle: <String, dynamic>{
        'avgCycleLength': 29,
        'minCycleLength': 26,
        'maxCycleLength': 32,
        'avgPeriodLength': 5,
        'cycleCount': 6,
      },
      phase: 'luteal',
      symptoms: const <TagCount>[TagCount(label: '头痛', days: 3)],
      moods: const <TagCount>[TagCount(label: '焦虑', days: 2)],
      pain: const <TagCount>[TagCount(label: '轻微', days: 4)],
      bmiBand: '正常',
      question: '我经前头痛正常吗',
    );

http.Response _okResponse() => http.Response(
      jsonEncode(<String, dynamic>{
        'choices': <dynamic>[
          <String, dynamic>{
            'message': <String, dynamic>{'content': '  这是一条云端解读  '},
          },
        ],
      }),
      200,
      headers: <String, String>{'content-type': 'application/json'},
    );

void main() {
  group('QA·网络层请求语义', () {
    test('成功调用：POST /chat/completions，Bearer Key 仅在请求头，请求体仅白名单',
        () async {
      http.Request? captured;
      final client = MockClient((request) async {
        captured = request;
        return _okResponse();
      });
      final sut = OpenAiCompatClient(
        baseUrl: 'https://api.deepseek.com/v1',
        model: 'deepseek-chat',
        httpClient: client,
      );

      final result = await sut.chat(_payload(), _secretKey);

      expect(result, '这是一条云端解读'); // 已 trim
      expect(captured, isNotNull);
      expect(captured!.method, 'POST');
      expect(captured!.url.path, '/v1/chat/completions');
      expect(captured!.headers['Authorization'], 'Bearer $_secretKey');

      final body = jsonDecode(captured!.body) as Map<String, dynamic>;
      expect(body.keys.toSet(), {'model', 'messages', 'temperature'});
      final messages = body['messages'] as List<dynamic>;
      expect((messages.first as Map)['role'], 'system');
      final userMsg = messages.last as Map<String, dynamic>;
      expect(userMsg['role'], 'user');
      final content = userMsg['content'] as Map<String, dynamic>;
      // 请求体内容为脱敏 payload 的白名单，不含任何 Key / 凭据字段。
      expect(content.keys.toSet(), {
        'schema',
        'cycle',
        'phase',
        'symptoms',
        'moods',
        'pain',
        'bmiBand',
        'question',
      });
      expect(captured!.body.contains(_secretKey), isFalse,
          reason: 'API Key 只允许出现在 Authorization 头，不得进入请求体');
      client.close();
    });

    test('端点规范化：baseUrl 结尾多余斜杠不会产生 //chat/completions', () async {
      Uri? captured;
      final client = MockClient((request) async {
        captured = request.url;
        return _okResponse();
      });
      final sut = OpenAiCompatClient(
        baseUrl: 'https://example.com/v1///',
        model: 'm',
        httpClient: client,
      );
      await sut.chat(_payload(), _secretKey);
      expect(captured!.path, '/v1/chat/completions');
      expect(captured!.path.contains('//'), isFalse);
      client.close();
    });

    test('system prompt 含非诊断与温和措辞约束', () {
      expect(OpenAiCompatClient.systemPrompt, contains('不是医疗诊断'));
      expect(OpenAiCompatClient.systemPrompt, contains('温和'));
      expect(OpenAiCompatClient.systemPrompt, contains('不得臆造任何具体日期'));
    });
  });

  group('QA·网络层降级（工程师未覆盖）', () {
    Future<void> expectDegraded(
      Future<http.Response> Function(http.Request) handler, {
      required String reasonPart,
    }) async {
      final client = MockClient((request) => handler(request));
      final sut = OpenAiCompatClient(
        baseUrl: 'https://api.deepseek.com/v1',
        model: 'm',
        httpClient: client,
      );
      try {
        await sut.chat(_payload(), _secretKey);
        fail('应当抛出 LlmException 触发上层降级');
      } on LlmException catch (e) {
        expect(e.reason, isNotEmpty);
        expect(e.reason, contains(reasonPart));
        // 安全红线：异常原因不得回显 Key 或用户问题文本（防 payload 泄漏到 UI/日志）。
        expect(e.reason.contains(_secretKey), isFalse,
            reason: '降级原因不得泄漏 API Key');
        expect(e.reason.contains('经前头痛'), isFalse,
            reason: '降级原因不得回显 payload 问题文本');
      }
      client.close();
    }

    test('401 → LlmException（Key 失效），原因不泄漏 Key/payload', () {
      return expectDegraded(
        (_) async => http.Response('unauthorized', 401),
        reasonPart: 'Key',
      );
    });

    test('403 → LlmException（Key 无权限）', () {
      return expectDegraded(
        (_) async => http.Response('forbidden', 403),
        reasonPart: 'Key',
      );
    });

    test('500 → LlmException（服务暂不可用）', () {
      return expectDegraded(
        (_) async => http.Response('boom', 500),
        reasonPart: '服务暂不可用',
      );
    });

    test('JSON 解析失败 → LlmException，原始响应体（含 secret）不外泄', () {
      return expectDegraded(
        (_) async => http.Response('not-json sk-qa-super-secret-0001', 200),
        reasonPart: '解析',
      );
    });

    test('choices 为空 → LlmException', () {
      return expectDegraded(
        (_) async => http.Response(
            jsonEncode(<String, dynamic>{'choices': <dynamic>[]}), 200),
        reasonPart: '空',
      );
    });

    test('content 为空字符串 → LlmException', () {
      return expectDegraded(
        (_) async => http.Response(
            jsonEncode(<String, dynamic>{
              'choices': <dynamic>[
                <String, dynamic>{
                  'message': <String, dynamic>{'content': '   '},
                },
              ],
            }),
            200),
        reasonPart: '解析',
      );
    });

    test('无网络 SocketException → LlmException，提示网络原因', () {
      return expectDegraded(
        (_) async => throw const SocketException('No route to host'),
        reasonPart: '网络',
      );
    });

    test('超时 TimeoutException → LlmException 兜底，不抛原始异常', () {
      return expectDegraded(
        (_) async => throw TimeoutException('deadline'),
        reasonPart: '暂不可用',
      );
    });
  });
}
