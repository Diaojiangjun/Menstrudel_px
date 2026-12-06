/// 云端深度分析的结构化结果与解析器。
///
/// 云端模型被要求只返回一个 JSON 对象，但真实服务可能附带 ```json 围栏、
/// 前后说明文字或字段缺失，因此这里做「宽松解析」：
/// - 解析成功：交给页面渲染为 摘要 / 分区结论 / 建议 / 关注点。
/// - 解析失败：返回 null，页面回退展示原始文本，绝不丢内容。
library;

import 'dart:convert';

import '../l10n/l10n.dart';

/// 云端分析的一个分区（如「周期规律」「症状与情绪」）。
class CloudAnalysisSection {
  final String title;
  final List<String> points;

  const CloudAnalysisSection({required this.title, required this.points});
}

/// 结构化云端深度分析。
class CloudAnalysis {
  /// 一句话总体结论。
  final String summary;

  /// 多维分区结论。
  final List<CloudAnalysisSection> sections;

  /// 日常建议。
  final List<String> suggestions;

  /// 需要关注的点。
  final List<String> attention;

  const CloudAnalysis({
    this.summary = '',
    this.sections = const <CloudAnalysisSection>[],
    this.suggestions = const <String>[],
    this.attention = const <String>[],
  });

  bool get isEmpty =>
      summary.isEmpty &&
      sections.isEmpty &&
      suggestions.isEmpty &&
      attention.isEmpty;

  /// 宽松解析模型输出；无法得到任何有效内容时返回 null。
  static CloudAnalysis? tryParse(String raw) {
    final text = _extractJson(raw);
    if (text.isEmpty) return null;

    Object? decoded;
    try {
      decoded = jsonDecode(text);
    } on FormatException {
      return null;
    }
    if (decoded is! Map) return null;

    final map = Map<String, dynamic>.from(decoded);
    final summary = _clean(map['summary']);
    final sections = _sections(map['sections']);
    final suggestions = _points(map['suggestions']);
    final attention = _points(map['attention'] ?? map['watchouts']);

    final result = CloudAnalysis(
      summary: summary.isEmpty ? _clean(map['overview']) : summary,
      sections: sections,
      suggestions: suggestions,
      attention: attention,
    );
    return result.isEmpty ? null : result;
  }

  /// 纯文本形式（写入 PDF 报告，或复制分享）。
  String toPlainText() {
    final buffer = StringBuffer();
    if (summary.isNotEmpty) buffer.writeln(summary);
    for (final section in sections) {
      buffer.writeln();
      buffer.writeln(section.title);
      for (final point in section.points) {
        buffer.writeln('· $point');
      }
    }
    if (suggestions.isNotEmpty) {
      buffer.writeln();
      buffer.writeln(tr('日常建议'));
      for (final item in suggestions) {
        buffer.writeln('· $item');
      }
    }
    if (attention.isNotEmpty) {
      buffer.writeln();
      buffer.writeln(tr('需要关注'));
      for (final item in attention) {
        buffer.writeln('· $item');
      }
    }
    return buffer.toString().trim();
  }

  /// 去掉代码围栏与 JSON 前后的说明文字，提取第一个 `{` 到最后一个 `}`。
  static String _extractJson(String raw) {
    var text = raw.trim();
    final fenced = RegExp(
      r'^```(?:json)?\s*([\s\S]*?)\s*```$',
      caseSensitive: false,
    ).firstMatch(text);
    if (fenced != null) text = fenced.group(1)!.trim();
    if (!text.startsWith('{')) {
      final start = text.indexOf('{');
      final end = text.lastIndexOf('}');
      if (start >= 0 && end > start) {
        text = text.substring(start, end + 1);
      }
    }
    return text;
  }

  static List<CloudAnalysisSection> _sections(dynamic raw) {
    if (raw is! List) return const <CloudAnalysisSection>[];
    final out = <CloudAnalysisSection>[];
    for (final item in raw) {
      if (item is! Map) continue;
      final map = Map<String, dynamic>.from(item);
      final title = _clean(map['title']);
      var points = _points(map['points'] ?? map['items'] ?? map['bullets']);
      if (points.isEmpty) {
        final content = _clean(map['content'] ?? map['body'] ?? map['text']);
        if (content.isNotEmpty) points = <String>[content];
      }
      if (title.isEmpty || points.isEmpty) continue;
      out.add(CloudAnalysisSection(title: title, points: points));
    }
    return out;
  }

  /// 接受字符串（按行拆分）或字符串数组，过滤空项。
  static List<String> _points(dynamic raw) {
    if (raw is String) {
      return raw
          .split(RegExp(r'\n+'))
          .map(_clean)
          .where((e) => e.isNotEmpty)
          .toList();
    }
    if (raw is List) {
      return raw.map(_clean).where((e) => e.isNotEmpty).toList();
    }
    return const <String>[];
  }

  static String _clean(dynamic value) {
    if (value is String) return value.trim();
    if (value is num) return value.toString();
    return '';
  }
}
