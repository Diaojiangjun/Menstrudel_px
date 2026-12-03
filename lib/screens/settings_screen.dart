import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:open_filex/open_filex.dart';
import '../models/cycle_models.dart';
import '../services/auth_service.dart';
import '../services/cycle_service.dart';
import '../services/export_service.dart';
import '../services/report_service.dart';
import '../services/notification_service.dart';
import '../services/storage_service.dart';
import '../theme/app_theme.dart';
import 'about_screen.dart';
import 'onboarding_screen.dart';
import 'privacy_screen.dart';

class SettingsScreen extends StatefulWidget {
  /// 作为独立页面被推入时显示返回按钮。
  final bool showBackButton;

  const SettingsScreen({super.key, this.showBackButton = false});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _storage = StorageService();

  Future<void> _saveSettings(CycleSettings s) async {
    await CycleService.instance.updateSettings(s);
    if (mounted) setState(() {});
  }

  /// 开启提醒时请求通知权限；被拒绝时给出可操作提示。
  Future<bool> _ensureNotificationPermission() async {
    final granted = await NotificationService.instance.requestPermission();
    if (!mounted) return granted;
    if (!granted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('通知权限未开启，请在系统设置中允许通知')));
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
    final settings = _storage.getSettings();
    return Scaffold(
      backgroundColor: AppColors.bgPage,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(22, 18, 22, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  if (widget.showBackButton) ...[
                    IconButton(
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(
                        minWidth: 28,
                        minHeight: 28,
                      ),
                      icon: const Icon(
                        Icons.arrow_back_ios_new,
                        size: 18,
                        color: AppColors.textPrimary,
                      ),
                      onPressed: () => Navigator.of(context).maybePop(),
                    ),
                    const SizedBox(width: 6),
                  ],
                  const Text(
                    '设置',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              _buildProfileCard(settings),
              const SizedBox(height: 16),
              _buildReminderCard(settings),
              const SizedBox(height: 16),
              _buildSettingsGroup([
                _SettingsTile(
                  icon: Icons.pin_outlined,
                  iconColor: AppColors.periwinkle,
                  bgColor: AppColors.periwinkleSoft,
                  title: '数字密码',
                  subtitle: settings.hasPin ? '已开启，用于解锁知序' : '未设置',
                  trailing: TextButton(
                    onPressed: _setPin,
                    child: Text(
                      settings.hasPin ? '修改' : '设置',
                      style: const TextStyle(color: AppColors.rosePrimary),
                    ),
                  ),
                ),
                if (settings.hasPin)
                  _SettingsTile(
                    icon: Icons.lock_open_outlined,
                    iconColor: AppColors.roseDeep,
                    bgColor: AppColors.roseSoft,
                    title: '关闭数字密码',
                    subtitle: '关闭后启动不再验证',
                    trailing: const Icon(
                      Icons.chevron_right,
                      color: AppColors.textTertiary,
                    ),
                    onTap: _disablePin,
                  ),
              ]),
              const SizedBox(height: 16),
              _buildSettingsGroup([
                _SettingsTile(
                  icon: Icons.loop_outlined,
                  iconColor: AppColors.rosePrimary,
                  bgColor: AppColors.roseSoft,
                  title: '平均周期长度',
                  subtitle: '${settings.defaultCycleLength} 天',
                  trailing: const Icon(
                    Icons.chevron_right,
                    color: AppColors.textTertiary,
                  ),
                  onTap: () => _editInt(
                    title: '平均周期长度',
                    current: settings.defaultCycleLength,
                    min: 21,
                    max: 35,
                    onSave: (v) {
                      settings.defaultCycleLength = v;
                      _saveSettings(settings);
                    },
                  ),
                ),
                _SettingsTile(
                  icon: Icons.water_drop_outlined,
                  iconColor: AppColors.periwinkle,
                  bgColor: AppColors.periwinkleSoft,
                  title: '平均经期长度',
                  subtitle: '${settings.defaultPeriodLength} 天',
                  trailing: const Icon(
                    Icons.chevron_right,
                    color: AppColors.textTertiary,
                  ),
                  onTap: () => _editInt(
                    title: '平均经期长度',
                    current: settings.defaultPeriodLength,
                    min: 3,
                    max: 8,
                    onSave: (v) {
                      settings.defaultPeriodLength = v;
                      _saveSettings(settings);
                    },
                  ),
                ),
                _SettingsTile(
                  icon: Icons.height_outlined,
                  iconColor: AppColors.sage,
                  bgColor: const Color(0xFFEFF7F2),
                  title: '身高',
                  subtitle: settings.heightCm == null
                      ? '未设置（用于 BMI）'
                      : '${settings.heightCm!.round()} cm',
                  trailing: const Icon(
                    Icons.chevron_right,
                    color: AppColors.textTertiary,
                  ),
                  onTap: _editHeight,
                ),
              ]),
              const SizedBox(height: 16),
              _buildPhaseLegend(),
              const SizedBox(height: 16),
              _buildSettingsGroup([
                _SettingsTile(
                  icon: Icons.backup_outlined,
                  iconColor: AppColors.lavender,
                  bgColor: const Color(0xFFF5F1F8),
                  title: '本地备份与恢复',
                  subtitle: '导出到本机或导入',
                  trailing: const Icon(
                    Icons.chevron_right,
                    color: AppColors.textTertiary,
                  ),
                  onTap: _openBackupDialog,
                ),
                _SettingsTile(
                  icon: Icons.download_outlined,
                  iconColor: AppColors.sage,
                  bgColor: const Color(0xFFEFF7F2),
                  title: '导出数据',
                  subtitle: 'CSV 文件',
                  trailing: const Icon(
                    Icons.chevron_right,
                    color: AppColors.textTertiary,
                  ),
                  onTap: _exportData,
                ),
                _SettingsTile(
                  icon: Icons.picture_as_pdf_outlined,
                  iconColor: AppColors.roseDeep,
                  bgColor: AppColors.roseSoft,
                  title: '导出周期报告',
                  subtitle: '生成 PDF，可分享给医生',
                  trailing: const Icon(
                    Icons.chevron_right,
                    color: AppColors.textTertiary,
                  ),
                  onTap: _exportPdf,
                ),
                _SettingsTile(
                  icon: Icons.delete_forever_outlined,
                  iconColor: AppColors.roseDeep,
                  bgColor: AppColors.roseSoft,
                  title: '清空全部数据',
                  subtitle: '删除记录与设置，不可恢复',
                  trailing: const Icon(
                    Icons.chevron_right,
                    color: AppColors.textTertiary,
                  ),
                  onTap: _clearAllData,
                ),
              ]),
              const SizedBox(height: 16),
              _buildSettingsGroup([
                _SettingsTile(
                  icon: Icons.restart_alt_outlined,
                  iconColor: AppColors.textSecondary,
                  bgColor: AppColors.bgCard,
                  title: '重新设置引导',
                  subtitle: '重新填写周期习惯',
                  trailing: const Icon(
                    Icons.chevron_right,
                    color: AppColors.textTertiary,
                  ),
                  onTap: _reOnboard,
                ),
                _SettingsTile(
                  icon: Icons.privacy_tip_outlined,
                  iconColor: AppColors.rosePrimary,
                  bgColor: AppColors.roseSoft,
                  title: '隐私说明',
                  subtitle: '数据仅存储在本地',
                  trailing: const Icon(
                    Icons.chevron_right,
                    color: AppColors.textTertiary,
                  ),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const PrivacyScreen()),
                  ),
                ),
                _SettingsTile(
                  icon: Icons.info_outline,
                  iconColor: AppColors.textSecondary,
                  bgColor: AppColors.bgCard,
                  title: '关于 知序',
                  subtitle: '版本 1.0.0',
                  trailing: const Icon(
                    Icons.chevron_right,
                    color: AppColors.textTertiary,
                  ),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const AboutScreen()),
                  ),
                ),
              ]),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildProfileCard(CycleSettings settings) {
    final name = (settings.username?.isEmpty ?? true)
        ? '你'
        : settings.username!;
    return GestureDetector(
      onTap: _editName,
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: AppColors.bgCard,
          borderRadius: BorderRadius.circular(24),
        ),
        child: Row(
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: AppColors.roseSoft,
                borderRadius: BorderRadius.circular(22),
              ),
              child: const Icon(
                Icons.person,
                color: AppColors.rosePrimary,
                size: 28,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  ListenableBuilder(
                    listenable: CycleService.instance,
                    builder: (context, _) => Text(
                      '已记录 ${CycleService.instance.validLogs.length} 天 · 点击修改昵称',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right, color: AppColors.textTertiary),
          ],
        ),
      ),
    );
  }

  Widget _buildPhaseLegend() {
    final items = [
      ('经期', CyclePhase.menstruation.color),
      ('卵泡期', CyclePhase.follicular.color),
      ('易孕 / 排卵', CyclePhase.fertileWindow.color),
      ('黄体期', CyclePhase.luteal.color),
    ];
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.bgCard,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            '周期阶段颜色说明',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            '日历与分析页用这些颜色标记你所处的周期阶段',
            style: TextStyle(fontSize: 12, color: AppColors.textTertiary),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 16,
            runSpacing: 12,
            children: items.map((e) {
              return Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 12,
                    height: 12,
                    decoration: BoxDecoration(
                      color: e.$2,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    e.$1,
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ],
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  void _editName() {
    final controller = TextEditingController(
      text: _storage.getSettings().username ?? '',
    );
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('修改昵称'),
        content: TextField(
          controller: controller,
          maxLength: 12,
          textAlign: TextAlign.center,
          decoration: InputDecoration(
            counterText: '',
            hintText: '怎么称呼你？',
            hintStyle: const TextStyle(color: AppColors.textTertiary),
            filled: true,
            fillColor: AppColors.bgMuted,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide.none,
            ),
            contentPadding: const EdgeInsets.symmetric(
              vertical: 14,
              horizontal: 16,
            ),
          ),
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () async {
              final settings = _storage.getSettings();
              final v = controller.text.trim();
              settings.username = v.isEmpty ? null : v;
              await _storage.saveSettings(settings);
              if (!mounted) return;
              Navigator.pop(context);
              setState(() {});
            },
            child: const Text('保存'),
          ),
        ],
      ),
    );
  }

  Widget _buildReminderCard(CycleSettings settings) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.bgCard,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            '提醒设置',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 2),
          const Text(
            '本地通知，全程离线',
            style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 8),
          _buildToggle(
            icon: Icons.notifications_outlined,
            color: AppColors.amber,
            bg: const Color(0xFFFFF7EF),
            label: '经期提醒',
            subtitle: '提前 ${settings.reminderDaysBefore} 天通知',
            value: settings.reminderEnabled,
            onChanged: (v) async {
              if (!await _confirmEnable(v)) return;
              settings.reminderEnabled = v;
              _saveSettings(settings);
            },
          ),
          if (settings.reminderEnabled)
            Padding(
              padding: const EdgeInsets.only(top: 6, bottom: 2),
              child: _buildSliderRow(
                value: settings.reminderDaysBefore,
                min: 1,
                max: 7,
                unit: '天',
                onChanged: (v) {
                  settings.reminderDaysBefore = v;
                  setState(() {});
                },
                onChangeEnd: () => _saveSettings(settings),
              ),
            ),
          const Divider(height: 18, color: AppColors.borderSubtle),
          _buildToggle(
            icon: Icons.favorite_outline,
            color: AppColors.lavender,
            bg: const Color(0xFFF5F1F8),
            label: '易孕期提醒',
            subtitle: '易孕期开始时提醒',
            value: settings.fertilityReminderEnabled,
            onChanged: (v) async {
              if (!await _confirmEnable(v)) return;
              settings.fertilityReminderEnabled = v;
              _saveSettings(settings);
            },
          ),
          const Divider(height: 18, color: AppColors.borderSubtle),
          _buildToggle(
            icon: Icons.water_drop_outlined,
            color: AppColors.rosePrimary,
            bg: AppColors.roseSoft,
            label: '经期当天提醒',
            subtitle: '经期第一天早上提醒',
            value: settings.periodDayReminderEnabled,
            onChanged: (v) async {
              if (!await _confirmEnable(v)) return;
              settings.periodDayReminderEnabled = v;
              _saveSettings(settings);
            },
          ),
          const Divider(height: 18, color: AppColors.borderSubtle),
          _buildToggle(
            icon: Icons.circle_outlined,
            color: AppColors.amber,
            bg: const Color(0xFFFFF7EF),
            label: '排卵日提醒',
            subtitle: '排卵当天早上提醒',
            value: settings.ovulationReminderEnabled,
            onChanged: (v) async {
              if (!await _confirmEnable(v)) return;
              settings.ovulationReminderEnabled = v;
              _saveSettings(settings);
            },
          ),
          const Divider(height: 18, color: AppColors.borderSubtle),
          _buildToggle(
            icon: Icons.emoji_emotions_outlined,
            color: AppColors.sage,
            bg: const Color(0xFFEFF7F2),
            label: 'PMS 关怀',
            subtitle: '黄体期前提醒照顾情绪',
            value: settings.pmsReminderEnabled,
            onChanged: (v) async {
              if (!await _confirmEnable(v)) return;
              settings.pmsReminderEnabled = v;
              _saveSettings(settings);
            },
          ),
          const Divider(height: 18, color: AppColors.borderSubtle),
          _buildToggle(
            icon: Icons.lightbulb_outline_rounded,
            color: Colors.deepOrange.shade300,
            bg: const Color(0xFFFDF1E8),
            label: '每日健康一句',
            subtitle: '每天早 9 点轻提醒',
            value: settings.dailyTipReminderEnabled,
            onChanged: (v) async {
              if (!await _confirmEnable(v)) return;
              settings.dailyTipReminderEnabled = v;
              _saveSettings(settings);
            },
          ),
        ],
      ),
    );
  }

  Widget _buildSettingsGroup(List<_SettingsTile> tiles) {
    return Material(
      color: AppColors.bgCard,
      borderRadius: BorderRadius.circular(24),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: tiles.asMap().entries.map((e) {
          final tile = e.value;
          return Column(
            children: [
              ListTile(
                leading: Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: tile.bgColor,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(tile.icon, color: tile.iconColor, size: 18),
                ),
                title: Text(
                  tile.title,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                subtitle: Text(
                  tile.subtitle,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
                trailing: tile.trailing,
                onTap: tile.onTap,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 4,
                ),
              ),
              if (e.key < tiles.length - 1)
                const Divider(
                  indent: 64,
                  height: 1,
                  color: AppColors.borderSubtle,
                ),
            ],
          );
        }).toList(),
      ),
    );
  }

  Future<void> _setPin() async {
    final auth = AuthService();
    final wasConfigured = auth.hasPin;
    if (wasConfigured) {
      final current = await _promptPin(title: '验证当前密码', hint: '输入当前密码');
      if (current == null || !mounted) return;
      if (current.length < 4) {
        _showMessage('请输入至少 4 位密码');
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
      setState(() {});
      _showMessage(wasConfigured ? '数字密码已更新' : '数字密码已设置');
    } catch (e) {
      if (!mounted) return;
      _showMessage('设置失败：$e');
    }
  }

  Future<void> _disablePin() async {
    final auth = AuthService();
    final current = await _promptPin(title: '关闭数字密码', hint: '输入当前密码');
    if (current == null || !mounted) return;
    if (current.length < 4) {
      _showMessage('请输入至少 4 位密码');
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
      setState(() {});
      _showMessage('数字密码已关闭');
    } catch (e) {
      if (!mounted) return;
      _showMessage('关闭失败：$e');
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
      builder: (_) => const _PinDialog(
        title: '设置数字密码',
        hint: '6 位数字',
        confirm: true,
        requireSix: true,
      ),
    );
  }

  void _showPinError(AuthService auth) {
    final remaining = auth.lockoutRemaining;
    if (remaining > Duration.zero) {
      _showMessage('尝试次数过多，请 ${remaining.inSeconds + 1} 秒后再试');
    } else {
      _showMessage('密码不正确');
    }
  }

  void _showMessage(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  void _editHeight() {
    final controller = TextEditingController(
      text: _storage.getSettings().heightCm?.round().toString() ?? '',
    );
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('身高'),
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          decoration: const InputDecoration(
            hintText: '例如 162',
            suffixText: 'cm',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () {
              final v = int.tryParse(controller.text.trim());
              final settings = _storage.getSettings();
              settings.heightCm = (v != null && v >= 120 && v <= 220)
                  ? v.toDouble()
                  : null;
              Navigator.pop(context);
              _saveSettings(settings);
            },
            child: const Text('保存'),
          ),
        ],
      ),
    );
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
            children: [
              Text(
                '$value 天',
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  color: AppColors.rosePrimary,
                ),
              ),
              Slider(
                value: value.toDouble(),
                min: min.toDouble(),
                max: max.toDouble(),
                divisions: max - min,
                activeColor: AppColors.rosePrimary,
                inactiveColor: AppColors.roseSoft,
                onChanged: (v) => setDialog(() => value = v.round()),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('取消'),
            ),
            FilledButton(
              onPressed: () {
                Navigator.pop(context);
                onSave(value);
              },
              child: const Text('保存'),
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
        title: const Text('重新设置引导'),
        content: const Text('将清空当前引导状态并重新填写周期习惯（不会删除已记录数据）。'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('取消'),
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
            child: const Text('确定'),
          ),
        ],
      ),
    );
  }

  Future<void> _exportPdf() async {
    try {
      final path = await ReportService.saveReportToFile();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('报告已生成（PDF）'),
          // 带 action 的 SnackBar 在新版 Flutter 默认常驻，这里保持 4 秒自动消失。
          persist: false,
          action: SnackBarAction(
            label: '打开',
            onPressed: () async {
              // open_filex 的原生端未注册时会抛 MissingPluginException，
              // 必须冷重启 App 才能注册；此处兜底捕获，避免崩溃并提示路径。
              try {
                final res = await OpenFilex.open(path);
                if (res.type != ResultType.done && mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('本机未安装 PDF 阅读器，文件已存于：$path')),
                  );
                }
              } catch (e) {
                if (!mounted) return;
                ScaffoldMessenger.of(
                  context,
                ).showSnackBar(SnackBar(content: Text('无法打开，文件已存于：$path')));
              }
            },
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('生成失败：$e')));
    }
  }

  Future<void> _exportData() async {
    try {
      final file = await ExportService.exportCsv(CycleService.instance.logs);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('已导出 ${CycleService.instance.logs.length} 条记录'),
            persist: false,
            action: SnackBarAction(
              label: '打开',
              onPressed: () => _openFile(file.path),
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('导出失败：$e')));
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
        title: const Text('导出路径'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SelectableText(path, style: const TextStyle(fontSize: 13)),
            const SizedBox(height: 10),
            const Text(
              '文件位于应用专属目录。可通过系统文件管理器的“分享/另存”导出到其他位置。',
              style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('关闭'),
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
        title: const Text('从 CSV 导入'),
        content: SizedBox(
          width: double.maxFinite,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 420),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (files.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 16),
                      child: Text(
                        '暂无可导入的 CSV 文件，请先导出数据。',
                        style: TextStyle(
                          fontSize: 13,
                          color: AppColors.textSecondary,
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
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('关闭'),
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
      _showMessage('CSV 解析失败：$e');
      return;
    }
    if (logs.isEmpty) {
      _showMessage('CSV 中没有可导入的记录');
      return;
    }
    if (!mounted) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('导入 CSV'),
        content: Text('将合并导入 ${logs.length} 条记录，同日期记录会被覆盖。确定继续？'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('导入'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      final count = await CycleService.instance.importLogs(logs);
      _showMessage('已导入 $count 条记录');
    } catch (e) {
      _showMessage('导入失败：$e');
    }
  }

  Future<void> _openBackupDialog() async {
    final backups = await ExportService.listBackups();
    if (!mounted) return;
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('本地备份与恢复'),
        content: SizedBox(
          width: double.maxFinite,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 420),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ListTile(
                    leading: const Icon(
                      Icons.file_upload_outlined,
                      color: AppColors.sage,
                    ),
                    title: const Text('备份全部数据', style: TextStyle(fontSize: 14)),
                    subtitle: const Text(
                      '含记录与偏好设置 (JSON)',
                      style: TextStyle(fontSize: 12),
                    ),
                    onTap: () {
                      Navigator.pop(context);
                      _backupData();
                    },
                  ),
                  const Divider(),
                  const Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      '从备份恢复',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  if (backups.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 8),
                      child: Text(
                        '暂无备份文件',
                        style: TextStyle(
                          fontSize: 13,
                          color: AppColors.textSecondary,
                        ),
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
                    title: const Text(
                      '从 CSV 导入',
                      style: TextStyle(fontSize: 14),
                    ),
                    subtitle: const Text(
                      '选择已导出的 CSV 并合并记录',
                      style: TextStyle(fontSize: 12),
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
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('关闭'),
          ),
        ],
      ),
    );
  }

  Future<void> _clearAllData() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('清空全部数据'),
        content: const Text(
          '将删除所有经期记录与偏好设置，并取消本地提醒。'
          '此操作不可恢复，建议先在「本地备份与恢复」中导出备份。',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('取消'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.roseDeep),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('确认清空'),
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
      ).showSnackBar(SnackBar(content: Text('清空失败：$e')));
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
            content: const Text('已生成完整备份'),
            persist: false,
            action: SnackBarAction(
              label: '路径',
              onPressed: () => _showPath(file.path),
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('备份失败：$e')));
      }
    }
  }

  Future<void> _restoreBackup(File file) async {
    (CycleSettings, List<DailyLog>)? parsed;
    try {
      parsed = await ExportService.importBackup(file);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('文件无法解析：$e')));
      }
      return;
    }
    final settings = parsed.$1;
    final logs = parsed.$2;
    if (!mounted) return;
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('恢复备份'),
        content: Text(
          '将覆盖当前偏好设置，并合并导入 ${logs.length} 条记录。'
          '恢复前会自动备份当前数据。确定继续？',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('取消'),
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
                    SnackBar(content: Text('已恢复：设置 + ${logs.length} 条记录')),
                  );
                }
              } catch (e) {
                if (!mounted) return;
                ScaffoldMessenger.of(
                  context,
                ).showSnackBar(SnackBar(content: Text('恢复失败：$e')));
              }
            },
            child: const Text('恢复'),
          ),
        ],
      ),
    );
  }

  Widget _buildSliderRow({
    required int value,
    required int min,
    required int max,
    required String unit,
    required ValueChanged<int> onChanged,
    VoidCallback? onChangeEnd,
  }) {
    return Row(
      children: [
        Expanded(
          child: Slider(
            value: value.toDouble(),
            min: min.toDouble(),
            max: max.toDouble(),
            divisions: max - min,
            activeColor: AppColors.rosePrimary,
            inactiveColor: AppColors.roseSoft,
            label: '$value$unit',
            onChanged: (v) => onChanged(v.round()),
            onChangeEnd: onChangeEnd == null ? null : (_) => onChangeEnd(),
          ),
        ),
        const SizedBox(width: 10),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: AppColors.roseSoft,
            borderRadius: BorderRadius.circular(100),
          ),
          child: Text(
            '$value$unit',
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: AppColors.roseDeep,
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
    return Row(
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: color, size: 18),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
              Text(
                subtitle,
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
        Switch(
          value: value,
          onChanged: onChanged,
          activeThumbColor: AppColors.rosePrimary,
          activeTrackColor: AppColors.rosePrimary.withValues(alpha: 0.4),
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
      setState(() => _error = widget.requireSix ? '请输入 6 位数字' : '至少 4 位数字');
      return;
    }
    if (widget.confirm && pin != _second.text) {
      setState(() => _error = '两次输入不一致');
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
        children: [
          TextField(
            controller: _first,
            autofocus: true,
            obscureText: true,
            keyboardType: TextInputType.number,
            maxLength: 6,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            decoration: InputDecoration(hintText: widget.hint, counterText: ''),
            onSubmitted: widget.confirm ? null : (_) => _submit(),
          ),
          if (widget.confirm) ...[
            const SizedBox(height: 8),
            TextField(
              controller: _second,
              obscureText: true,
              keyboardType: TextInputType.number,
              maxLength: 6,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: const InputDecoration(
                hintText: '再次输入',
                counterText: '',
              ),
              onSubmitted: (_) => _submit(),
            ),
          ],
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                _error!,
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.rosePrimary,
                ),
              ),
            ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('取消'),
        ),
        FilledButton(
          onPressed: _submit,
          child: Text(widget.confirm ? '保存' : '继续'),
        ),
      ],
    );
  }
}

class _SettingsTile {
  final IconData icon;
  final Color iconColor;
  final Color bgColor;
  final String title;
  final String subtitle;
  final Widget trailing;
  final VoidCallback? onTap;
  _SettingsTile({
    required this.icon,
    required this.iconColor,
    required this.bgColor,
    required this.title,
    required this.subtitle,
    required this.trailing,
    this.onTap,
  });
}
