import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:open_filex/open_filex.dart';

import '../l10n/l10n.dart';
import '../models/cycle_models.dart';
import '../services/ai_service.dart';
import '../services/auth_service.dart';
import '../services/cycle_service.dart';
import '../services/export_service.dart';
import '../services/report_service.dart';
import '../services/notification_service.dart';
import '../services/storage_service.dart';
import '../theme/app_theme.dart';
import '../theme/design_tokens.dart';
import '../utils/app_mode_copy.dart';
import '../utils/constants.dart';
import '../widgets/default_avatars.dart';
import '../widgets/settings_card.dart';
import 'about_screen.dart';
import 'ai_endpoint_screen.dart';
import 'avatar_picker_screen.dart';
import 'onboarding_screen.dart';
import 'personalization_screen.dart';
import 'privacy_screen.dart';
import 'webdav_screen.dart';

/// 设置 / 「我的」页。
///
/// 本页所有卡片统一使用 [SettingsCard] / [SettingsTileList]：
/// 标题左边缘统一 x = 18 + 36 + 16 = **70**（像素级一致）。
class SettingsScreen extends StatefulWidget {
  /// 作为独立页面被推入时显示返回按钮。
  final bool showBackButton;

  const SettingsScreen({super.key, this.showBackButton = false});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _storage = StorageService();

  /// 报告导出时间范围（近 3 周期 / 近 6 个月 / 全部）。
  ReportRange _reportRange = ReportRange.all;

  /// 当前设备是否支持并已录入生物识别；null 表示尚未检测完成。
  bool? _biometricSupported;

  @override
  void initState() {
    super.initState();
    AIService.instance.init();
    AuthService().isBiometricAvailable().then((value) {
      if (mounted) setState(() => _biometricSupported = value);
    });
  }

  Future<void> _saveSettings(CycleSettings s) async {
    await CycleService.instance.updateSettings(s);
    if (mounted) setState(() {});
  }

  /// 关闭数字密码后立即刷新 UI。
  ///
  /// `AuthService.disableLock()` 只写存储，不经过 `CycleService.updateSettings()`，
  /// 因此不会触发任何通知；若本页停留在异步间隙前的旧快照上，就会出现
  /// 「提示已关闭，但列表仍显示已开启 / 关闭行还在」。这里显式补一次广播，
  /// 再重建本页，保证当场生效、无需二次进入。
  ///
  /// 广播安全性：关闭后 `needsLock` 为 false，`ZhixuApp` 的 home 仍是 MainShell
  /// （同类型 widget，state 保留），不会把用户弹到别的页面。
  void _refreshAfterPinDisabled() {
    CycleService.instance.notifySettingsChanged();
    if (mounted) setState(() {});
  }

  /// 开启提醒时请求通知权限；被拒绝时给出可操作提示。
  Future<bool> _ensureNotificationPermission() async {
    final granted = await NotificationService.instance.requestPermission();
    if (!mounted) return granted;
    if (!granted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(tr('通知权限未开启，请在系统设置中允许通知'))));
    }
    return granted;
  }

  /// 开启提醒前检查权限；拒绝时回滚开关并提示。
  Future<bool> _confirmEnable(bool value) async {
    if (!value) return true;
    final granted = await _ensureNotificationPermission();
    if (!mounted) return false;
    if (!granted) setState(() {});
    return granted;
  }

  @override
  Widget build(BuildContext context) {
    // 订阅 CycleService：头像 / 个性化等任何设置变更都即时刷新本页，
    // 不依赖 Navigator.pop 回调。
    return ListenableBuilder(
      listenable: CycleService.instance,
      builder: (context, _) {
        final settings = _storage.getSettings();
        return Scaffold(
          backgroundColor: Theme.of(context).scaffoldBackgroundColor,
          body: SafeArea(
            child: SingleChildScrollView(
              // 留白放在滚动内容末尾：首屏不留空白带，滚到底时最后一行避开悬浮球。
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.pageH,
                AppSpacing.pageTop,
                AppSpacing.pageH,
                AppSpacing.pageBottom + kFabBottomClearance,
              ),
              child: Align(
                alignment: Alignment.topCenter,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    maxWidth: AppLayout.readingMaxWidth,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      _buildPageTitle(),
                      const SizedBox(height: AppSpacing.cardGap),
                      _buildProfileCard(settings),
                      const SizedBox(height: AppSpacing.cardGap),
                      _buildThemeCard(settings),
                      const SizedBox(height: AppSpacing.cardGap),
                      _buildLanguageCard(settings),
                      const SizedBox(height: AppSpacing.cardGap),
                      _buildModeCard(settings),
                      const SizedBox(height: AppSpacing.cardGap),
                      _buildPersonalizationEntry(settings),
                      const SizedBox(height: AppSpacing.cardGap),
                      _buildAiCard(settings),
                      const SizedBox(height: AppSpacing.cardGap),
                      _buildReminderCard(settings),
                      const SizedBox(height: AppSpacing.cardGap),
                      _buildMedicationCard(settings),
                      const SizedBox(height: AppSpacing.cardGap),
                      _buildSettingsGroup(<SettingsTile>[
                        SettingsTile(
                          icon: Icons.pin_outlined,
                          iconColor: AppColors.periwinkle,
                          bgColor: AppColors.of(context).periwinkleSoft,
                          title: tr('数字密码'),
                          subtitle: settings.hasPin
                              ? tr('已开启，用于解锁知序')
                              : tr('未设置'),
                          trailing: TextButton(
                            onPressed: _setPin,
                            child: Text(
                              settings.hasPin ? tr('修改') : tr('设置'),
                              style: TextStyle(
                                color: AppColors.of(context).rosePrimary,
                              ),
                            ),
                          ),
                        ),
                        if (settings.hasPin)
                          SettingsTile(
                            icon: Icons.fingerprint,
                            iconColor: AppColors.of(context).roseAccent,
                            bgColor: AppColors.of(context).roseSoft,
                            title: tr('生物识别解锁'),
                            subtitle: settings.biometricLockEnabled
                                ? tr('已开启，可用指纹 / 面容快速解锁')
                                : (_biometricSupported == false
                                      ? tr('当前设备不支持或未录入')
                                      : tr('与数字密码配合使用，密码始终可兜底')),
                            trailing: Switch(
                              value: settings.biometricLockEnabled,
                              onChanged: _biometricSupported == false
                                  ? null
                                  : (v) => _toggleBiometric(settings, v),
                            ),
                          ),
                        if (settings.hasPin)
                          SettingsTile(
                            icon: Icons.lock_open_outlined,
                            iconColor: AppColors.of(context).roseAccent,
                            bgColor: AppColors.of(context).roseSoft,
                            title: tr('关闭数字密码'),
                            subtitle: tr('关闭后启动不再验证'),
                            trailing: Icon(
                              Icons.chevron_right,
                              color: AppColors.of(context).textTertiary,
                              size: AppIconSize.lg,
                            ),
                            onTap: _disablePin,
                          ),
                      ]),
                      const SizedBox(height: AppSpacing.cardGap),
                      _buildSettingsGroup(<SettingsTile>[
                        SettingsTile(
                          icon: Icons.loop_outlined,
                          iconColor: AppColors.of(context).rosePrimary,
                          bgColor: AppColors.of(context).roseSoft,
                          title: tr('平均周期长度'),
                          subtitle: tr('{n} 天', {
                            'n': settings.defaultCycleLength,
                          }),
                          trailing: Icon(
                            Icons.chevron_right,
                            color: AppColors.of(context).textTertiary,
                            size: AppIconSize.lg,
                          ),
                          onTap: () => _editInt(
                            title: tr('平均周期长度'),
                            current: settings.defaultCycleLength,
                            min: 21,
                            max: 35,
                            onSave: (v) {
                              settings.defaultCycleLength = v;
                              _saveSettings(settings);
                            },
                          ),
                        ),
                        SettingsTile(
                          icon: Icons.water_drop_outlined,
                          iconColor: AppColors.periwinkle,
                          bgColor: AppColors.of(context).periwinkleSoft,
                          title: tr('平均经期长度'),
                          subtitle: tr('{n} 天', {
                            'n': settings.defaultPeriodLength,
                          }),
                          trailing: Icon(
                            Icons.chevron_right,
                            color: AppColors.of(context).textTertiary,
                            size: AppIconSize.lg,
                          ),
                          onTap: () => _editInt(
                            title: tr('平均经期长度'),
                            current: settings.defaultPeriodLength,
                            min: 3,
                            max: 8,
                            onSave: (v) {
                              settings.defaultPeriodLength = v;
                              _saveSettings(settings);
                            },
                          ),
                        ),
                        SettingsTile(
                          icon: Icons.height_outlined,
                          iconColor: AppColors.sage,
                          bgColor: AppColors.softBackground(
                            context,
                            const Color(0xFFEFF7F2),
                          ),
                          title: tr('身高'),
                          subtitle: settings.heightCm == null
                              ? tr('未设置（用于 BMI）')
                              : '${settings.heightCm!.round()} cm',
                          trailing: Icon(
                            Icons.chevron_right,
                            color: AppColors.of(context).textTertiary,
                            size: AppIconSize.lg,
                          ),
                          onTap: _editHeight,
                        ),
                      ]),
                      const SizedBox(height: AppSpacing.cardGap),
                      _buildPhaseLegend(),
                      const SizedBox(height: AppSpacing.cardGap),
                      _buildReportRangeCard(),
                      const SizedBox(height: AppSpacing.cardGap),
                      _buildSettingsGroup(<SettingsTile>[
                        SettingsTile(
                          icon: Icons.cloud_sync_outlined,
                          iconColor: AppColors.lavender,
                          bgColor: AppColors.softBackground(
                            context,
                            const Color(0xFFF5F1F8),
                          ),
                          title: tr('WebDAV 云同步'),
                          subtitle: settings.webdavUrl.isEmpty
                              ? tr('未配置 · 手动上传加密备份')
                              : settings.webdavLastSyncEpochMs == null
                              ? tr('已配置 · 尚未同步')
                              : tr('上次同步：{time}', {
                                  'time': _formatSyncTime(
                                    settings.webdavLastSyncEpochMs!,
                                  ),
                                }),
                          trailing: Icon(
                            Icons.chevron_right,
                            color: AppColors.of(context).textTertiary,
                            size: AppIconSize.lg,
                          ),
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const WebDavScreen(),
                            ),
                          ),
                        ),
                        SettingsTile(
                          icon: Icons.backup_outlined,
                          iconColor: AppColors.lavender,
                          bgColor: AppColors.softBackground(
                            context,
                            const Color(0xFFF5F1F8),
                          ),
                          title: tr('本地备份与恢复'),
                          subtitle: tr('导出到本机或导入'),
                          trailing: Icon(
                            Icons.chevron_right,
                            color: AppColors.of(context).textTertiary,
                            size: AppIconSize.lg,
                          ),
                          onTap: _openBackupDialog,
                        ),
                        SettingsTile(
                          icon: Icons.download_outlined,
                          iconColor: AppColors.sage,
                          bgColor: AppColors.softBackground(
                            context,
                            const Color(0xFFEFF7F2),
                          ),
                          title: tr('导出数据'),
                          subtitle: tr('CSV 文件'),
                          trailing: Icon(
                            Icons.chevron_right,
                            color: AppColors.of(context).textTertiary,
                            size: AppIconSize.lg,
                          ),
                          onTap: _exportData,
                        ),
                        SettingsTile(
                          icon: Icons.picture_as_pdf_outlined,
                          iconColor: AppColors.of(context).roseAccent,
                          bgColor: AppColors.of(context).roseSoft,
                          title: tr('导出周期报告'),
                          subtitle: tr('生成 PDF（恒浅色，不含凭据），可分享给医生'),
                          trailing: Icon(
                            Icons.chevron_right,
                            color: AppColors.of(context).textTertiary,
                            size: AppIconSize.lg,
                          ),
                          onTap: _exportPdf,
                        ),
                        SettingsTile(
                          icon: Icons.ios_share_outlined,
                          iconColor: AppColors.sage,
                          bgColor: AppColors.softBackground(
                            context,
                            const Color(0xFFEFF7F2),
                          ),
                          title: tr('分享周期报告'),
                          subtitle: tr('调起系统分享，无分享目标时回退路径'),
                          trailing: Icon(
                            Icons.chevron_right,
                            color: AppColors.of(context).textTertiary,
                            size: AppIconSize.lg,
                          ),
                          onTap: _sharePdf,
                        ),
                        SettingsTile(
                          icon: Icons.delete_forever_outlined,
                          iconColor: AppColors.of(context).roseAccent,
                          bgColor: AppColors.of(context).roseSoft,
                          title: tr('清空全部数据'),
                          subtitle: tr('删除记录与设置，不可恢复'),
                          trailing: Icon(
                            Icons.chevron_right,
                            color: AppColors.of(context).textTertiary,
                            size: AppIconSize.lg,
                          ),
                          onTap: _clearAllData,
                        ),
                      ]),
                      const SizedBox(height: AppSpacing.cardGap),
                      _buildSettingsGroup(<SettingsTile>[
                        SettingsTile(
                          icon: Icons.restart_alt_outlined,
                          iconColor: AppColors.of(context).textSecondary,
                          bgColor: AppColors.of(context).bgCard,
                          title: tr('重新设置引导'),
                          subtitle: tr('重新填写周期习惯'),
                          trailing: Icon(
                            Icons.chevron_right,
                            color: AppColors.of(context).textTertiary,
                            size: AppIconSize.lg,
                          ),
                          onTap: _reOnboard,
                        ),
                        SettingsTile(
                          icon: Icons.privacy_tip_outlined,
                          iconColor: AppColors.of(context).rosePrimary,
                          bgColor: AppColors.of(context).roseSoft,
                          title: tr('隐私说明'),
                          subtitle: tr('数据仅存储在本地'),
                          trailing: Icon(
                            Icons.chevron_right,
                            color: AppColors.of(context).textTertiary,
                            size: AppIconSize.lg,
                          ),
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const PrivacyScreen(),
                            ),
                          ),
                        ),
                        SettingsTile(
                          icon: Icons.info_outline,
                          iconColor: AppColors.of(context).textSecondary,
                          bgColor: AppColors.of(context).bgCard,
                          title: tr('关于 知序'),
                          subtitle: tr('版本 1.0.1'),
                          trailing: Icon(
                            Icons.chevron_right,
                            color: AppColors.of(context).textTertiary,
                            size: AppIconSize.lg,
                          ),
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const AboutScreen(),
                            ),
                          ),
                        ),
                      ]),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  /// 页面标题行。
  Widget _buildPageTitle() {
    final palette = AppColors.of(context);
    return Row(
      children: <Widget>[
        if (widget.showBackButton) ...<Widget>[
          IconButton(
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
            icon: Icon(
              Icons.arrow_back_ios_new,
              size: AppIconSize.md,
              color: palette.textPrimary,
            ),
            onPressed: () => Navigator.of(context).maybePop(),
          ),
          const SizedBox(width: AppSpacing.sp6),
        ],
        Text(
          tr('设置'),
          style: TextStyle(
            fontSize: AppTypography.display,
            fontWeight: FontWeight.w600,
            color: palette.textPrimary,
            letterSpacing: -0.3,
          ),
        ),
      ],
    );
  }

  /// 资料卡：**双热区**——头像 → 头像选择页；文字 → 修改昵称。
  Widget _buildProfileCard(CycleSettings settings) {
    final palette = AppColors.of(context);
    final name = (settings.username?.isEmpty ?? true)
        ? tr('你')
        : settings.username!;
    final avatar = AvatarCatalog.resolve(settings.avatarId);

    return Material(
      color: palette.bgCard,
      borderRadius: AppRadius.circular(context, AppRadiusToken.xl),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.cardPad),
        child: Row(
          children: <Widget>[
            // 热区①：头像 → 头像选择页。
            Semantics(
              label: tr('选择头像'),
              button: true,
              child: InkWell(
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const AvatarPickerScreen()),
                ),
                borderRadius: BorderRadius.circular(
                  AppRadius.of(context, AppRadiusToken.pill),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.sp4),
                  child: DefaultAvatarView(
                    spec: avatar,
                    size: AppHitArea.avatarTap,
                  ),
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.sp12),
            // 热区②：文字 → 修改昵称。
            Expanded(
              child: Semantics(
                label: tr('修改昵称'),
                button: true,
                child: InkWell(
                  onTap: _editName,
                  borderRadius: BorderRadius.circular(
                    AppRadius.of(context, AppRadiusToken.sm),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: AppSpacing.sp4,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Text(
                          name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: AppTypography.h2,
                            fontWeight: FontWeight.w600,
                            color: palette.textPrimary,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.titleGap),
                        Text(
                          tr('已记录 {n} 天 · 点击修改昵称', {
                            'n': CycleService.instance.validLogs.length,
                          }),
                          style: TextStyle(
                            fontSize: AppTypography.caption,
                            color: palette.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            Icon(
              Icons.chevron_right,
              color: palette.textTertiary,
              size: AppIconSize.lg,
            ),
          ],
        ),
      ),
    );
  }

  /// 「个性化」入口的动态副标题摘要。
  static String _personalizationSummary(CycleSettings settings) =>
      PersonalizationScreen.summaryOf(settings);

  /// 语言卡：显示当前语言，点击选择。
  Widget _buildLanguageCard(CycleSettings settings) {
    final palette = AppColors.of(context);
    return SettingsCard(
      leading: _iconBlock(
        Icons.translate,
        AppColors.periwinkle,
        palette.periwinkleSoft,
      ),
      title: tr('语言'),
      subtitle: _languageLabel(settings.language),
      trailing: Icon(
        Icons.chevron_right,
        color: palette.textTertiary,
        size: AppIconSize.lg,
      ),
      onTap: _pickLanguage,
    );
  }

  /// 语言展示名：语言名用其本身书写，跟随系统才翻译。
  String _languageLabel(String value) {
    switch (value) {
      case 'zh':
        return '简体中文';
      case 'zh_TW':
        return '繁體中文';
      case 'en':
        return 'English';
      default:
        return tr('跟随系统');
    }
  }

  /// 选择界面语言：写入设置后立即重建（MaterialApp 的 locale 随之切换）。
  Future<void> _pickLanguage() async {
    final current = _storage.getSettings().language;
    final palette = AppColors.of(context);
    final selected = await showDialog<String>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: Text(tr('语言')),
        children: <Widget>[
          for (final (value, label) in <(String, String)>[
            ('system', tr('跟随系统')),
            ('zh', '简体中文'),
            ('zh_TW', '繁體中文'),
            ('en', 'English'),
          ])
            ListTile(
              title: Text(label),
              trailing: value == current
                  ? Icon(Icons.check, color: palette.rosePrimary)
                  : null,
              onTap: () => Navigator.pop(ctx, value),
            ),
        ],
      ),
    );
    if (selected == null || selected == current || !mounted) return;
    final settings = _storage.getSettings();
    settings.language = selected;
    L10n.apply(settings.language);
    await CycleService.instance.updateSettings(settings);
    if (mounted) setState(() {});
  }

  /// 外观主题卡（明暗三选）。
  Widget _buildThemeCard(CycleSettings settings) {
    final palette = AppColors.of(context);
    const options = <(String, String, IconData)>[
      // 窄屏 + 图标 + 选中对勾会挤到换行，统一用两字文案并隐藏对勾。
      ('system', '系统', Icons.brightness_auto_outlined),
      ('light', '浅色', Icons.light_mode_outlined),
      ('dark', '深色', Icons.dark_mode_outlined),
    ];
    return SettingsCard(
      leading: _iconBlock(
        Icons.palette_outlined,
        palette.rosePrimary,
        palette.roseSoft,
      ),
      title: tr('外观主题'),
      subtitle: tr('决定明暗；与个性化正交，可任意组合'),
      children: <Widget>[
        SegmentedButton<String>(
          segments: <ButtonSegment<String>>[
            for (final (value, label, icon) in options)
              ButtonSegment<String>(
                value: value,
                label: Text(tr(label)),
                icon: Icon(icon, size: AppIconSize.sm),
              ),
          ],
          showSelectedIcon: false,
          selected: <String>{settings.themeMode},
          onSelectionChanged: (selected) {
            CycleService.instance.setThemeMode(selected.first);
            setState(() {});
          },
        ),
      ],
    );
  }

  /// 使用模式卡：普通 / 备孕 / 避孕。
  ///
  /// 只影响展示视角，不隐藏历史数据；避孕模式强制展示免责声明。
  Widget _buildModeCard(CycleSettings settings) {
    final palette = AppColors.of(context);
    final mode = AppMode.parse(settings.appMode);
    return SettingsCard(
      leading: _iconBlock(
        mode == AppMode.tryingToConceive
            ? Icons.favorite_outline
            : (mode == AppMode.avoidingPregnancy
                  ? Icons.shield_outlined
                  : Icons.self_improvement_outlined),
        palette.rosePrimary,
        palette.roseSoft,
      ),
      title: tr('使用模式'),
      subtitle: tr(mode.description),
      children: <Widget>[
        SegmentedButton<String>(
          segments: <ButtonSegment<String>>[
            ButtonSegment<String>(value: 'normal', label: Text(tr('普通'))),
            ButtonSegment<String>(
              value: 'tryingToConceive',
              label: Text(tr('备孕')),
            ),
            ButtonSegment<String>(
              value: 'avoidingPregnancy',
              label: Text(tr('避孕')),
            ),
          ],
          showSelectedIcon: false,
          selected: <String>{mode.name},
          onSelectionChanged: (selected) {
            settings.appMode = selected.first;
            _saveSettings(settings);
          },
        ),
        if (mode == AppMode.tryingToConceive)
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.sp12),
            child: Text(
              tr(tryingModeTip),
              style: TextStyle(
                fontSize: AppTypography.caption,
                color: palette.textSecondary,
                height: 1.35,
              ),
            ),
          ),
        if (mode == AppMode.avoidingPregnancy)
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.sp12),
            child: Container(
              padding: const EdgeInsets.all(AppSpacing.sp12),
              decoration: BoxDecoration(
                color: palette.amber.withValues(alpha: 0.14),
                borderRadius: AppRadius.circular(context, AppRadiusToken.md),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Icon(
                    Icons.info_outline,
                    size: AppIconSize.md,
                    color: palette.amber,
                  ),
                  const SizedBox(width: AppSpacing.sp8),
                  Expanded(
                    child: Text(
                      tr(avoidingModeDisclaimer),
                      style: TextStyle(
                        fontSize: AppTypography.caption,
                        color: palette.textPrimary,
                        height: 1.35,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  /// 「个性化」入口（独立条目卡，副标题为动态摘要）。
  Widget _buildPersonalizationEntry(CycleSettings settings) {
    final palette = AppColors.of(context);
    return SettingsTileList(
      tiles: <SettingsTile>[
        SettingsTile(
          icon: Icons.tune_rounded,
          iconColor: palette.rosePrimary,
          bgColor: palette.roseSoft,
          title: tr('个性化'),
          subtitle: _personalizationSummary(settings),
          trailing: Icon(
            Icons.chevron_right,
            color: palette.textTertiary,
            size: AppIconSize.lg,
          ),
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const PersonalizationScreen()),
          ),
        ),
      ],
    );
  }

  /// AI 卡：只保留状态摘要 + 「进入 AI 接口配置 →」（撤销入口收敛到新页）。
  ///
  /// 状态文案统一取 [AIService.statusText]，并订阅 AIService 的广播：
  /// 冷启动时 `AIService.init()` 是异步的，订阅后可在其完成时自动刷新，
  /// 避免「设置页恒显未配置 / 接口页显已配置」的两处矛盾（QA 报告 D2）。
  Widget _buildAiCard(CycleSettings settings) {
    return ListenableBuilder(
      listenable: AIService.instance,
      builder: (context, _) => _buildAiCardBody(settings),
    );
  }

  Widget _buildAiCardBody(CycleSettings settings) {
    final palette = AppColors.of(context);
    final status = AIService.instance.statusText;

    return SettingsCard(
      leading: _iconBlock(
        Icons.auto_awesome_outlined,
        palette.rosePrimary,
        palette.roseSoft,
      ),
      title: tr('AI 顾问与联网授权'),
      subtitle: tr('默认完全离线，仅在授权并提供 Key 后联网；发送前可预览并二次确认'),
      children: <Widget>[
        Text(
          tr(status),
          style: TextStyle(
            fontSize: AppTypography.bodySm,
            fontWeight: FontWeight.w500,
            color: palette.textSecondary,
          ),
        ),
        const SizedBox(height: AppSpacing.sp12),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: () => Navigator.of(
              context,
            ).push(MaterialPageRoute(builder: (_) => const AiEndpointScreen())),
            icon: const Icon(Icons.tune_outlined, size: AppIconSize.sm),
            label: Text(tr('进入 AI 接口配置 →')),
          ),
        ),
      ],
    );
  }

  /// 周期阶段颜色说明卡（与其它卡对齐 + **2×2 均排**图例）。
  Widget _buildPhaseLegend() {
    final palette = AppColors.of(context);
    final items = <(String, Color)>[
      (tr('经期'), CyclePhase.menstruation.color),
      (tr('卵泡期'), CyclePhase.follicular.color),
      (tr('易孕·排卵'), CyclePhase.fertileWindow.color),
      (tr('黄体期'), CyclePhase.luteal.color),
    ];

    Widget legendItem(String label, Color color) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Container(
            width: 12,
            height: 12,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(
                AppRadius.of(context, AppRadiusToken.xs),
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.sp6),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: AppTypography.bodySm,
                color: palette.textPrimary,
              ),
            ),
          ),
        ],
      );
    }

    return SettingsCard(
      leading: _iconBlock(
        Icons.palette_outlined,
        palette.rosePrimary,
        palette.roseSoft,
      ),
      title: tr('周期阶段颜色说明'),
      subtitle: tr('日历与分析页用这些颜色标记你所处的周期阶段'),
      children: <Widget>[
        // 2×2 均排：两列各占一半宽度，「黄体期」不独占一行。
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                Expanded(child: legendItem(items[0].$1, items[0].$2)),
                Expanded(child: legendItem(items[1].$1, items[1].$2)),
              ],
            ),
            const SizedBox(height: AppSpacing.sp12),
            Row(
              children: <Widget>[
                Expanded(child: legendItem(items[2].$1, items[2].$2)),
                Expanded(child: legendItem(items[3].$1, items[3].$2)),
              ],
            ),
          ],
        ),
      ],
    );
  }

  /// 报告时间范围卡。
  Widget _buildReportRangeCard() {
    final palette = AppColors.of(context);
    const labels = <ReportRange, String>{
      ReportRange.last3Cycles: '近 3 周期',
      ReportRange.last6Months: '近 6 个月',
      ReportRange.all: '全部',
    };
    return SettingsCard(
      leading: _iconBlock(
        Icons.date_range_outlined,
        palette.periwinkle,
        palette.periwinkleSoft,
      ),
      title: tr('报告时间范围'),
      subtitle: tr('导出 PDF 时包含的数据区间'),
      children: <Widget>[
        Wrap(
          spacing: AppSpacing.sp8,
          runSpacing: AppSpacing.sp8,
          children: ReportRange.values.map((range) {
            return ChoiceChip(
              label: Text(tr(labels[range]!)),
              selected: _reportRange == range,
              onSelected: (_) => setState(() => _reportRange = range),
            );
          }).toList(),
        ),
      ],
    );
  }

  /// 36×36 图标底块（r-sm 12，语义浅底 + 语义前景图标）。
  Widget _iconBlock(IconData icon, Color color, Color bg) {
    return Container(
      width: 36,
      height: 36,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: AppRadius.circular(context, AppRadiusToken.sm),
      ),
      child: Icon(icon, color: color, size: AppIconSize.md),
    );
  }

  /// 设置条目组（统一容器与标题左边缘）。
  Widget _buildSettingsGroup(List<SettingsTile> tiles) =>
      SettingsTileList(tiles: tiles);

  Future<void> _editName() async {
    final result = await showDialog<String>(
      context: context,
      builder: (_) =>
          _EditNameDialog(initial: _storage.getSettings().username ?? ''),
    );
    if (result == null || !mounted) return;
    final settings = _storage.getSettings();
    final trimmed = result.trim();
    settings.username = trimmed.isEmpty ? null : trimmed;
    await _storage.saveSettings(settings);
    if (mounted) setState(() {});
  }

  /// 提醒设置卡（标题 t-h3 15，与其它卡对齐）。
  Widget _buildReminderCard(CycleSettings settings) {
    final palette = AppColors.of(context);
    return SettingsCard(
      leading: _iconBlock(
        Icons.notifications_outlined,
        palette.amber,
        AppColors.softBackground(context, const Color(0xFFFFF7EF)),
      ),
      title: tr('提醒设置'),
      subtitle: tr('本地通知，全程离线'),
      children: <Widget>[
        _buildToggle(
          icon: Icons.notifications_outlined,
          color: palette.amber,
          bg: AppColors.softBackground(context, const Color(0xFFFFF7EF)),
          label: tr('经期提醒'),
          subtitle: tr('提前 {n} 天通知', {'n': settings.reminderDaysBefore}),
          value: settings.reminderEnabled,
          onChanged: (v) async {
            if (!await _confirmEnable(v)) return;
            settings.reminderEnabled = v;
            _saveSettings(settings);
          },
        ),
        if (settings.reminderEnabled)
          Padding(
            padding: const EdgeInsets.only(
              top: AppSpacing.sp6,
              bottom: AppSpacing.sp2,
            ),
            child: _buildSliderRow(
              value: settings.reminderDaysBefore,
              min: 1,
              max: 7,
              onChanged: (v) {
                settings.reminderDaysBefore = v;
                setState(() {});
              },
              onChangeEnd: () => _saveSettings(settings),
            ),
          ),
        Divider(
          height: AppSpacing.sp18,
          thickness: AppDivider.thickness,
          color: palette.borderSubtle,
        ),
        _buildToggle(
          icon: Icons.favorite_outline,
          color: palette.lavender,
          bg: AppColors.softBackground(context, const Color(0xFFF5F1F8)),
          label: tr('易孕期提醒'),
          subtitle: tr('易孕期开始时提醒'),
          value: settings.fertilityReminderEnabled,
          onChanged: (v) async {
            if (!await _confirmEnable(v)) return;
            settings.fertilityReminderEnabled = v;
            _saveSettings(settings);
          },
        ),
        Divider(
          height: AppSpacing.sp18,
          thickness: AppDivider.thickness,
          color: palette.borderSubtle,
        ),
        _buildToggle(
          icon: Icons.water_drop_outlined,
          color: palette.rosePrimary,
          bg: palette.roseSoft,
          label: tr('经期当天提醒'),
          subtitle: tr('经期第一天早上提醒'),
          value: settings.periodDayReminderEnabled,
          onChanged: (v) async {
            if (!await _confirmEnable(v)) return;
            settings.periodDayReminderEnabled = v;
            _saveSettings(settings);
          },
        ),
        Divider(
          height: AppSpacing.sp18,
          thickness: AppDivider.thickness,
          color: palette.borderSubtle,
        ),
        _buildToggle(
          icon: Icons.circle_outlined,
          color: palette.amber,
          bg: AppColors.softBackground(context, const Color(0xFFFFF7EF)),
          label: tr('排卵日提醒'),
          subtitle: tr('排卵当天早上提醒'),
          value: settings.ovulationReminderEnabled,
          onChanged: (v) async {
            if (!await _confirmEnable(v)) return;
            settings.ovulationReminderEnabled = v;
            _saveSettings(settings);
          },
        ),
        Divider(
          height: AppSpacing.sp18,
          thickness: AppDivider.thickness,
          color: palette.borderSubtle,
        ),
        _buildToggle(
          icon: Icons.emoji_emotions_outlined,
          color: palette.sage,
          bg: AppColors.softBackground(context, const Color(0xFFEFF7F2)),
          label: tr('PMS 关怀'),
          subtitle: tr('黄体期前提醒照顾情绪'),
          value: settings.pmsReminderEnabled,
          onChanged: (v) async {
            if (!await _confirmEnable(v)) return;
            settings.pmsReminderEnabled = v;
            _saveSettings(settings);
          },
        ),
        Divider(
          height: AppSpacing.sp18,
          thickness: AppDivider.thickness,
          color: palette.borderSubtle,
        ),
        _buildToggle(
          icon: Icons.lightbulb_outline_rounded,
          color: Colors.deepOrange.shade300,
          bg: AppColors.softBackground(context, const Color(0xFFFDF1E8)),
          label: tr('每日健康一句'),
          subtitle: tr('每天早 9 点轻提醒'),
          value: settings.dailyTipReminderEnabled,
          onChanged: (v) async {
            if (!await _confirmEnable(v)) return;
            settings.dailyTipReminderEnabled = v;
            _saveSettings(settings);
          },
        ),
        Divider(
          height: AppSpacing.sp18,
          thickness: AppDivider.thickness,
          color: palette.borderSubtle,
        ),
        _buildToggle(
          icon: Icons.edit_calendar_outlined,
          color: palette.roseAccent,
          bg: palette.roseSoft,
          label: tr('每日记录提醒'),
          subtitle: settings.logReminderEnabled
              ? tr('每天 {time}，当天未记录时提醒', {
                  'time': _formatTime(
                    settings.logReminderHour,
                    settings.logReminderMinute,
                  ),
                })
              : tr('当天还没有记录时提醒一次'),
          value: settings.logReminderEnabled,
          onChanged: (v) async {
            if (!await _confirmEnable(v)) return;
            settings.logReminderEnabled = v;
            _saveSettings(settings);
          },
        ),
        if (settings.logReminderEnabled)
          _buildTimeRow(
            label: tr('提醒时间'),
            hour: settings.logReminderHour,
            minute: settings.logReminderMinute,
            onChanged: (t) {
              settings.logReminderHour = t.hour;
              settings.logReminderMinute = t.minute;
              _saveSettings(settings);
            },
          ),
        Divider(
          height: AppSpacing.sp18,
          thickness: AppDivider.thickness,
          color: palette.borderSubtle,
        ),
        _buildToggle(
          icon: Icons.nightlight_outlined,
          color: palette.lavender,
          bg: AppColors.softBackground(context, const Color(0xFFF5F1F8)),
          label: tr('静默时段'),
          subtitle: settings.quietHoursEnabled
              ? tr('{start}–{end} 不推送', {
                  'start': _formatTime(settings.quietStartHour, 0),
                  'end': _formatTime(settings.quietEndHour, 0),
                })
              : tr('关闭后提醒按设定时间推送'),
          value: settings.quietHoursEnabled,
          onChanged: (v) {
            settings.quietHoursEnabled = v;
            _saveSettings(settings);
          },
        ),
        if (settings.quietHoursEnabled) ...<Widget>[
          _buildTimeRow(
            label: tr('开始'),
            hour: settings.quietStartHour,
            minute: 0,
            onChanged: (t) {
              settings.quietStartHour = t.hour;
              _saveSettings(settings);
            },
          ),
          _buildTimeRow(
            label: tr('结束'),
            hour: settings.quietEndHour,
            minute: 0,
            onChanged: (t) {
              settings.quietEndHour = t.hour;
              _saveSettings(settings);
            },
          ),
        ],
      ],
    );
  }

  /// 服药提醒卡：添加 / 启停 / 改时间 / 删除，全部本地通知。
  Widget _buildMedicationCard(CycleSettings settings) {
    final palette = AppColors.of(context);
    const maxCount = 10;
    return SettingsCard(
      leading: _iconBlock(
        Icons.medication_outlined,
        palette.periwinkle,
        palette.periwinkleSoft,
      ),
      title: tr('服药提醒'),
      subtitle: tr('每天按设定时间提醒；可随时关闭或删除'),
      children: <Widget>[
        if (settings.medications.isEmpty)
          Text(
            tr('还没有服药提醒。添加后会按设定时间每天提醒。'),
            style: TextStyle(
              fontSize: AppTypography.caption,
              color: palette.textSecondary,
            ),
          ),
        for (final med in settings.medications)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.sp4),
            child: Row(
              children: <Widget>[
                Expanded(
                  child: InkWell(
                    borderRadius: AppRadius.circular(
                      context,
                      AppRadiusToken.md,
                    ),
                    onTap: () => _editMedicationTime(settings, med),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: AppSpacing.sp6,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            med.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: AppTypography.body,
                              fontWeight: FontWeight.w600,
                              color: palette.textPrimary,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.titleGap),
                          Text(
                            '${med.dose.isEmpty ? '' : '${med.dose} · '}'
                            '${_formatTime(med.hour, med.minute)}',
                            style: TextStyle(
                              fontSize: AppTypography.caption,
                              color: palette.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                Switch(
                  value: med.enabled,
                  onChanged: (v) async {
                    if (!await _confirmEnable(v)) return;
                    med.enabled = v;
                    _saveSettings(settings);
                  },
                ),
                IconButton(
                  tooltip: tr('删除提醒'),
                  icon: Icon(
                    Icons.delete_outline,
                    size: AppIconSize.lg,
                    color: palette.textTertiary,
                  ),
                  onPressed: () {
                    settings.medications.removeWhere((m) => m.id == med.id);
                    _saveSettings(settings);
                  },
                ),
              ],
            ),
          ),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton.icon(
            onPressed: settings.medications.length >= maxCount
                ? null
                : () => _addMedication(settings),
            icon: const Icon(Icons.add, size: AppIconSize.md),
            label: Text(tr('添加提醒')),
          ),
        ),
      ],
    );
  }

  /// 修改某条服药提醒的时间。
  Future<void> _editMedicationTime(
    CycleSettings settings,
    Medication med,
  ) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: med.hour, minute: med.minute),
    );
    if (picked == null || !mounted) return;
    med
      ..hour = picked.hour
      ..minute = picked.minute;
    await _saveSettings(settings);
  }

  /// 新增一条服药提醒（名称必填、剂量可选、时间可改）。
  Future<void> _addMedication(CycleSettings settings) async {
    final draft = await showDialog<_MedicationDraft>(
      context: context,
      builder: (_) => const _AddMedicationDialog(),
    );
    if (draft == null || !mounted) return;
    settings.medications.add(
      Medication(
        id: DateTime.now().microsecondsSinceEpoch.toString(),
        name: draft.name,
        dose: draft.dose,
        hour: draft.hour,
        minute: draft.minute,
      ),
    );
    await _saveSettings(settings);
  }

  /// 启停生物识别解锁。
  ///
  /// 开启需要：已设置 PIN、设备支持并已录入、当场验证一次生物识别。
  Future<void> _toggleBiometric(CycleSettings settings, bool value) async {
    final auth = AuthService();
    if (!value) {
      await auth.disableBiometricUnlock();
      if (mounted) setState(() {});
      return;
    }
    final ok = await auth.enableBiometricUnlock();
    if (!mounted) return;
    if (!ok) {
      _showMessage(tr('无法开启生物识别：请确认设备已录入指纹或面容'));
      return;
    }
    setState(() {});
  }

  Future<void> _setPin() async {
    final auth = AuthService();
    final wasConfigured = auth.hasPin;
    if (wasConfigured) {
      final current = await _promptPin(title: tr('验证当前密码'), hint: tr('输入当前密码'));
      if (current == null || !mounted) return;
      if (current.length < 4) {
        _showMessage(tr('请输入至少 4 位密码'));
        return;
      }
      final ok = await auth.validatePin(current);
      if (!mounted) return;
      if (!ok) {
        _showPinError(auth);
        return;
      }
    }

    final newPin = await _promptNewPin();
    if (newPin == null || !mounted) return;
    try {
      await auth.setPin(newPin);
      if (!mounted) return;
      // 这里必须「只重建本页」，不能广播全局通知：设置密码后
      // `ZhixuApp` 会重新解析 home（hasPin=true → LockScreen），
      // 一旦广播就会把用户从设置页直接弹到锁屏（真机已复现）。
      setState(() {});
      _showMessage(wasConfigured ? tr('数字密码已更新') : tr('数字密码已设置'));
    } catch (e) {
      if (!mounted) return;
      _showMessage(tr('设置失败：{error}', {'error': e}));
    }
  }

  Future<void> _disablePin() async {
    final auth = AuthService();
    final current = await _promptPin(title: tr('关闭数字密码'), hint: tr('输入当前密码'));
    if (current == null || !mounted) return;
    if (current.length < 4) {
      _showMessage(tr('请输入至少 4 位密码'));
      return;
    }
    final ok = await auth.validatePin(current);
    if (!mounted) return;
    if (!ok) {
      _showPinError(auth);
      return;
    }
    try {
      await auth.disableLock();
      if (!mounted) return;
      _refreshAfterPinDisabled();
      _showMessage(tr('数字密码已关闭'));
    } catch (e) {
      if (!mounted) return;
      _showMessage(tr('关闭失败：{error}', {'error': e}));
    }
  }

  Future<String?> _promptPin({
    required String title,
    required String hint,
  }) async {
    final result = await showDialog<String>(
      context: context,
      builder: (_) => _PinDialog(title: title, hint: hint),
    );
    if (result == null || result.isEmpty) return null;
    return result;
  }

  Future<String?> _promptNewPin() async {
    return showDialog<String>(
      context: context,
      builder: (_) => _PinDialog(
        title: tr('设置数字密码'),
        hint: tr('6 位数字'),
        confirm: true,
        requireSix: true,
      ),
    );
  }

  void _showPinError(AuthService auth) {
    final remaining = auth.lockoutRemaining;
    if (remaining > Duration.zero) {
      _showMessage(tr('尝试次数过多，请 {n} 秒后再试', {'n': remaining.inSeconds + 1}));
    } else {
      _showMessage(tr('密码不正确'));
    }
  }

  void _showMessage(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _editHeight() async {
    final result = await showDialog<(int?,)>(
      context: context,
      builder: (_) =>
          _EditHeightDialog(initial: _storage.getSettings().heightCm?.round()),
    );
    if (result == null || !mounted) return;
    final value = result.$1;
    final settings = _storage.getSettings();
    settings.heightCm = (value != null && value >= 120 && value <= 220)
        ? value.toDouble()
        : null;
    await _saveSettings(settings);
  }

  void _editInt({
    required String title,
    required int current,
    required int min,
    required int max,
    required void Function(int) onSave,
  }) {
    var value = current;
    showDialog(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (ctx, setDialog) => AlertDialog(
          title: Text(title),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(
                tr('{n} 天', {'n': value}),
                style: TextStyle(
                  fontSize: AppTypography.display,
                  fontWeight: FontWeight.w700,
                  color: AppColors.of(context).rosePrimary,
                ),
              ),
              Slider(
                value: value.toDouble(),
                min: min.toDouble(),
                max: max.toDouble(),
                divisions: max - min,
                activeColor: AppColors.of(context).rosePrimary,
                inactiveColor: AppColors.of(context).roseSoft,
                onChanged: (v) => setDialog(() => value = v.round()),
              ),
            ],
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(tr('取消')),
            ),
            FilledButton(
              onPressed: () {
                Navigator.pop(context);
                onSave(value);
              },
              child: Text(tr('保存')),
            ),
          ],
        ),
      ),
    );
  }

  void _reOnboard() {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(tr('重新设置引导')),
        content: Text(tr('将清空当前引导状态并重新填写周期习惯（不会删除已记录数据）。')),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(tr('取消')),
          ),
          FilledButton(
            onPressed: () async {
              final settings = _storage.getSettings();
              settings.onboardingDone = false;
              await _storage.saveSettings(settings);
              if (!mounted) return;
              Navigator.pop(context);
              Navigator.of(context).pushReplacement(
                MaterialPageRoute(builder: (_) => const OnboardingScreen()),
              );
            },
            child: Text(tr('确定')),
          ),
        ],
      ),
    );
  }

  Future<void> _sharePdf() async {
    try {
      await ReportService.sharePdf(range: _reportRange);
    } catch (e) {
      if (!mounted) return;
      _showMessage(tr('分享失败：{error}', {'error': e}));
    }
  }

  Future<void> _exportPdf() async {
    try {
      final path = await ReportService.saveReportToFile(range: _reportRange);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(tr('报告已生成（PDF）')),
          // 带 action 的 SnackBar 在新版 Flutter 默认常驻，这里保持 4 秒自动消失。
          persist: false,
          action: SnackBarAction(
            label: tr('打开'),
            onPressed: () async {
              // open_filex 的原生端未注册时会抛 MissingPluginException，
              // 必须冷重启 App 才能注册；此处兜底捕获，避免崩溃并提示路径。
              try {
                final res = await OpenFilex.open(path);
                if (res.type != ResultType.done && mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        tr('本机未安装 PDF 阅读器，文件已存于：{path}', {'path': path}),
                      ),
                    ),
                  );
                }
              } catch (e) {
                if (!mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(tr('无法打开，文件已存于：{path}', {'path': path})),
                  ),
                );
              }
            },
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(tr('生成失败：{error}', {'error': e}))));
    }
  }

  Future<void> _exportData() async {
    try {
      final file = await ExportService.exportCsv(CycleService.instance.logs);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              tr('已导出 {n} 条记录', {'n': CycleService.instance.logs.length}),
            ),
            persist: false,
            action: SnackBarAction(
              label: tr('打开'),
              onPressed: () => _openFile(file.path),
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(tr('导出失败：{error}', {'error': e}))),
        );
      }
    }
  }

  Future<void> _openFile(String path) async {
    try {
      final result = await OpenFilex.open(path);
      if (result.type != ResultType.done && mounted) {
        _showPath(path);
      }
    } catch (_) {
      if (mounted) _showPath(path);
    }
  }

  void _showPath(String path) {
    if (!mounted) return;
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(tr('导出路径')),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            SelectableText(path, style: const TextStyle(fontSize: 13)),
            const SizedBox(height: AppSpacing.sp12),
            Text(
              tr('文件位于应用专属目录。可通过系统文件管理器的“分享/另存”导出到其他位置。'),
              style: TextStyle(
                fontSize: AppTypography.caption,
                color: AppColors.of(context).textSecondary,
              ),
            ),
          ],
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(tr('关闭')),
          ),
        ],
      ),
    );
  }

  Future<void> _openCsvImportDialog() async {
    final files = await ExportService.listExports();
    if (!mounted) return;
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(tr('从 CSV 导入')),
        content: SizedBox(
          width: double.maxFinite,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 420),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  if (files.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: AppSpacing.sp16,
                      ),
                      child: Text(
                        tr('暂无可导入的 CSV 文件，请先导出数据。'),
                        style: TextStyle(
                          fontSize: AppTypography.bodySm,
                          color: AppColors.of(context).textSecondary,
                        ),
                      ),
                    )
                  else
                    ...files.map(
                      (f) => ListTile(
                        leading: const Icon(
                          Icons.description_outlined,
                          color: AppColors.sage,
                        ),
                        title: Text(
                          f.path.split(RegExp(r'[/\\]')).last,
                          style: const TextStyle(fontSize: 13),
                        ),
                        onTap: () {
                          Navigator.pop(context);
                          _importCsvFile(f);
                        },
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(tr('关闭')),
          ),
        ],
      ),
    );
  }

  Future<void> _importCsvFile(File file) async {
    List<DailyLog> logs;
    try {
      logs = await ExportService.importCsv(file);
    } catch (e) {
      _showMessage(tr('CSV 解析失败：{error}', {'error': e}));
      return;
    }
    if (logs.isEmpty) {
      _showMessage(tr('CSV 中没有可导入的记录'));
      return;
    }
    if (!mounted) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(tr('导入 CSV')),
        content: Text(tr('将合并导入 {n} 条记录，同日期记录会被覆盖。确定继续？', {'n': logs.length})),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(tr('取消')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(tr('导入')),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      final count = await CycleService.instance.importLogs(logs);
      _showMessage(tr('已导入 {n} 条记录', {'n': count}));
    } catch (e) {
      _showMessage(tr('导入失败：{error}', {'error': e}));
    }
  }

  /// WebDAV 上次同步时间（yyyy-MM-dd HH:mm，跟随界面语言）。
  String _formatSyncTime(int epochMs) {
    final d = DateTime.fromMillisecondsSinceEpoch(epochMs);
    return DateFormat(
      'yyyy-MM-dd HH:mm',
      Localizations.localeOf(context).toLanguageTag(),
    ).format(d);
  }

  Future<void> _openBackupDialog() async {
    final backups = await ExportService.listBackups();
    final encryptedBackups = await ExportService.listEncryptedBackups();
    if (!mounted) return;
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(tr('本地备份与恢复')),
        content: SizedBox(
          width: double.maxFinite,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 420),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  ListTile(
                    leading: const Icon(
                      Icons.lock_outline,
                      color: AppColors.lavender,
                    ),
                    title: Text(
                      tr('加密备份（推荐）'),
                      style: const TextStyle(fontSize: 14),
                    ),
                    subtitle: Text(
                      tr('记录 + 设置，AES-GCM 密码保护 (.zhixu)'),
                      style: const TextStyle(fontSize: 12),
                    ),
                    onTap: () {
                      Navigator.pop(context);
                      _backupDataEncrypted();
                    },
                  ),
                  const Divider(),
                  ListTile(
                    leading: const Icon(
                      Icons.file_upload_outlined,
                      color: AppColors.sage,
                    ),
                    title: Text(
                      tr('备份全部数据（明文 JSON）'),
                      style: const TextStyle(fontSize: 14),
                    ),
                    subtitle: Text(
                      tr('含记录与偏好设置，文件未加密，请妥善保管'),
                      style: const TextStyle(fontSize: 12),
                    ),
                    onTap: () {
                      Navigator.pop(context);
                      _backupData();
                    },
                  ),
                  const Divider(),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      tr('从备份恢复'),
                      style: TextStyle(
                        fontSize: AppTypography.caption,
                        color: AppColors.of(context).textSecondary,
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sp4),
                  if (backups.isEmpty && encryptedBackups.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: AppSpacing.sp8,
                      ),
                      child: Text(
                        tr('暂无备份文件'),
                        style: TextStyle(
                          fontSize: AppTypography.bodySm,
                          color: AppColors.of(context).textSecondary,
                        ),
                      ),
                    ),
                  ...encryptedBackups.map(
                    (f) => ListTile(
                      leading: const Icon(
                        Icons.lock_outline,
                        color: AppColors.lavender,
                      ),
                      title: Text(
                        f.path.split('/').last,
                        style: const TextStyle(fontSize: 13),
                      ),
                      subtitle: Text(
                        tr('加密备份 · 需要密码'),
                        style: const TextStyle(fontSize: 11),
                      ),
                      onTap: () async {
                        Navigator.pop(context);
                        await _restoreEncryptedBackup(f);
                      },
                    ),
                  ),
                  ...backups.map(
                    (f) => ListTile(
                      leading: const Icon(
                        Icons.file_download_outlined,
                        color: AppColors.lavender,
                      ),
                      title: Text(
                        f.path.split('/').last,
                        style: const TextStyle(fontSize: 13),
                      ),
                      onTap: () async {
                        Navigator.pop(context);
                        await _restoreBackup(f);
                      },
                    ),
                  ),
                  const Divider(),
                  ListTile(
                    leading: const Icon(
                      Icons.table_chart_outlined,
                      color: AppColors.sage,
                    ),
                    title: Text(
                      tr('从 CSV 导入'),
                      style: const TextStyle(fontSize: 14),
                    ),
                    subtitle: Text(
                      tr('选择已导出的 CSV 并合并记录'),
                      style: const TextStyle(fontSize: 12),
                    ),
                    onTap: () {
                      Navigator.pop(context);
                      _openCsvImportDialog();
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(tr('关闭')),
          ),
        ],
      ),
    );
  }

  Future<void> _clearAllData() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(tr('清空全部数据')),
        content: Text(
          tr(
            '将删除所有经期记录与偏好设置，并取消本地提醒。'
            '此操作不可恢复，建议先在「本地备份与恢复」中导出备份。',
          ),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(tr('取消')),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.of(context).accentDeep,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(tr('确认清空')),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    try {
      await CycleService.instance.clearAllData();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(tr('清空失败：{error}', {'error': e}))));
      return;
    }
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const OnboardingScreen()),
      (route) => false,
    );
  }

  Future<void> _backupData() async {
    try {
      final file = await ExportService.exportBackup(
        CycleService.instance.logs,
        _storage.getSettings(),
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(tr('已生成完整备份')),
            persist: false,
            action: SnackBarAction(
              label: tr('路径'),
              onPressed: () => _showPath(file.path),
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(tr('备份失败：{error}', {'error': e}))),
        );
      }
    }
  }

  Future<void> _restoreBackup(File file) async {
    (CycleSettings, List<DailyLog>)? parsed;
    try {
      parsed = await ExportService.importBackup(file);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(tr('文件无法解析：{error}', {'error': e}))),
        );
      }
      return;
    }
    if (!mounted) return;
    await _confirmRestore(parsed.$1, parsed.$2);
  }

  /// 加密备份：先设置密码，再导出 `.zhixu` 文件。
  Future<void> _backupDataEncrypted() async {
    final password = await _promptBackupPassword(
      title: tr('加密备份'),
      confirm: true,
      hint: tr('密码用于加密备份，恢复时必须输入；忘记密码将无法恢复此文件。'),
    );
    if (password == null) return;
    try {
      final file = await ExportService.exportEncryptedBackup(
        CycleService.instance.logs,
        _storage.getSettings(),
        password,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(tr('已生成加密备份')),
            action: SnackBarAction(
              label: tr('路径'),
              onPressed: () => _showPath(file.path),
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(tr('备份失败：{error}', {'error': e}))),
        );
      }
    }
  }

  /// 加密备份：输入密码解密后再走统一恢复确认。
  Future<void> _restoreEncryptedBackup(File file) async {
    final password = await _promptBackupPassword(
      title: tr('解密备份'),
      confirm: false,
      hint: tr('输入创建该备份时设置的密码。'),
    );
    if (password == null) return;
    (CycleSettings, List<DailyLog>)? parsed;
    try {
      parsed = await ExportService.importEncryptedBackup(file, password);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(tr('无法恢复：{error}', {'error': e}))),
        );
      }
      return;
    }
    if (!mounted) return;
    await _confirmRestore(parsed.$1, parsed.$2);
  }

  /// 恢复确认：展示记录数与日期范围，确认后先自动备份再恢复。
  Future<void> _confirmRestore(
    CycleSettings settings,
    List<DailyLog> logs,
  ) async {
    if (!mounted) return;
    final dates = logs.map((l) => l.date).toList()..sort();
    final locale = Localizations.localeOf(context).toLanguageTag();
    final dateFmt = DateFormat.yMd(locale);
    final range = dates.isEmpty
        ? tr('无记录')
        : '${dateFmt.format(dates.first)}–${dateFmt.format(dates.last)}';
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(tr('恢复备份')),
        content: Text(
          tr('将覆盖当前偏好设置，并合并导入 {n} 条记录（{range}）。恢复前会自动备份当前数据。确定继续？', {
            'n': logs.length,
            'range': range,
          }),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(tr('取消')),
          ),
          FilledButton(
            onPressed: () async {
              Navigator.pop(context);
              try {
                // 恢复前自动备份当前数据，失败时中止以避免无法回滚。
                await ExportService.exportBackup(
                  CycleService.instance.logs,
                  _storage.getSettings(),
                  prefix: 'pre_restore',
                );
                await CycleService.instance.restoreBackup(settings, logs);
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(tr('已恢复：设置 + {n} 条记录', {'n': logs.length})),
                    ),
                  );
                }
              } catch (e) {
                if (!mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(tr('恢复失败：{error}', {'error': e}))),
                );
              }
            },
            child: Text(tr('恢复')),
          ),
        ],
      ),
    );
  }

  /// 备份密码输入弹窗；导出时需二次确认，至少 6 位。
  Future<String?> _promptBackupPassword({
    required String title,
    required bool confirm,
    required String hint,
  }) {
    return showDialog<String>(
      context: context,
      builder: (_) =>
          _BackupPasswordDialog(title: title, hint: hint, confirm: confirm),
    );
  }

  /// 24 小时制 HH:mm。
  String _formatTime(int hour, int minute) =>
      '${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}';

  /// 时间选择行（点击弹出系统时间选择器）。
  Widget _buildTimeRow({
    required String label,
    required int hour,
    required int minute,
    required ValueChanged<TimeOfDay> onChanged,
  }) {
    final palette = AppColors.of(context);
    return InkWell(
      borderRadius: AppRadius.circular(context, AppRadiusToken.md),
      onTap: () async {
        final picked = await showTimePicker(
          context: context,
          initialTime: TimeOfDay(hour: hour, minute: minute),
        );
        if (picked != null) onChanged(picked);
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.sp8),
        child: Row(
          children: <Widget>[
            const SizedBox(width: 36 + AppSpacing.sp12),
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: AppTypography.bodySm,
                  color: palette.textSecondary,
                ),
              ),
            ),
            Text(
              _formatTime(hour, minute),
              style: TextStyle(
                fontSize: AppTypography.body,
                fontWeight: FontWeight.w600,
                color: palette.textPrimary,
              ),
            ),
            const SizedBox(width: AppSpacing.sp4),
            Icon(
              Icons.chevron_right,
              size: AppIconSize.lg,
              color: palette.textTertiary,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSliderRow({
    required int value,
    required int min,
    required int max,
    required ValueChanged<int> onChanged,
    VoidCallback? onChangeEnd,
  }) {
    final palette = AppColors.of(context);
    final label = tr('{n}天', {'n': value});
    return Row(
      children: <Widget>[
        Expanded(
          child: Slider(
            value: value.toDouble(),
            min: min.toDouble(),
            max: max.toDouble(),
            divisions: max - min,
            activeColor: palette.rosePrimary,
            inactiveColor: palette.roseSoft,
            label: label,
            onChanged: (v) => onChanged(v.round()),
            onChangeEnd: onChangeEnd == null ? null : (_) => onChangeEnd(),
          ),
        ),
        const SizedBox(width: AppSpacing.sp12),
        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.sp12,
            vertical: AppSpacing.sp6,
          ),
          decoration: BoxDecoration(
            color: palette.roseSoft,
            borderRadius: BorderRadius.circular(
              AppRadius.of(context, AppRadiusToken.pill),
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: AppTypography.body,
              fontWeight: FontWeight.w600,
              color: palette.roseAccent,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildToggle({
    required IconData icon,
    required Color color,
    required Color bg,
    required String label,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    final palette = AppColors.of(context);
    return Row(
      children: <Widget>[
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: bg,
            borderRadius: AppRadius.circular(context, AppRadiusToken.sm),
          ),
          child: Icon(icon, color: color, size: AppIconSize.md),
        ),
        const SizedBox(width: AppSpacing.sp12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                label,
                style: TextStyle(
                  fontSize: AppTypography.body,
                  fontWeight: FontWeight.w600,
                  color: palette.textPrimary,
                ),
              ),
              Text(
                subtitle,
                style: TextStyle(
                  fontSize: AppTypography.caption,
                  color: palette.textSecondary,
                ),
              ),
            ],
          ),
        ),
        Switch(
          value: value,
          onChanged: onChanged,
          activeThumbColor: palette.rosePrimary,
          activeTrackColor: palette.rosePrimary.withValues(alpha: 0.4),
        ),
      ],
    );
  }
}

/// PIN 输入弹窗。
///
/// 控制器由弹窗自身持有并在 [State.dispose] 中释放，避免路由退场动画仍在
/// 重建 TextField 时提前 dispose，导致 “used after being disposed” 崩溃。
class _PinDialog extends StatefulWidget {
  final String title;
  final String hint;

  /// 是否需要二次输入确认。
  final bool confirm;

  /// 是否强制 6 位（设置新密码时开启，验证旧密码时兼容 4–6 位）。
  final bool requireSix;

  const _PinDialog({
    required this.title,
    required this.hint,
    this.confirm = false,
    this.requireSix = false,
  });

  @override
  State<_PinDialog> createState() => _PinDialogState();
}

class _PinDialogState extends State<_PinDialog> {
  final _first = TextEditingController();
  final _second = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _first.dispose();
    _second.dispose();
    super.dispose();
  }

  void _submit() {
    final pin = _first.text;
    if (widget.requireSix ? pin.length != 6 : pin.length < 4) {
      setState(
        () => _error = widget.requireSix ? tr('请输入 6 位数字') : tr('至少 4 位数字'),
      );
      return;
    }
    if (widget.confirm && pin != _second.text) {
      setState(() => _error = tr('两次输入不一致'));
      return;
    }
    Navigator.of(context).pop(pin);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          TextField(
            controller: _first,
            autofocus: true,
            obscureText: true,
            keyboardType: TextInputType.number,
            maxLength: 6,
            inputFormatters: <TextInputFormatter>[
              FilteringTextInputFormatter.digitsOnly,
            ],
            decoration: InputDecoration(hintText: widget.hint, counterText: ''),
            onSubmitted: widget.confirm ? null : (_) => _submit(),
          ),
          if (widget.confirm) ...<Widget>[
            const SizedBox(height: AppSpacing.sp8),
            TextField(
              controller: _second,
              obscureText: true,
              keyboardType: TextInputType.number,
              maxLength: 6,
              inputFormatters: <TextInputFormatter>[
                FilteringTextInputFormatter.digitsOnly,
              ],
              decoration: InputDecoration(
                hintText: tr('再次输入'),
                counterText: '',
              ),
              onSubmitted: (_) => _submit(),
            ),
          ],
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.sp8),
              child: Text(
                _error!,
                style: TextStyle(
                  fontSize: AppTypography.caption,
                  color: AppColors.of(context).rosePrimary,
                ),
              ),
            ),
        ],
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(tr('取消')),
        ),
        FilledButton(
          onPressed: _submit,
          child: Text(widget.confirm ? tr('保存') : tr('继续')),
        ),
      ],
    );
  }
}

/// 昵称编辑弹窗；控制器由弹窗自身持有并在 [State.dispose] 中释放，
/// 避免路由退场动画仍在重建 TextField 时提前 dispose。
class _EditNameDialog extends StatefulWidget {
  final String initial;

  const _EditNameDialog({required this.initial});

  @override
  State<_EditNameDialog> createState() => _EditNameDialogState();
}

class _EditNameDialogState extends State<_EditNameDialog> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initial);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = AppColors.of(context);
    return AlertDialog(
      title: Text(tr('修改昵称')),
      content: TextField(
        controller: _controller,
        maxLength: 12,
        textAlign: TextAlign.center,
        decoration: InputDecoration(
          counterText: '',
          hintText: tr('怎么称呼你？'),
          hintStyle: TextStyle(color: palette.textTertiary),
          filled: true,
          fillColor: palette.bgMuted,
          border: OutlineInputBorder(
            borderRadius: AppRadius.circular(context, AppRadiusToken.md),
            borderSide: BorderSide.none,
          ),
          contentPadding: const EdgeInsets.symmetric(
            vertical: AppSpacing.sp12,
            horizontal: AppSpacing.sp16,
          ),
        ),
        style: TextStyle(
          fontSize: AppTypography.h2,
          fontWeight: FontWeight.w600,
          color: palette.textPrimary,
        ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(tr('取消')),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, _controller.text),
          child: Text(tr('保存')),
        ),
      ],
    );
  }
}

/// 身高编辑弹窗；返回 `(厘米,)`，取消返回 null。
class _EditHeightDialog extends StatefulWidget {
  final int? initial;

  const _EditHeightDialog({required this.initial});

  @override
  State<_EditHeightDialog> createState() => _EditHeightDialogState();
}

class _EditHeightDialogState extends State<_EditHeightDialog> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initial?.toString() ?? '');
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(tr('身高')),
      content: TextField(
        controller: _controller,
        keyboardType: TextInputType.number,
        inputFormatters: <TextInputFormatter>[
          FilteringTextInputFormatter.digitsOnly,
        ],
        decoration: InputDecoration(hintText: tr('例如 162'), suffixText: 'cm'),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(tr('取消')),
        ),
        FilledButton(
          onPressed: () {
            final value = int.tryParse(_controller.text.trim());
            Navigator.pop<(int?,)>(context, (value,));
          },
          child: Text(tr('保存')),
        ),
      ],
    );
  }
}

/// 服药提醒草稿。
class _MedicationDraft {
  final String name;
  final String dose;
  final int hour;
  final int minute;

  const _MedicationDraft({
    required this.name,
    required this.dose,
    required this.hour,
    required this.minute,
  });
}

/// 新增服药提醒弹窗；控制器与时间状态由弹窗自身持有。
class _AddMedicationDialog extends StatefulWidget {
  const _AddMedicationDialog();

  @override
  State<_AddMedicationDialog> createState() => _AddMedicationDialogState();
}

class _AddMedicationDialogState extends State<_AddMedicationDialog> {
  late final TextEditingController _name;
  late final TextEditingController _dose;
  TimeOfDay _time = const TimeOfDay(hour: 8, minute: 0);

  @override
  void initState() {
    super.initState();
    _name = TextEditingController();
    _dose = TextEditingController();
  }

  @override
  void dispose() {
    _name.dispose();
    _dose.dispose();
    super.dispose();
  }

  String get _timeText =>
      '${_time.hour.toString().padLeft(2, '0')}:'
      '${_time.minute.toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(tr('添加服药提醒')),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          TextField(
            controller: _name,
            autofocus: true,
            decoration: InputDecoration(labelText: tr('药品名称')),
          ),
          const SizedBox(height: AppSpacing.sp8),
          TextField(
            controller: _dose,
            decoration: InputDecoration(labelText: tr('剂量（可选）')),
          ),
          const SizedBox(height: AppSpacing.sp12),
          Row(
            children: <Widget>[
              Expanded(child: Text(tr('提醒时间'))),
              TextButton(
                onPressed: () async {
                  final picked = await showTimePicker(
                    context: context,
                    initialTime: _time,
                  );
                  if (picked != null && mounted) {
                    setState(() => _time = picked);
                  }
                },
                child: Text(_timeText),
              ),
            ],
          ),
        ],
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(tr('取消')),
        ),
        FilledButton(
          onPressed: () {
            final name = _name.text.trim();
            if (name.isEmpty) {
              Navigator.pop(context);
              return;
            }
            Navigator.pop(
              context,
              _MedicationDraft(
                name: name,
                dose: _dose.text.trim(),
                hour: _time.hour,
                minute: _time.minute,
              ),
            );
          },
          child: Text(tr('添加')),
        ),
      ],
    );
  }
}

/// 备份密码输入弹窗；控制器由弹窗自身持有。
class _BackupPasswordDialog extends StatefulWidget {
  final String title;
  final String hint;
  final bool confirm;

  const _BackupPasswordDialog({
    required this.title,
    required this.hint,
    required this.confirm,
  });

  @override
  State<_BackupPasswordDialog> createState() => _BackupPasswordDialogState();
}

class _BackupPasswordDialogState extends State<_BackupPasswordDialog> {
  final TextEditingController _password = TextEditingController();
  final TextEditingController _confirmController = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _password.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            widget.hint,
            style: TextStyle(
              fontSize: AppTypography.caption,
              color: AppColors.of(context).textSecondary,
            ),
          ),
          const SizedBox(height: AppSpacing.sp12),
          TextField(
            controller: _password,
            autofocus: true,
            obscureText: true,
            decoration: InputDecoration(
              labelText: tr('备份密码'),
              errorText: _error,
            ),
          ),
          if (widget.confirm) ...<Widget>[
            const SizedBox(height: AppSpacing.sp8),
            TextField(
              controller: _confirmController,
              obscureText: true,
              decoration: InputDecoration(labelText: tr('再次输入密码')),
            ),
          ],
        ],
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(tr('取消')),
        ),
        FilledButton(
          onPressed: () {
            final pwd = _password.text;
            if (pwd.length < 6) {
              setState(() => _error = tr('密码至少 6 位'));
              return;
            }
            if (widget.confirm && pwd != _confirmController.text) {
              setState(() => _error = tr('两次输入的密码不一致'));
              return;
            }
            Navigator.pop(context, pwd);
          },
          child: Text(widget.confirm ? tr('生成备份') : tr('解密')),
        ),
      ],
    );
  }
}
