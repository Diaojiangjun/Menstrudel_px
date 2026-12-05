import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:menstrudel/models/cycle_models.dart';
import 'package:menstrudel/screens/settings_screen.dart';
import 'package:menstrudel/theme/app_theme.dart';

import 'support/test_hive.dart';

/// 回归：弹窗控制器必须在路由退场动画结束后才释放。
///
/// 早前 `_addMedication` 在 `await showDialog` 返回后立即 dispose 控制器，
/// 但 AlertDialog 的退场动画仍会重建 TextField，导致真机崩溃：
/// “A TextEditingController was used after being disposed.”
Future<void> _pumpSettings(WidgetTester tester) async {
  tester.view.physicalSize = const Size(1080, 2800);
  tester.view.devicePixelRatio = 3.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.build(Brightness.light, CycleSettings()),
      home: const SettingsScreen(),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  setUp(TestHive.installSecureStorageMock);
  tearDown(TestHive.removeSecureStorageMock);

  testWidgets('关闭「添加服药提醒」弹窗后不出现控制器已释放异常', (tester) async {
    await _pumpSettings(tester);

    final addButton = find.text('添加提醒');
    await tester.ensureVisible(addButton);
    await tester.pumpAndSettle();
    await tester.tap(addButton);
    await tester.pumpAndSettle();

    // 弹窗内确实有控制器绑定的输入框。
    expect(find.text('添加服药提醒'), findsOneWidget);
    expect(find.byType(TextField), findsNWidgets(2));

    await tester.tap(find.text('取消'));
    // 逐帧推进退场动画，模拟真机在动画中重建 TextField 的时机。
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 80));
    await tester.pump(const Duration(milliseconds: 250));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('添加服药提醒'), findsNothing);
  });
}
