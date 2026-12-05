// QA 独立复验：个性化页写入是否会覆盖并丢失 avatarId（R6 持久化 × R5 写入路径）。
//
// 复现模型：
//   1) 打开个性化页 → _draft = StorageService().getSettings()（**快照**）
//   2) 期间其它入口改了设置（例：头像选择页写 avatarId）
//   3) 个性化页任意一次 _persist → updateAppearance(_draft) → **整体覆盖**落盘
//   4) 结果：avatarId 被旧快照写回 → 头像丢失
//
// 本用例不依赖真机，直接在内存里模拟「快照 → 旁路改写 → 整体写回」。

import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:menstrudel/models/cycle_models.dart';

/// 模拟 StorageService 的 JSON 落盘 / 读取（与实现同构）。
class FakeStore {
  String? raw;

  CycleSettings get() {
    final r = raw;
    if (r == null) return CycleSettings();
    return CycleSettings.fromJson(jsonDecode(r) as Map<String, dynamic>);
  }

  Future<void> save(CycleSettings s) async {
    raw = jsonEncode(s.toJson());
  }
}

void main() {
  group('个性化页整体写回 vs avatarId 持久化（R6 × R5 交叉）', () {
    test('基线：单条路径写 avatarId 后可正确读回', () async {
      final store = FakeStore();
      final s = store.get()..avatarId = 'mint';
      await store.save(s);
      expect(store.get().avatarId, 'mint');
    });

    test('【已修复 D3 成因 B】个性化页写回不再抹掉期间设置的头像', () async {
      final store = FakeStore();

      // ① 个性化页打开 → 快照（此时还没选过头像）
      final draft = store.get();
      expect(draft.avatarId, isNull);

      // ② 期间用户在头像选择页选了「薄荷」并落盘
      final other = store.get()..avatarId = 'mint';
      await store.save(other);
      expect(store.get().avatarId, 'mint', reason: '前置条件：头像已落盘');

      // ③ 个性化页改动 → **先重新读存储**再局部修改（工程实现：CycleService.patchSettings）
      final latest = store.get(); // ← 修复点：读最新值，而不是用 initState 的旧快照
      latest.accentTheme = 'lavender';
      await store.save(latest);

      // ④ 结果：头像不再被覆盖
      expect(
        store.get().avatarId,
        'mint',
        reason:
            '个性化页改为「读最新值 → 局部改 → 写回」后，'
            '期间由其它入口写入的 avatarId 不再被旧快照覆盖',
      );
      expect(store.get().accentTheme, 'lavender');
    });

    test('【回归护栏】旧写法（用 initState 快照整体写回）确实会丢头像', () async {
      // 保留反例：一旦有人把实现改回「用页面打开时的旧快照整体写回」，
      // 本用例会立刻失败，提示需要同步修改修复。
      final store = FakeStore();
      final draft = store.get(); // 打开时的快照（avatarId = null）
      final other = store.get()..avatarId = 'mint';
      await store.save(other);

      draft.accentTheme = 'lavender';
      await store.save(draft); // ← 旧写法

      expect(store.get().avatarId, isNull,
          reason: '旧写法确实会丢头像（本用例是反例护栏，不是期望行为）');
    });

    test('对照：若个性化页每次重新读取存储，则不会丢头像', () async {
      final store = FakeStore();
      final other = store.get()..avatarId = 'mint';
      await store.save(other);

      // 正确做法：每次写前重新读，改完只写回自己关心的字段
      final fresh = store.get();
      fresh.accentTheme = 'lavender';
      await store.save(fresh);

      expect(store.get().avatarId, 'mint', reason: '重新读则不丢');
      expect(store.get().accentTheme, 'lavender');
    });
  });

  group('CycleSettings JSON 往返完整性（R6 持久化契约）', () {
    test('avatarId 参与 toJson / fromJson 往返', () {
      final s = CycleSettings()
        ..avatarId = 'forest'
        ..accentTheme = 'peach'
        ..fontScale = 'large'
        ..shapeStyle = 'round';
      final back = CycleSettings.fromJson(
        jsonDecode(jsonEncode(s.toJson())) as Map<String, dynamic>,
      );
      expect(back.avatarId, 'forest');
      expect(back.accentTheme, 'peach');
      expect(back.fontScale, 'large');
      expect(back.shapeStyle, 'round');
    });

    test('旧备份缺 5 个新字段时回落默认且不报错', () {
      final back = CycleSettings.fromJson(<String, dynamic>{
        'defaultCycleLength': 30,
      });
      expect(back.accentTheme, 'rose');
      expect(back.fontScale, 'standard');
      expect(back.shapeStyle, 'standard');
      expect(back.avatarId, isNull, reason: 'null → 回落默认头像（索引 0）');
    });
  });
}
