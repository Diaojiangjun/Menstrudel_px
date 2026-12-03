import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:menstrudel/screens/lock_screen.dart';

void main() {
  /// 复现缺陷：键盘宽度曾用 `clamp(260, available)` 计算，
  /// 当可用宽度 < 308dp（折叠屏外屏 280dp、分屏小窗）时
  /// upper < lower，num.clamp 抛 ArgumentError，锁屏直接白屏。
  void useScreenSize(WidgetTester tester, Size size) {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
  }

  testWidgets('窄屏机型（折叠屏外屏 280dp）下锁屏不崩溃', (tester) async {
    useScreenSize(tester, const Size(280, 653));
    await tester.pumpWidget(const MaterialApp(home: LockScreen()));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('设置解锁密码'), findsOneWidget);
    expect(find.text('1'), findsOneWidget);
  });

  testWidgets('分屏小窗（240dp）下锁屏不崩溃', (tester) async {
    useScreenSize(tester, const Size(240, 640));
    await tester.pumpWidget(const MaterialApp(home: LockScreen()));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('1'), findsOneWidget);
  });

  testWidgets('常规机型（411dp）下锁屏正常渲染', (tester) async {
    useScreenSize(tester, const Size(411, 869));
    await tester.pumpWidget(const MaterialApp(home: LockScreen()));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('设置解锁密码'), findsOneWidget);
  });

  testWidgets('输入未满 6 位时给出确认入口与长度提示', (tester) async {
    useScreenSize(tester, const Size(411, 869));
    await tester.pumpWidget(const MaterialApp(home: LockScreen()));
    await tester.pumpAndSettle();

    // 尚未输入：没有确认按钮
    expect(find.text('确定'), findsNothing);

    await tester.tap(find.text('1'));
    await tester.pumpAndSettle();
    expect(find.text('确定'), findsOneWidget);

    // 未满 6 位时提交应给出明确提示而不是静默无响应
    await tester.tap(find.text('确定'));
    await tester.pumpAndSettle();
    expect(find.text('请输入 6 位密码'), findsOneWidget);
  });
}
