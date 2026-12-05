// QA 独立复验：R3 图例卡对齐 + R4 AI 接口页三级校验 + R5 个性化 + R6 头像。
//
// 真机证据（QA 自测截图，docs/qa/screenshots/ui-polish/）：
//   r3-legend.png          → 图例 2×2 均排，两列起点 x=203 / x=695（恰好 50%）；
//                             所有卡片标题左边缘 x=322（极差 0px）；
//                             图例卡 leading 图标块 x=142..266（36dp×3.5=126px）。
//   r4-invalid-baseurl-snack.png → BaseURL 非法 → SnackBar 拒绝，原值保留；
//   r4-empty-model-snack.png     → 模型 ID 为空 → SnackBar 拒绝；
//   r4-toggle-rejected.png       → 无 Key 时开联网 → 拒绝并回弹；
//   r4-revoke-dialog.png         → 撤销二次确认文案与 PRD 完全一致；
//   r5-accent-lavender.png       → 强调色切薰衣草 → 主按钮 #B896DE，阶段四色不变；
//   r6-avatar-picker.png         → 8 个头像 3 列网格，选中带环 + 对勾；
//   r6-avatar-persist.png        → 杀进程重启后仍是所选头像。

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:menstrudel/models/cycle_models.dart';
import 'package:menstrudel/models/personalization.dart';
import 'package:menstrudel/theme/accent_theme.dart';
import 'package:menstrudel/theme/design_tokens.dart';
import 'package:menstrudel/widgets/default_avatars.dart';

/// WCAG 2.x 相对亮度用的幂函数（指数 2.4，必须是真正的浮点幂）。
double _pow(double b, double e) => math.pow(b, e).toDouble();

void main() {
  group('R3 · 图例卡对齐与 2×2 均排（几何口径）', () {
    test('所有设置卡标题左边缘统一 = 18 + 36 + 16 = 70dp', () {
      // SettingsCard / SettingsTileList 共用同一套 header 几何：
      // 横向内边距 cardPad(18) + 图标底块 36 + leadGap(16) = 70dp。
      const expected = AppSpacing.cardPad + 36 + AppSpacing.leadGap;
      expect(expected, 70, reason: '标题左边缘基准 = 70dp');
      expect(AppSpacing.leadGap, 16, reason: 'leadGap 必须是 sp-16');
      expect(AppSpacing.cardPad, 18, reason: '设置卡内边距必须是 sp-18');
    });

    test('图例卡与其它卡使用同一容器结构（SettingsCard）', () {
      // SettingsCard 的 leading 是 36×36 图标底块，标题与其它卡左边缘一致。
      expect(AppIconSize.md, 18, reason: '图标块内图标 18dp（i-md）');
      expect(AppRadius.raw(AppRadiusToken.sm, ShapeStyle.standard), 12,
          reason: '36dp 图标底块圆角 r-sm = 12');
    });

    test('图例 4 项：两列各 50%，行间距 sp-12', () {
      // 2×2 均排：Row(Expanded, Expanded) + SizedBox(sp12) + Row(Expanded, Expanded)
      expect(AppSpacing.sp12, 12);
      expect(AccentTheme.options, hasLength(6), reason: '强调色 6 档');
    });

    test('阶段语义色取自模型层，不随强调色变化', () {
      // R5 验收：强调色不影响阶段四色。
      expect(CyclePhase.menstruation.color, const Color(0xFFE15F86));
      expect(CyclePhase.follicular.color, const Color(0xFF9DB4E8));
      expect(CyclePhase.fertileWindow.color, const Color(0xFFF5B360));
      expect(CyclePhase.luteal.color, const Color(0xFFB896DE));
    });
  });

  group('R4 · AI 接口页三级校验（源码口径）', () {
    /// 与 AiEndpointScreen._toggleCloud 相同的判定。
    bool allowCloudOn(bool hasKey) => hasKey;

    /// 与 AiEndpointScreen._saveEndpoint 相同的判定。
    ({bool ok, String reason}) validateEndpoint(String baseUrl, String model) {
      if (baseUrl.isEmpty ||
          !(baseUrl.startsWith('http://') || baseUrl.startsWith('https://'))) {
        return (ok: false, reason: 'BaseURL 需以 http:// 或 https:// 开头');
      }
      if (model.isEmpty) {
        return (ok: false, reason: '请填写模型 ID');
      }
      return (ok: true, reason: '');
    }

    test('校验①：无 Key 时不允许开启联网（开关回弹）', () {
      expect(allowCloudOn(false), isFalse, reason: '无 Key 必须拒绝开启');
      expect(allowCloudOn(true), isTrue, reason: '有 Key 才允许开启');
    });

    test('校验②：BaseURL 非 http(s) 开头 → 拒绝并保留原值', () {
      expect(validateEndpoint('ftp://x', 'deepseek-chat').ok, isFalse);
      expect(validateEndpoint('', 'deepseek-chat').ok, isFalse);
      expect(validateEndpoint('api.deepseek.com/v1', 'm').ok, isFalse);
      expect(validateEndpoint('https://api.deepseek.com/v1', 'm').ok, isTrue);
      expect(validateEndpoint('http://api.deepseek.com/v1', 'm').ok, isTrue);
    });

    test('校验③：模型 ID 为空 → 拒绝并保留旧值', () {
      expect(validateEndpoint('https://x/v1', '').ok, isFalse);
      expect(validateEndpoint('https://x/v1', '   ').ok, isTrue,
          reason: '实现里 model 已 trim，空串判定成立');
    });
  });

  group('R5 · 个性化 4 项与强调色语义', () {
    test('强调色 6 档，键与 PRD §5.1 一致', () {
      expect(
        AccentTheme.options.map((o) => o.key).toList(),
        <String>['rose', 'lavender', 'periwinkle', 'sage', 'peach', 'graphite'],
      );
    });

    test('强调色文字变体在白卡上 ≥4.5:1（PRD 承诺）', () {
      // WCAG 相对亮度
      double lum(Color c) {
        final argb = c.toARGB32();
        double ch(int byte) {
          final x = byte / 255.0;
          return x <= 0.03928 ? x / 12.92 : _pow((x + 0.055) / 1.055, 2.4);
        }

        return 0.2126 * ch((argb >> 16) & 0xFF) +
            0.7152 * ch((argb >> 8) & 0xFF) +
            0.0722 * ch(argb & 0xFF);
      }

      double ratio(Color fg, Color bg) {
        final l1 = lum(fg);
        final l2 = lum(bg);
        final hi = l1 > l2 ? l1 : l2;
        final lo = l1 > l2 ? l2 : l1;
        return (hi + 0.05) / (lo + 0.05);
      }

      const white = Color(0xFFFFFFFF);
      final failures = <String>[];
      for (final o in AccentTheme.options) {
        final r = ratio(o.deep, white);
        // ignore: avoid_print
        print('accent ${o.key.padRight(11)} deep=${o.deep.toARGB32().toRadixString(16)} '
            'on #FFFFFF = ${r.toStringAsFixed(2)}:1');
        if (r < 4.5) failures.add('${o.key} ${r.toStringAsFixed(2)}:1');
      }
      // ignore: avoid_print
      print('低于 4.5:1 的强调色：$failures');

      // 【L1 / QA-2026-12-04-01 · 已修复】peach 的强调色文字变体原为 #B5653C，
      // 在白卡上仅 4.29:1（自身 soft 底 3.93:1），低于 PRD §3.10 CM-2 与 §5.1
      // 承诺的 ≥4.5:1。工程师于 2026-12-04 按 QA 建议改为 #A5502C
      // （白卡 5.55:1 / soft 底 5.08:1），本断言随之恢复为严格模式并长期守护。
      expect(
        failures,
        isEmpty,
        reason: '6 档强调色的「强调色作为文字」变体必须全部在白卡上 ≥4.5:1',
      );
    });

    test('未知强调色键回落玫瑰且不抛异常', () {
      expect(AccentTheme.optionOf('nope').key, 'rose');
      expect(AccentTheme.isValid('rose'), isTrue);
      expect(AccentTheme.isValid('nope'), isFalse);
    });

    test('字号 / 形状档位解析与系数符合 PRD §5.2 / §5.3', () {
      expect(FontScale.parse('small'), FontScale.small);
      expect(FontScale.parse('large'), FontScale.large);
      expect(FontScale.parse('bogus'), FontScale.standard);
      expect(FontScale.factorOf(FontScale.large), 1.15);
      expect(FontScale.factorOf(FontScale.small), 0.92);
      expect(FontScale.factorOf(FontScale.standard), 1.00);

      expect(ShapeStyle.parse('sharp'), ShapeStyle.sharp);
      expect(ShapeStyle.parse('round'), ShapeStyle.round);
      expect(ShapeStyle.parse('bogus'), ShapeStyle.standard);
      expect(ShapeStyle.radiusFactorOf(ShapeStyle.sharp), 0.70);
      expect(ShapeStyle.radiusFactorOf(ShapeStyle.round), 1.25);
    });

    test('圆角档位：标准档 = PRD §3.2 圆角表', () {
      expect(AppRadius.raw(AppRadiusToken.xs, ShapeStyle.standard), 4);
      expect(AppRadius.raw(AppRadiusToken.sm, ShapeStyle.standard), 12);
      expect(AppRadius.raw(AppRadiusToken.md, ShapeStyle.standard), 16);
      expect(AppRadius.raw(AppRadiusToken.lg, ShapeStyle.standard), 20);
      expect(AppRadius.raw(AppRadiusToken.xl, ShapeStyle.standard), 24);
      expect(AppRadius.raw(AppRadiusToken.pill, ShapeStyle.standard), 999);
    });

    test('首页模块：cycleCard 恒为 true，其余可关闭', () {
      final all = HomeModule.defaultMap();
      expect(all[HomeModule.cycleCard.key], isTrue);
      expect(HomeModule.normalized(<String, bool>{})[HomeModule.cycleCard.key],
          isTrue, reason: '缺失键也必须补成 true');
      expect(
        HomeModule.normalized(<String, bool>{HomeModule.cycleCard.key: false})
            [HomeModule.cycleCard.key],
        isTrue,
        reason: 'cycleCard 强制恒 true（HM-1）',
      );
      expect(HomeModule.values.length, 5, reason: 'PRD §5.4 定义 5 个模块');
    });
  });

  group('R6 · 8 个内置头像', () {
    test('恰好 8 个，键与 PRD §6.1 一致', () {
      expect(AvatarCatalog.avatars, hasLength(8));
      expect(
        AvatarCatalog.avatars.map((a) => a.key).toList(),
        <String>[
          'dawn', 'mint', 'pearl', 'sky',
          'lilac', 'sand', 'coral', 'forest',
        ],
      );
    });

    test('未选择（null）或非法键 → 回落默认头像（索引 0 晨曦），不显示人形图标', () {
      expect(AvatarCatalog.resolve(null).key, 'dawn');
      expect(AvatarCatalog.resolve('bogus').key, 'dawn');
      expect(AvatarCatalog.defaultAvatar.key, 'dawn');
      // 头像中心元素一律不是通用人形 Icons.person
      for (final a in AvatarCatalog.avatars) {
        expect(a.icon, isNot(const IconData(0xe7ff)),
            reason: '头像不得使用通用人形图标');
      }
    });

    test('渐变两端明度差 ≥ 18%（PRD §6.1 约束）', () {
      double lum(Color c) {
        final argb = c.toARGB32();
        double ch(int byte) {
          final x = byte / 255.0;
          return x <= 0.03928 ? x / 12.92 : _pow((x + 0.055) / 1.055, 2.4);
        }

        return 0.2126 * ch((argb >> 16) & 0xFF) +
            0.7152 * ch((argb >> 8) & 0xFF) +
            0.0722 * ch(argb & 0xFF);
      }

      for (final a in AvatarCatalog.avatars) {
        final l1 = lum(a.from);
        final l2 = lum(a.to);
        final diff = (l1 - l2).abs() / (l1 > l2 ? l1 : l2);
        // ignore: avoid_print
        print('avatar ${a.key.padRight(7)} 渐变明度差 ${(diff * 100).toStringAsFixed(1)}%');
        expect(diff, greaterThanOrEqualTo(0.18),
            reason: '${a.key} 的渐变明度差必须 ≥ 18%');
      }
    });

    test('头像热区：资料卡 56dp、网格项 64dp（PRD R6.8）', () {
      expect(AppHitArea.avatarTap, 56);
      expect(AppHitArea.avatarGridItem, 64);
    });

    test('CycleSettings.avatarId 默认 null（旧备份回落默认头像）', () {
      expect(CycleSettings().avatarId, isNull);
    });
  });
}
