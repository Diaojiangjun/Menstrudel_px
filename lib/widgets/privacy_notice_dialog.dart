import 'dart:async';

import 'package:flutter/material.dart';

import '../l10n/l10n.dart';

/// 隐私说明弹窗正文（首次进入主界面时展示一次）。
const String kPrivacyNoticeText =
    '知序 的所有经期与健康数据仅存储在你本机设备上，不会上传到任何服务器。'
    'AI 顾问默认本地运行；只有你主动授权后才会联网，且发送前可预览、授权可随时撤销。'
    '你可以随时在「设置 → 隐私说明」中查看，并自行导出或删除数据。';

/// 展示「隐私说明」弹窗。
///
/// 交互约定（修复真机 P3-8：单击「我已知晓」无响应）：
/// 1. **先关闭弹窗，再后台持久化**——保存链路异常或延迟都不会让弹窗卡住；
/// 2. 持久化失败只写日志，不向 UI 抛异常，用户不会看到「点了没反应」；
/// 3. 关闭动作一律使用 dialog 自己的 [BuildContext]，不复用外层页面的 context，
///    避免「靠外层 context 关当前路由」在重建/延迟时失效。
///
/// [onAccepted] 负责把「已知晓」写入本地设置（由调用方决定持久化细节）。
Future<void> showPrivacyNoticeDialog(
  BuildContext context, {
  required Future<void> Function() onAccepted,
}) {
  return showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (dialogContext) => AlertDialog(
      title: Text(tr('隐私说明')),
      content: Text(tr(kPrivacyNoticeText)),
      actions: [
        TextButton(
          onPressed: () => acknowledgePrivacyNotice(
            dialogContext,
            onAccepted: onAccepted,
          ),
          child: Text(tr('我已知晓')),
        ),
      ],
    ),
  );
}

/// 处理「我已知晓」：立即关闭弹窗，随后异步保存。
///
/// 抽成独立函数便于单元测试直接覆盖「单击一次必然关闭」的语义。
void acknowledgePrivacyNotice(
  BuildContext dialogContext, {
  required Future<void> Function() onAccepted,
}) {
  Navigator.of(dialogContext).pop();
  unawaited(_persistAccepted(onAccepted));
}

Future<void> _persistAccepted(Future<void> Function() onAccepted) async {
  try {
    await onAccepted();
  } catch (error) {
    // 只记录原因：弹窗已经关闭，用户不需要被存储异常二次打扰。
    debugPrint('保存隐私确认状态失败（不影响弹窗关闭）: $error');
  }
}
