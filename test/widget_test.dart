import 'package:flutter_test/flutter_test.dart';
import 'package:menstrudel/main.dart';

void main() {
  testWidgets('App boots and shows onboarding on first launch',
      (WidgetTester tester) async {
    await tester.pumpWidget(const ZhixuApp());
    await tester.pumpAndSettle();
    // 首次启动（无本地存储）应进入引导页
    expect(find.text('欢迎使用 知序'), findsOneWidget);
  });

  testWidgets('初始化失败时显示错误页而不是进入主应用',
      (WidgetTester tester) async {
    await tester.pumpWidget(const ZhixuBootErrorApp(error: 'test error'));
    expect(find.text('本地数据初始化失败'), findsOneWidget);
    expect(find.text('重试'), findsOneWidget);
  });
}
