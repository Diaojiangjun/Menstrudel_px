import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:http/io_client.dart';
import 'dart:convert';

import '../l10n/l10n.dart';
import '../utils/ai_payload_builder.dart';

/// 网络层异常，携带可直接展示给用户的降级原因（不含 payload / Key）。
class LlmException implements Exception {
  final String reason;

  const LlmException(this.reason);

  @override
  String toString() => 'LlmException: $reason';
}

/// 可插拔 LLM 网络抽象。本地路径不持有 client，便于离线优先与测试注入。
abstract class LlmClient {
  Future<String> chat(AiPayload payload, String apiKey);
}

/// OpenAI 兼容 Chat Completions 客户端（默认 DeepSeek / 可切换任意兼容端点）。
///
/// 安全约束：连接超时 8s、接收超时 20s；网络层禁止日志 payload / Key；
/// 请求体只能通过 [AiPayload.toJson] 产生，禁止手写发送体。
class OpenAiCompatClient implements LlmClient {
  /// system prompt：仅基于给定脱敏数据、非医疗诊断、温和措辞、不臆造具体日期。
  static String get systemPrompt => tr(
    '你是一位温和、严谨的女性健康信息助手。'
    '只能依据用户提供的脱敏聚合数据进行解读，不得臆造任何具体日期或数值。'
    '你的回答是一般性健康信息，不是医疗诊断或治疗建议。'
    '使用温和、尊重、非惊吓性的措辞；如涉及异常或不适，建议用户咨询专业医生。'
    '不要提及「治好」「一定」「根治」等疗效承诺。',
  );

  final String baseUrl;
  final String model;
  final http.Client httpClient;

  OpenAiCompatClient({
    required this.baseUrl,
    required this.model,
    http.Client? httpClient,
  }) : httpClient =
           httpClient ??
           IOClient(
             HttpClient()..connectionTimeout = const Duration(seconds: 8),
           );

  /// 组装请求体（仅供 chat 内部与外部测试使用）。
  Map<String, dynamic> buildBody(AiPayload payload) => <String, dynamic>{
    'model': model,
    'messages': <Map<String, dynamic>>[
      {'role': 'system', 'content': systemPrompt},
      // content 必须是脱敏 payload 的 toJson，禁止手写或拼装其他字段。
      {'role': 'user', 'content': payload.toJson()},
    ],
    'temperature': 0.7,
  };

  @override
  Future<String> chat(AiPayload payload, String apiKey) async {
    final uri = Uri.parse(_endpoint);
    try {
      final response = await httpClient
          .post(
            uri,
            headers: <String, String>{
              'Authorization': 'Bearer $apiKey',
              'Content-Type': 'application/json; charset=utf-8',
            },
            body: jsonEncode(buildBody(payload)),
          )
          .timeout(const Duration(seconds: 20));

      if (response.statusCode == 401 || response.statusCode == 403) {
        throw LlmException(tr('API Key 无效或已过期，已切换为本地解读'));
      }
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw LlmException(
          tr('服务暂不可用（{status}），已切换为本地解读', {'status': response.statusCode}),
        );
      }

      final decoded = jsonDecode(response.body) as Map<String, dynamic>;
      final choices = decoded['choices'] as List<dynamic>?;
      if (choices == null || choices.isEmpty) {
        throw LlmException(tr('服务返回内容为空，已切换为本地解读'));
      }
      final message =
          (choices.first as Map<String, dynamic>)['message']
              as Map<String, dynamic>?;
      final content = message?['content'] as String?;
      if (content == null || content.trim().isEmpty) {
        throw LlmException(tr('服务返回内容无法解析，已切换为本地解读'));
      }
      return content.trim();
    } on LlmException {
      rethrow;
    } on http.ClientException {
      throw LlmException(tr('网络连接失败，已切换为本地解读'));
    } on SocketException {
      throw LlmException(tr('当前无网络连接，已切换为本地解读'));
    } on FormatException {
      throw LlmException(tr('服务返回内容无法解析，已切换为本地解读'));
    } catch (_) {
      // 兜底：任何未知异常都降级，绝不把异常细节（可能含 payload）透出。
      throw LlmException(tr('云端解读暂不可用，已切换为本地解读'));
    }
  }

  String get _endpoint {
    final normalized = baseUrl.trim().replaceAll(RegExp(r'/+$'), '');
    return '$normalized/chat/completions';
  }
}
