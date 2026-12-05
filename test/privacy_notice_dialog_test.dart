// 隐私弹窗单击关闭回归测试（对应真机 P3-8：点「我已知晓」无响应）。
//
// 约束：单击一次必须关闭弹窗；持久化失败也不能让弹窗残留或抛出未处理异常。
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:menstrudel/theme/app_theme.dart';
import 'package:menstrudel/widgets/privacy_notice_dialog.dart';

/// 渲染一个可触发隐私弹窗的宿主页面。
Future<void> _pumpHost(
  WidgetTester tester, {
  required Future<void> Function() onAccepted,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      home: Scaffold(
        body: Builder(
          builder: (context) => Center(
            child: TextButton(
              onPressed: () =>
                  showPrivacyNoticeDialog(context, onAccepted: onAccepted),
              child: const Text('打开隐私说明'),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  group('隐私说明弹窗', () {
    testWidgets('单击一次「我已知晓」立即关闭弹窗', (WidgetTester tester) async {
      var accepted = 0;
      await _pumpHost(
        tester,
        onAccepted: () async {
          accepted++;
        },
      );

      await tester.tap(find.text('打开隐私说明'));
      await tester.pumpAndSettle();
      expect(find.text('隐私说明'), findsOneWidget);
      expect(find.text('我已知晓'), findsOneWidget);

      // 只点一次，不做任何补偿操作。
      await tester.tap(find.text('我已知晓'));
      await tester.pumpAndSettle();

      expect(find.text('隐私说明'), findsNothing, reason: '单击一次后弹窗必须已关闭');
      expect(find.text('打开隐私说明'), findsOneWidget);
      expect(accepted, 1, reason: '关闭弹窗后仍应完成一次持久化调用');
    });

    testWidgets('持久化抛异常时弹窗仍然关闭且无未处理异常',
        (WidgetTester tester) async {
      await _pumpHost(
        tester,
        onAccepted: () async => throw StateError('模拟保存失败'),
      );

      await tester.tap(find.text('打开隐私说明'));
      await tester.pumpAndSettle();
      expect(find.text('隐私说明'), findsOneWidget);

      await tester.tap(find.text('我已知晓'));
      await tester.pumpAndSettle();

      expect(find.text('隐私说明'), findsNothing);
      expect(tester.takeException(), isNull, reason: '保存失败不应冒泡到 UI');
    });

    testWidgets('点击「我已知晓」后弹窗不再响应遮罩外点击（已无残留路由）',
        (WidgetTester tester) async {
      await _pumpHost(tester, onAccepted: () async {});

      await tester.tap(find.text('打开隐私说明'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('我已知晓'));
      await tester.pumpAndSettle();

      // 关闭后再次点击遮罩区域不应崩溃，也不应重新出现弹窗。
      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();
      expect(find.text('我已知晓'), findsNothing);
      expect(tester.takeException(), isNull);
    });
  });
}
