import 'package:flutter/material.dart';
import '../l10n/l10n.dart';
import '../theme/app_theme.dart';
import '../utils/ai_payload_builder.dart';

/// 联网授权 + 发送内容预览弹窗。
///
/// 展示「本次将发送的数据」与授权说明，二次确认后才允许发送；取消则回本地。
/// 未确认绝不发送任何网络请求。
class AiConsentSheet extends StatelessWidget {
  final AiPayload payload;

  /// 返回 true = 确认发送，false = 取消（回本地）。
  static Future<bool> show({
    required BuildContext context,
    required AiPayload payload,
  }) async {
    final result = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (_) => AiConsentSheet(payload: payload),
    );
    return result ?? false;
  }

  const AiConsentSheet({super.key, required this.payload});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final preview = AiPayloadBuilder.preview(payload);
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 20, 24, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.of(context).borderSubtle,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                Icon(Icons.privacy_tip_outlined, color: scheme.primary),
                const SizedBox(width: 10),
                Text(
                  tr('授权联网前，请确认本次发送的数据'),
                  style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              tr(
                '只有在你点击「确认发送」后，以下脱敏聚合数据才会发往你设置的服务商。'
                '不包含具体日期、备注、精确体重、自定义标签原文，也不包含 PIN、'
                '密码或 API Key。API Key 仅作为请求头发往你指定的服务商。',
              ),
              style: const TextStyle(fontSize: 12.5, height: 1.6),
            ),
            const SizedBox(height: 16),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Theme.of(context).cardColor,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: AppColors.of(context).borderSubtle),
              ),
              child: Text(
                preview,
                style: const TextStyle(fontSize: 12.5, height: 1.65),
              ),
            ),
            const SizedBox(height: 18),
            Text(
              tr('AI 生成，仅供参考；如有不适请咨询医生。'),
              style: TextStyle(
                fontSize: 11,
                color: AppColors.of(context).textSecondary,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.of(context).pop(false),
                    child: Text(tr('取消，仅本地')),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton(
                    onPressed: () => Navigator.of(context).pop(true),
                    child: Text(tr('确认发送')),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
