import 'package:flutter/material.dart';

import '../theme/design_tokens.dart';

/// 二级页统一限宽容器：内容最大宽度为 [AppLayout.readingMaxWidth] 并水平居中。
///
/// 手机宽度不足 720dp 时不会产生任何视觉变化；平板横屏下避免表单 / 列表
/// 横跨整屏。用于 push 出来的二级页面（设置子页、AI、科普、个性化等）。
class ContentFrame extends StatelessWidget {
  /// 限宽后的页面内容。
  final Widget child;

  const ContentFrame({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: AppLayout.readingMaxWidth),
        child: child,
      ),
    );
  }
}
