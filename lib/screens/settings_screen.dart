import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:home_widget/home_widget.dart';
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
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _storage = StorageService();
  final _auth = AuthService();

  Future<void> _saveSettings(CycleSettings s) async {
    await CycleService.instance.updateSettings(s);
    if (mounted) setState(() {});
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
              const Text(
                '设置',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
              ),
              const SizedBox(height: 16),
              _buildProfileCard(settings),
              const SizedBox(height: 16),
              _buildReminderCard(settings),
              const SizedBox(height: 16),
              _buildWidgetCard(),
              const SizedBox(height: 16),
              _buildSettingsGroup([
                _SettingsTile(
                  icon: Icons.fingerprint,
                  iconColor: AppColors.rosePrimary,
                  bgColor: AppColors.roseSoft,
                  title: '指纹 / 面容锁',
                  subtitle: '解锁时验证身份',
                  trailing: Switch(
                    value: settings.useBiometricLock,
                    onChanged: _updateBiometric,
                    activeThumbColor: AppColors.rosePrimary,
                    activeTrackColor: AppColors.rosePrimary.withValues(alpha: 0.4),
                  ),
                ),
                _SettingsTile(
                  icon: Icons.pin_outlined,
                  iconColor: AppColors.periwinkle,
                  bgColor: AppColors.periwinkleSoft,
                  title: '数字密码',
                  subtitle: '备用解锁方式',
                  trailing: TextButton(
                    onPressed: _setPin,
                    child: const Text('设置', style: TextStyle(color: AppColors.rosePrimary)),
                  ),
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
                  trailing: const Icon(Icons.chevron_right, color: AppColors.textTertiary),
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
                  trailing: const Icon(Icons.chevron_right, color: AppColors.textTertiary),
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
                  trailing: const Icon(Icons.chevron_right, color: AppColors.textTertiary),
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
                  trailing: const Icon(Icons.chevron_right, color: AppColors.textTertiary),
                  onTap: _openBackupDialog,
                ),
                _SettingsTile(
                  icon: Icons.download_outlined,
                  iconColor: AppColors.sage,
                  bgColor: const Color(0xFFEFF7F2),
                  title: '导出数据',
                  subtitle: 'CSV 文件',
                  trailing: const Icon(Icons.chevron_right, color: AppColors.textTertiary),
                  onTap: _exportData,
                ),
                _SettingsTile(
                  icon: Icons.picture_as_pdf_outlined,
                  iconColor: AppColors.roseDeep,
                  bgColor: AppColors.roseSoft,
                  title: '导出周期报告',
                  subtitle: '生成 PDF，可分享给医生',
                  trailing: const Icon(Icons.chevron_right, color: AppColors.textTertiary),
                  onTap: _exportPdf,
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
                  trailing: const Icon(Icons.chevron_right, color: AppColors.textTertiary),
                  onTap: _reOnboard,
                ),
                _SettingsTile(
                  icon: Icons.privacy_tip_outlined,
                  iconColor: AppColors.rosePrimary,
                  bgColor: AppColors.roseSoft,
                  title: '隐私说明',
                  subtitle: '数据仅存储在本地',
                  trailing: const Icon(Icons.chevron_right, color: AppColors.textTertiary),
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
                  trailing: const Icon(Icons.chevron_right, color: AppColors.textTertiary),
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
    final name = (settings.username?.isEmpty ?? true) ? '你' : settings.username!;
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
              child: const Icon(Icons.person, color: AppColors.rosePrimary, size: 28),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
                  ),
                  const SizedBox(height: 2),
                  ListenableBuilder(
                    listenable: CycleService.instance,
                    builder: (context, _) => Text(
                      '已记录 ${CycleService.instance.logs.length} 天 · 点击修改昵称',
                      style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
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
    final controller = TextEditingController(text: _storage.getSettings().username ?? '');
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
            contentPadding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
          ),
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('取消')),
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
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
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
              settings.reminderEnabled = v;
              if (v) await NotificationService.instance.requestPermission();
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
                  _saveSettings(settings);
                },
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
              settings.fertilityReminderEnabled = v;
              if (v) await NotificationService.instance.requestPermission();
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
              settings.periodDayReminderEnabled = v;
              if (v) await NotificationService.instance.requestPermission();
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
              settings.ovulationReminderEnabled = v;
              if (v) await NotificationService.instance.requestPermission();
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
              settings.pmsReminderEnabled = v;
              if (v) await NotificationService.instance.requestPermission();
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
              settings.dailyTipReminderEnabled = v;
              if (v) await NotificationService.instance.requestPermission();
              _saveSettings(settings);
            },
          ),
        ],
      ),
    );
  }

  Widget _buildWidgetCard() {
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
            '桌面小组件',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            '把周期进度放到手机桌面，随时一眼看到',
            style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: FilledButton.tonalIcon(
              onPressed: _pinWidget,
              icon: const Icon(Icons.widgets_outlined),
              label: const Text('添加到主屏幕'),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _pinWidget() async {
    try {
      await HomeWidget.requestPinWidget(
        androidName: 'HomeScreenWidgetProvider',
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('已发送添加请求，按提示完成即可；若无可添加，请长按桌面手动添加 知序 小组件'),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('添加失败：$e')),
      );
    }
  }

  Widget _buildSettingsGroup(List<_SettingsTile> tiles) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.bgCard,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        children: tiles.asMap().entries.map((e) {
          final tile = e.value;
          return Column(
            children: [
              ListTile(
                leading: Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(color: tile.bgColor, borderRadius: BorderRadius.circular(12)),
                  child: Icon(tile.icon, color: tile.iconColor, size: 18),
                ),
                title: Text(tile.title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
                subtitle: Text(tile.subtitle, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                trailing: tile.trailing,
                onTap: tile.onTap,
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              ),
              if (e.key < tiles.length - 1)
                const Divider(indent: 64, height: 1, color: AppColors.borderSubtle),
            ],
          );
        }).toList(),
      ),
    );
  }

  Future<void> _updateBiometric(bool value) async {
    final settings = _storage.getSettings();
    if (value && !await _auth.canCheckBiometrics()) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('当前设备未设置生物识别')),
      );
      return;
    }
    settings.useBiometricLock = value;
    await _storage.saveSettings(settings);
    if (mounted) setState(() {});
  }

  void _setPin() {
    final controller = TextEditingController();
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('设置数字密码'),
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          maxLength: 6,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          decoration: const InputDecoration(hintText: '4-6 位数字'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('取消')),
          FilledButton(
            onPressed: () async {
              final pin = controller.text;
              if (pin.length < 4) return;
              final settings = _storage.getSettings();
              settings.pinCode = pin;
              settings.usePinLock = true;
              await _storage.saveSettings(settings);
              if (mounted) {
                Navigator.pop(context);
                setState(() {});
              }
            },
            child: const Text('保存'),
          ),
        ],
      ),
    );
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
          decoration: const InputDecoration(hintText: '例如 162', suffixText: 'cm'),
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
              settings.heightCm =
                  (v != null && v >= 120 && v <= 220) ? v.toDouble() : null;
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
              Text('$value 天', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: AppColors.rosePrimary)),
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
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('取消')),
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
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('取消')),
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
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('无法打开，文件已存于：$path')),
                );
              }
            },
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('生成失败：$e')),
      );
    }
  }

  Future<void> _exportData() async {
    try {
      final file = await ExportService.exportCsv(CycleService.instance.logs);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('已导出 ${CycleService.instance.logs.length} 条记录'),
            action: SnackBarAction(
              label: '路径',
              onPressed: () => _showPath(file.path),
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('导出失败：$e')),
        );
      }
    }
  }

  void _showPath(String path) {
    if (!mounted) return;
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('导出路径'),
        content: SelectableText(path, style: const TextStyle(fontSize: 13)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('关闭')),
        ],
      ),
    );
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
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.file_upload_outlined, color: AppColors.sage),
                title: const Text('备份全部数据', style: TextStyle(fontSize: 14)),
                subtitle: const Text('含记录与偏好设置 (JSON)', style: TextStyle(fontSize: 12)),
                onTap: () {
                  Navigator.pop(context);
                  _backupData();
                },
              ),
              const Divider(),
              const Align(
                alignment: Alignment.centerLeft,
                child: Text('从备份恢复',
                    style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
              ),
              const SizedBox(height: 4),
              if (backups.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 8),
                  child: Text('暂无备份文件',
                      style: TextStyle(fontSize: 13, color: AppColors.textSecondary)),
                ),
              ...backups.map((f) => ListTile(
                    leading: const Icon(Icons.file_download_outlined, color: AppColors.lavender),
                    title: Text(f.path.split('/').last,
                        style: const TextStyle(fontSize: 13)),
                    onTap: () async {
                      Navigator.pop(context);
                      await _restoreBackup(f);
                    },
                  )),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('关闭')),
        ],
      ),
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
            action: SnackBarAction(
              label: '路径',
              onPressed: () => _showPath(file.path),
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('备份失败：$e')),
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
          SnackBar(content: Text('文件无法解析：$e')),
        );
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
        content: Text('将覆盖当前偏好设置，并合并导入 ${logs.length} 条记录。确定继续？'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () async {
              Navigator.pop(context);
              await _storage.saveSettings(settings);
              await CycleService.instance.importLogs(logs);
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('已恢复：设置 + ${logs.length} 条记录')),
                );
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
          decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(12)),
          child: Icon(icon, color: color, size: 18),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  )),
              Text(subtitle,
                  style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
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
