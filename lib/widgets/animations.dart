import 'package:flutter/material.dart';

/// 全 App 统一动效。
///
/// 所有组件都通过 [MediaQuery.disableAnimationsOf] 尊重系统「减少动态效果」：
/// 开启后动效降级为瞬时切换，不阻塞交互、不引起列表抖动。
class AppAnimations {
  AppAnimations._();

  /// 卡片进入：淡入 + 轻微上移（PRD M2，600ms）。
  static const Duration cardDuration = Duration(milliseconds: 600);

  /// Tab 切换：淡入 + 轻微位移（PRD M1，200–250ms）。
  static const Duration tabDuration = Duration(milliseconds: 220);

  /// AI 回答呈现（PRD M3，~300ms）。
  static const Duration answerDuration = Duration(milliseconds: 300);

  /// 卡片进入动效。
  ///
  /// 用法：`AppAnimations.entrance(child: Card(...), index: i)`。
  /// [offsetPx] 为起始的下移像素，默认 12px。
  static Widget entrance({
    required Widget child,
    Duration duration = cardDuration,
    double offsetPx = 12,
    int index = 0,
  }) {
    return _Entrance(
      duration: duration,
      offsetPx: offsetPx,
      index: index,
      child: child,
    );
  }

  /// Tab 切换动效：按 [tabKey] 变化触发淡入。
  ///
  /// 用法：`AppAnimations.wrapTab(child: pages[index], tabKey: index)`。
  static Widget wrapTab({
    required Widget child,
    required Object tabKey,
    Duration duration = tabDuration,
  }) {
    return _TabSwitcher(tabKey: tabKey, duration: duration, child: child);
  }
}

/// 轻量按压反馈：按下时整体轻微缩小，松开回弹。
///
/// 用于**自绘卡片 / 入口**：这些容器有自己的不透明底色，Material 水波纹会被
/// 底色盖住，按下时几乎没有反馈。缩放反馈在任何底色上都可见。
///
/// 尊重系统「减少动态效果」：开启后不做缩放，仅保留点击。
class AppPressable extends StatefulWidget {
  /// 子内容。
  final Widget child;

  /// 点击回调。
  final VoidCallback? onTap;

  /// 按下时的缩放比例。
  final double pressedScale;

  const AppPressable({
    super.key,
    required this.child,
    this.onTap,
    this.pressedScale = 0.97,
  });

  @override
  State<AppPressable> createState() => _AppPressableState();
}

class _AppPressableState extends State<AppPressable> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (_pressed == value) return;
    setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final reduced = MediaQuery.disableAnimationsOf(context);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: widget.onTap,
      onTapDown: (_) => _setPressed(true),
      onTapUp: (_) => _setPressed(false),
      onTapCancel: () => _setPressed(false),
      child: AnimatedScale(
        scale: _pressed && !reduced ? widget.pressedScale : 1,
        duration: reduced
            ? Duration.zero
            : const Duration(milliseconds: 110),
        curve: Curves.easeOut,
        child: widget.child,
      ),
    );
  }
}

/// 淡入 + 上移；开启减少动态时直接返回原 child。
class _Entrance extends StatelessWidget {
  final Widget child;
  final Duration duration;
  final double offsetPx;
  final int index;

  const _Entrance({
    required this.child,
    required this.duration,
    required this.offsetPx,
    required this.index,
  });

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    // index 仅用于让同批卡片的 delay 有细微差异，避免整齐划一的机械感；
    // 上限 120ms，保证首屏反馈依然灵敏。
    final delay = Duration(milliseconds: (index.clamp(0, 6) * 20));
    return TweenAnimationBuilder<double>(
      key: ValueKey<int>(index),
      tween: Tween<double>(begin: 0, end: 1),
      duration: duration + delay,
      curve: Curves.easeOutCubic,
      builder: (context, value, child) {
        return Opacity(
          opacity: value,
          child: Transform.translate(
            offset: Offset(0, offsetPx * (1 - value)),
            child: child,
          ),
        );
      },
      child: child,
    );
  }
}

/// 尊重减少动态的 AnimatedSwitcher。
class _TabSwitcher extends StatelessWidget {
  final Widget child;
  final Object tabKey;
  final Duration duration;

  const _TabSwitcher({
    required this.child,
    required this.tabKey,
    required this.duration,
  });

  @override
  Widget build(BuildContext context) {
    final reduced = MediaQuery.disableAnimationsOf(context);
    return AnimatedSwitcher(
      duration: reduced ? Duration.zero : duration,
      switchInCurve: Curves.easeOut,
      switchOutCurve: Curves.easeIn,
      transitionBuilder: (widget, animation) => FadeTransition(
        opacity: animation,
        child: widget,
      ),
      child: KeyedSubtree(key: ValueKey<Object>(tabKey), child: child),
    );
  }
}
