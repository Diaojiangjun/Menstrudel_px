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
}
