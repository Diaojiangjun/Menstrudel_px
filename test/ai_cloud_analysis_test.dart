import 'package:flutter_test/flutter_test.dart';
import 'package:menstrudel/l10n/l10n.dart';
import 'package:menstrudel/utils/ai_cloud_analysis.dart';

void main() {
  tearDown(() => L10n.apply('zh'));

  test('解析带 ```json 围栏的结构化响应', () {
    const raw = '''
```json
{
  "summary": "整体较规律",
  "sections": [
    {"title": "周期规律", "points": ["平均 29 天", "波动 3 天"]},
    {"title": "症状解读", "points": ["经前头痛较多"]}
  ],
  "suggestions": ["保持 7-8 小时睡眠"],
  "attention": ["中重度痛感 2 天"]
}
```
''';
    final result = CloudAnalysis.tryParse(raw);
    expect(result, isNotNull);
    expect(result!.summary, '整体较规律');
    expect(result.sections, hasLength(2));
    expect(result.sections.first.title, '周期规律');
    expect(result.sections.first.points, <String>['平均 29 天', '波动 3 天']);
    expect(result.suggestions, <String>['保持 7-8 小时睡眠']);
    expect(result.attention, <String>['中重度痛感 2 天']);
  });

  test('响应前后带说明文字时仍能提取 JSON', () {
    const raw = '以下是分析结果：\n{"summary":"稳定","sections":[]}\n希望有帮助。';
    final result = CloudAnalysis.tryParse(raw);
    expect(result, isNotNull);
    expect(result!.summary, '稳定');
  });

  test('字段缺失时只保留有效部分', () {
    const raw = '{"sections":[{"title":"情绪","points":["焦虑 2 天"]}]}';
    final result = CloudAnalysis.tryParse(raw);
    expect(result, isNotNull);
    expect(result!.summary, isEmpty);
    expect(result.suggestions, isEmpty);
    expect(result.sections.single.title, '情绪');
  });

  test('section 用 content 字符串也能解析', () {
    const raw =
        '{"summary":"ok","sections":[{"title":"睡眠","content":"平均 6 小时"}]}';
    final result = CloudAnalysis.tryParse(raw);
    expect(result, isNotNull);
    expect(result!.sections.single.points, <String>['平均 6 小时']);
  });

  test('points 为换行字符串时按行拆分', () {
    const raw =
        '{"summary":"ok","sections":[{"title":"周期","points":"平均 29 天\\n最短 27 天"}]}';
    final result = CloudAnalysis.tryParse(raw);
    expect(result!.sections.single.points, <String>['平均 29 天', '最短 27 天']);
  });

  test('坏 JSON / 纯文本 / 空对象均返回 null 以回退原文', () {
    expect(CloudAnalysis.tryParse('这不是 JSON'), isNull);
    expect(CloudAnalysis.tryParse('```json\n{broken}\n```'), isNull);
    expect(CloudAnalysis.tryParse('{}'), isNull);
    expect(CloudAnalysis.tryParse('   '), isNull);
  });

  test('toPlainText 按当前语言输出分组标题', () {
    const analysis = CloudAnalysis(
      summary: '稳定',
      suggestions: <String>['多休息'],
      attention: <String>['留意痛感'],
    );
    final zh = analysis.toPlainText();
    expect(zh, contains('日常建议'));
    expect(zh, contains('需要关注'));

    L10n.apply('en');
    final en = analysis.toPlainText();
    expect(en, contains('Daily suggestions'));
    expect(en, contains('Points to watch'));
  });
}
