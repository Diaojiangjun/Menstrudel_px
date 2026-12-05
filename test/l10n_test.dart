import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:menstrudel/l10n/app_language.dart';
import 'package:menstrudel/l10n/app_strings.dart';
import 'package:menstrudel/l10n/l10n.dart';
import 'package:menstrudel/models/cycle_models.dart';

void main() {
  tearDown(() {
    // 每个用例结束后恢复默认语言，避免影响其它测试。
    L10n.apply(AppLanguage.settingZhCN);
  });

  group('语言解析', () {
    test('显式设置值优先', () {
      expect(L10n.resolve('zh'), AppLanguage.zhCN);
      expect(L10n.resolve('zh_TW'), AppLanguage.zhTW);
      expect(L10n.resolve('en'), AppLanguage.en);
    });

    test('跟随系统：中文地区 / 英文 / 未知回落', () {
      expect(
        L10n.resolve('system', systemLocales: const [Locale('zh', 'CN')]),
        AppLanguage.zhCN,
      );
      expect(
        L10n.resolve('system', systemLocales: const [Locale('zh', 'TW')]),
        AppLanguage.zhTW,
      );
      expect(
        L10n.resolve('system', systemLocales: const [Locale('zh', 'HK')]),
        AppLanguage.zhTW,
      );
      expect(
        L10n.resolve('system', systemLocales: const [Locale('en', 'US')]),
        AppLanguage.en,
      );
      expect(
        L10n.resolve('system', systemLocales: const [Locale('ja', 'JP')]),
        AppLanguage.zhCN,
      );
    });

    test('localeOf：system 返回 null 交给 Flutter 解析', () {
      expect(L10n.localeOf('system'), isNull);
      expect(L10n.localeOf('zh'), const Locale('zh', 'CN'));
      expect(L10n.localeOf('zh_TW'), const Locale('zh', 'TW'));
      expect(L10n.localeOf('en'), const Locale('en'));
    });
  });

  group('取词', () {
    test('简体中文直接返回原文并替换占位符', () {
      L10n.apply('zh');
      expect(tr('保存'), '保存');
      expect(tr('已记录 {n} 天', {'n': 12}), '已记录 12 天');
    });

    test('英文 / 繁体查词典', () {
      L10n.apply('en');
      expect(tr('保存'), 'Save');
      expect(tr('首页'), 'Home');
      expect(tr('已记录 {n} 天 · 点击修改昵称', {'n': 12}), isNot(contains('\u4e00')));

      L10n.apply('zh_TW');
      expect(tr('保存'), '儲存');
      expect(tr('首页'), '首頁');
    });

    test('缺词回落中文原文', () {
      L10n.apply('en');
      expect(tr('这不是一个已收录的词条'), '这不是一个已收录的词条');
    });

    test('词典覆盖关键模块且两种语言均非空', () {
      // 英文 / 繁体词条规模应覆盖全部界面；缺词虽会回落，但不应退化为少量词条。
      expect(AppStrings.enCount, greaterThan(800));
      expect(AppStrings.twCount, greaterThan(800));

      const critical = <String>[
        '首页',
        '记录',
        '日历',
        '洞察',
        '关怀',
        '设置',
        '语言',
        '保存',
        '取消',
        '删除',
        '经期',
        '排卵日',
        '易孕期',
        '乳房胀痛',
        '本地备份与恢复',
        'WebDAV 云同步',
        '隐私说明',
        '关于',
        '通知',
        '备份',
        '上传',
        '下载',
      ];
      L10n.apply('en');
      for (final key in critical) {
        expect(tr(key), isNot(key), reason: '英文词典缺少关键 UI 词条：$key');
      }
      L10n.apply('zh_TW');
      // 繁体只校验与简体写法确实不同的词；「洞察」「排卵日」等本身同形，
      // 取词返回原文是正确的。
      const criticalTw = <String>[
        '首页',
        '记录',
        '日历',
        '关怀',
        '设置',
        '语言',
        '保存',
        '删除',
        '隐私说明',
        '备份',
        '上传',
        '下载',
      ];
      for (final key in criticalTw) {
        expect(tr(key), isNot(key), reason: '繁体词典缺少关键 UI 词条：$key');
      }
    });
  });

  group('设置持久化', () {
    test('默认简体中文；未知值原样保留，解析时按跟随系统处理', () {
      expect(CycleSettings().language, 'zh');
      expect(
        CycleSettings.fromJson(<String, dynamic>{'language': 'en'}).language,
        'en',
      );
      // 未知值不丢弃，解析层会走「跟随系统」分支。
      expect(
        CycleSettings.fromJson(<String, dynamic>{'language': 'fr'}).language,
        'fr',
      );
    });

    test('toJson / fromJson 保留语言', () {
      final settings = CycleSettings()..language = 'zh_TW';
      final restored = CycleSettings.fromJson(settings.toJson());
      expect(restored.language, 'zh_TW');
    });
  });
}
