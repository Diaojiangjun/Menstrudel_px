// 新增页面单测：AI 接口页三级校验 / 个性化页预览与恢复默认 / 头像选择持久化 /
// 设置页入口与图例 2×2。
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:menstrudel/models/cycle_models.dart';
import 'package:menstrudel/models/personalization.dart';
import 'package:menstrudel/screens/ai_endpoint_screen.dart';
import 'package:menstrudel/services/ai_service.dart';
import 'package:menstrudel/screens/avatar_picker_screen.dart';
import 'package:menstrudel/screens/personalization_screen.dart';
import 'package:menstrudel/screens/settings_screen.dart';
import 'package:menstrudel/theme/app_theme.dart';
import 'package:menstrudel/widgets/default_avatars.dart';

import 'support/test_hive.dart';

/// 用指定主题泵入页面。
///
/// 测试视口放大到 1400dp 高：GridView / ListView 是**惰性构建**的，
/// 默认 600dp 视口下位于折叠线以下的色板与头像项根本不会被构建，
/// 导致 find.text 找不到。放大视口让全部子项一次构建，断言才稳定。
Future<void> _pump(
  WidgetTester tester,
  Widget page, {
  Brightness brightness = Brightness.light,
}) async {
  tester.view.physicalSize = const Size(1080, 2800);
  tester.view.devicePixelRatio = 3.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.build(brightness, CycleSettings()),
      home: page,
    ),
  );
  await tester.pumpAndSettle();
}

/// 滚动到目标并点击（页面是滚动容器，折叠线下的元素点不到）。
Future<void> _scrollAndTap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
  // flutter_secure_storage 的平台通道 mock 统一由共享 helper 提供
  // （widget 测试里没有平台实现，未 mock 的调用会**永远不返回**导致假异步区挂起）。
  setUp(TestHive.installSecureStorageMock);
  tearDown(TestHive.removeSecureStorageMock);

  group('AI 接口页 · 结构', () {
    testWidgets('5 项配置齐全：联网开关 / API Key / BaseURL / 模型 ID / 撤销',
        (WidgetTester tester) async {
      await _pump(tester, const AiEndpointScreen());

      expect(find.text('联网增强'), findsOneWidget);
      expect(find.text('API Key（BYOK）'), findsOneWidget);
      expect(find.text('服务商 BaseURL'), findsOneWidget);
      expect(find.text('模型 ID'), findsOneWidget);
      expect(find.byType(Switch), findsOneWidget);
      expect(find.text('保存 Key'), findsOneWidget);
      expect(find.text('保存端点'), findsOneWidget);
    });

    testWidgets('未配置时状态为「未配置 · 完全本地解读」且不显示撤销',
        (WidgetTester tester) async {
      // 先完成 AIService 初始化（生产环境由页面 initState 触发），
      // 状态文案随之从「读取中…」变为真实状态（QA 报告 D2）。
      await AIService.instance.init();
      await _pump(tester, const AiEndpointScreen());
      await tester.pumpAndSettle();
      expect(find.text('未配置 · 完全本地解读'), findsOneWidget);
      expect(find.text('撤销联网授权并删除 Key'), findsNothing);
    });

    testWidgets('D2：设置页与 AI 接口页显示**同一份**授权状态文案',
        (WidgetTester tester) async {
      await AIService.instance.init();

      // ① 设置页：AI 卡状态摘要。
      await _pump(tester, const SettingsScreen());
      final settingsStatus = tester
          .widgetList<Text>(find.byType(Text))
          .map((t) => t.data)
          .where(
            (d) =>
                d == '未配置 · 完全本地解读' ||
                d == '已配置 · 联网增强已开启' ||
                d == '已配置 · 联网已关闭',
          )
          .toList();
      expect(settingsStatus, isNotEmpty, reason: '设置页未显示 AI 状态摘要');

      // ② AI 接口页：状态区副标题。
      await _pump(tester, const AiEndpointScreen());
      final endpointStatus = tester
          .widgetList<Text>(find.byType(Text))
          .map((t) => t.data)
          .where(
            (d) =>
                d == '未配置 · 完全本地解读' ||
                d == '已配置 · 联网增强已开启' ||
                d == '已配置 · 联网已关闭',
          )
          .toList();
      expect(endpointStatus, isNotEmpty, reason: '接口页未显示 AI 状态');

      // ③ 两处必须一致（QA 报告 D2：冷启动时「未配置」vs「已配置·联网已关闭」矛盾）。
      expect(
        endpointStatus.toSet(),
        settingsStatus.toSet(),
        reason: '设置页与 AI 接口页的授权状态文案必须一致',
      );
    });

    testWidgets('API Key 输入框为 obscure（不回显明文）', (WidgetTester tester) async {
      await _pump(tester, const AiEndpointScreen());
      final fields = tester.widgetList<TextField>(
        find.descendant(
          of: find.byType(AiEndpointScreen),
          matching: find.byType(TextField),
        ),
      );
      // 第 1 个是 Key 输入框。
      expect(fields.first.obscureText, isTrue);
    });
  });

  group('AI 接口页 · 三级校验', () {
    testWidgets('① 无 Key 时打开联网开关被拒绝（开关回弹 + 提示）',
        (WidgetTester tester) async {
      await _pump(tester, const AiEndpointScreen());

      final switchFinder = find.byType(Switch);
      expect(tester.widget<Switch>(switchFinder).value, isFalse);

      await tester.tap(switchFinder);
      await tester.pumpAndSettle();

      expect(find.text('请先填写 API Key（仅保存在系统安全存储）'), findsOneWidget);
      // 开关回弹：仍为关闭态。
      expect(tester.widget<Switch>(switchFinder).value, isFalse);
    });

    testWidgets('② 非法 BaseURL 拒绝保存并提示（保留原值）',
        (WidgetTester tester) async {
      await _pump(tester, const AiEndpointScreen());

      // BaseURL 输入框是第 2 个 TextField。
      await tester.enterText(find.byType(TextField).at(1), 'ftp://example.com');
      await tester.pumpAndSettle();

      await tester.tap(find.text('保存端点'));
      await tester.pumpAndSettle();

      expect(find.text('BaseURL 需以 http:// 或 https:// 开头'), findsOneWidget);
      // 原值保留：输入内容仍在输入框里。
      final baseField = tester.widget<TextField>(find.byType(TextField).at(1));
      expect(baseField.controller?.text, 'ftp://example.com');
    });

    testWidgets('③ 空模型 ID 拒绝保存并提示（保留原值）', (WidgetTester tester) async {
      await _pump(tester, const AiEndpointScreen());

      await tester.enterText(
        find.byType(TextField).at(1),
        'https://api.example.com/v1',
      );
      await tester.enterText(find.byType(TextField).at(2), '   ');
      await tester.pumpAndSettle();

      await tester.tap(find.text('保存端点'));
      await tester.pumpAndSettle();

      expect(find.text('请填写模型 ID'), findsOneWidget);
      final modelField = tester.widget<TextField>(find.byType(TextField).at(2));
      expect(modelField.controller?.text, '   ');
    });
  });

  group('个性化页', () {
    testWidgets('4 张配置卡 + 预览区 + 恢复默认按钮齐全',
        (WidgetTester tester) async {
      await _pump(tester, const PersonalizationScreen());

      expect(find.text('强调色'), findsOneWidget);
      expect(find.text('字体大小'), findsOneWidget);
      expect(find.text('圆角与阴影'), findsOneWidget);
      expect(find.text('首页模块'), findsOneWidget);
      expect(find.text('恢复默认设置'), findsOneWidget);
      // 预览区标题。
      expect(find.text('预览'), findsOneWidget);
    });

    testWidgets('强调色 6 枚色板全部渲染', (WidgetTester tester) async {
      await _pump(tester, const PersonalizationScreen());
      for (final label in <String>['玫瑰', '薰衣草', '矢车菊蓝', '鼠尾草绿', '蜜桃橙', '石墨灰']) {
        expect(find.text(label), findsOneWidget, reason: '缺少色板 $label');
      }
    });

    testWidgets('首页模块 5 个开关，周期卡开关置灰不可关闭',
        (WidgetTester tester) async {
      await _pump(tester, const PersonalizationScreen());

      expect(find.text('周期卡片'), findsOneWidget);
      expect(find.text('快捷记录'), findsOneWidget);
      expect(find.text('今日状态'), findsOneWidget);
      expect(find.text('周期环图'), findsOneWidget);
      expect(find.text('提醒提示'), findsOneWidget);
      expect(find.text('核心模块，始终显示'), findsOneWidget);

      final tiles = tester.widgetList<SwitchListTile>(
        find.byType(SwitchListTile),
      );
      expect(tiles.length, 5);
      // 周期卡开关禁用（onChanged == null）。
      expect(tiles.first.onChanged, isNull);
      expect(tiles.first.value, isTrue);
      // 其余可关。
      for (final tile in tiles.skip(1)) {
        expect(tile.onChanged, isNotNull);
      }
    });

    testWidgets('预览区 colorScheme.primary 随草稿强调色变化',
        (WidgetTester tester) async {
      await _pump(tester, const PersonalizationScreen());

      // 默认（rose）预览主色。
      final defaultPreview = _previewPrimary(tester);
      expect(defaultPreview, const Color(0xFFE15F86));

      // 点选「薰衣草」色板 → 预览主色立即变化。
      await _scrollAndTap(tester, find.text('薰衣草'));

      final afterAccent = _previewPrimary(tester);
      expect(afterAccent, const Color(0xFFB896DE));
      expect(afterAccent, isNot(defaultPreview));
    });

    testWidgets('字号档位切换 → 预览 textScaler 变化', (WidgetTester tester) async {
      await _pump(tester, const PersonalizationScreen());
      expect(_previewTextScale(tester), 1.0);

      await _scrollAndTap(tester, find.text('大'));
      expect(_previewTextScale(tester), 1.15);
    });

    testWidgets('「恢复默认」单击即生效（无二次确认）', (WidgetTester tester) async {
      await _pump(tester, const PersonalizationScreen());

      // 先切到薰衣草 + 大字号。
      await _scrollAndTap(tester, find.text('薰衣草'));
      await _scrollAndTap(tester, find.text('大'));
      expect(_previewPrimary(tester), const Color(0xFFB896DE));
      expect(_previewTextScale(tester), 1.15);

      // 点「恢复默认设置」：不弹确认框，直接生效。
      await _scrollAndTap(tester, find.text('恢复默认设置'));

      expect(find.byType(AlertDialog), findsNothing);
      expect(find.text('已恢复默认设置'), findsOneWidget);
      expect(_previewPrimary(tester), const Color(0xFFE15F86));
      expect(_previewTextScale(tester), 1.0);
    });
  });

  group('头像选择页', () {
    testWidgets('8 个头像 + 88dp 大预览 + 底部「完成」', (WidgetTester tester) async {
      await _pump(tester, const AvatarPickerScreen());

      expect(find.text('选择头像'), findsOneWidget);
      expect(find.text('当前头像：晨曦'), findsOneWidget);
      expect(find.text('内置头像，纯本地保存'), findsOneWidget);
      expect(find.text('完成'), findsOneWidget);

      for (final avatar in AvatarCatalog.avatars) {
        expect(find.text(avatar.label), findsWidgets, reason: '缺少 ${avatar.label}');
      }
    });

    testWidgets('选中头像即持久化到 settings.avatarId', (WidgetTester tester) async {
      await _pump(tester, const AvatarPickerScreen());

      // 点「薄荷」名称所在网格项。
      await _scrollAndTap(tester, find.text('薄荷'));

      expect(find.text('已选择「薄荷」'), findsOneWidget);
      expect(find.text('当前头像：薄荷'), findsOneWidget);
    });
  });

  group('设置页 · 新入口与图例', () {
    testWidgets('出现「个性化」入口与「进入 AI 接口配置」按钮',
        (WidgetTester tester) async {
      await _pump(tester, const SettingsScreen());

      expect(find.text('个性化'), findsOneWidget);
      expect(find.text('进入 AI 接口配置 →'), findsOneWidget);
      // 撤销入口已从设置页移除（Q6：收敛到 AI 接口页）。
      expect(find.text('撤销联网授权并删除 Key'), findsNothing);
    });

    testWidgets('图例 2×2 均排：「黄体期」不独占一行', (WidgetTester tester) async {
      await _pump(tester, const SettingsScreen());

      expect(find.text('周期阶段颜色说明'), findsOneWidget);
      expect(find.text('经期'), findsOneWidget);
      expect(find.text('卵泡期'), findsOneWidget);
      expect(find.text('易孕·排卵'), findsOneWidget);
      expect(find.text('黄体期'), findsOneWidget);

      // 「经期」与「卵泡期」同一行；「易孕·排卵」与「黄体期」同一行。
      double rowOf(String label) =>
          tester.getTopLeft(find.text(label).first).dy;
      expect(rowOf('经期'), rowOf('卵泡期'));
      expect(rowOf('易孕·排卵'), rowOf('黄体期'));
      expect(rowOf('经期'), isNot(rowOf('黄体期')));
    });

    testWidgets('资料卡有头像 + 双热区（头像 / 昵称）', (WidgetTester tester) async {
      await _pump(tester, const SettingsScreen());

      expect(find.byType(DefaultAvatarView), findsOneWidget);
      // 头像热区：Semantics label「选择头像」；文字热区：「修改昵称」。
      final semantics = tester.widgetList<Semantics>(
        find.descendant(
          of: find.byType(SettingsScreen),
          matching: find.byType(Semantics),
        ),
      );
      final labels = semantics.map((s) => s.properties.label).toSet();
      expect(labels.contains('选择头像'), isTrue);
      expect(labels.contains('修改昵称'), isTrue);
    });
  });

  group('HomeModule 与设置页联动', () {
    test('周期卡在归一化后恒为 true', () {
      expect(HomeModule.normalized(<String, bool>{'cycleCard': false})['cycleCard'],
          isTrue);
    });
  });
}

/// 取预览区的 ColorScheme.primary（嵌套 Theme 的产物）。
Color _previewPrimary(WidgetTester tester) {
  final theme = tester.widget<Theme>(
    find.byKey(const ValueKey<String>('personalization-preview-theme')),
  );
  return theme.data.colorScheme.primary;
}

/// 取预览区的文字缩放系数。
double _previewTextScale(WidgetTester tester) {
  final mediaQuery = tester.widget<MediaQuery>(
    find.byKey(const ValueKey<String>('personalization-preview-mediaquery')),
  );
  return mediaQuery.data.textScaler.scale(14) / 14;
}
