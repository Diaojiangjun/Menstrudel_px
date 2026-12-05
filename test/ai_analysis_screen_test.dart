import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:menstrudel/l10n/l10n.dart';
import 'package:menstrudel/screens/ai_analysis_screen.dart';

import 'support/test_hive.dart';

Widget _wrap(Widget child, Locale locale) => MaterialApp(
  locale: locale,
  localizationsDelegates: const [
    GlobalMaterialLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
  ],
  supportedLocales: const [
    Locale('zh', 'CN'),
    Locale('zh', 'TW'),
    Locale('en'),
  ],
  home: child,
);

void main() {
  setUpAll(() {
    TestHive.installSecureStorageMock();
  });

  tearDownAll(() {
    TestHive.removeSecureStorageMock();
  });

  tearDown(() => L10n.apply('zh'));

  testWidgets('空数据时展示本地空态与「去开启联网增强」', (tester) async {
    L10n.apply('zh');
    await tester.pumpWidget(
      _wrap(const AiAnalysisScreen(), const Locale('zh', 'CN')),
    );
    await tester.pumpAndSettle();

    expect(find.text('AI 智能分析'), findsOneWidget);
    expect(find.text('本地分析'), findsOneWidget);
    expect(find.text('数据还不足'), findsOneWidget);
    expect(find.text('去开启联网增强'), findsOneWidget);
    expect(find.text('继续追问'), findsOneWidget);
    expect(find.text('输入追问…'), findsOneWidget);
    expect(find.text('导出报告'), findsOneWidget);
    expect(find.text('分享报告'), findsOneWidget);
    expect(find.text('暂未生成云端分析'), findsNothing);
  });

  testWidgets('英文界面：页面与空态跟随语言', (tester) async {
    L10n.apply('en');
    await tester.pumpWidget(
      _wrap(const AiAnalysisScreen(), const Locale('en')),
    );
    await tester.pumpAndSettle();

    expect(find.text('AI analysis'), findsOneWidget);
    expect(find.text('Local analysis'), findsOneWidget);
    expect(find.text('Not enough data yet'), findsOneWidget);
    expect(find.text('Turn on online enhancement'), findsOneWidget);
    expect(find.text('Ask follow-up'), findsOneWidget);
    expect(find.text('Type a follow-up…'), findsOneWidget);
    expect(find.text('Export report'), findsOneWidget);
    expect(find.text('Share report'), findsOneWidget);
    expect(find.text('数据还不足'), findsNothing);
  });
}
