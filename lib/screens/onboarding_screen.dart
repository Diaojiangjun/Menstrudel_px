import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/cycle_service.dart';
import '../services/notification_service.dart';
import '../services/storage_service.dart';
import '../theme/app_theme.dart';
import 'lock_screen.dart';

/// 首次启动引导：收集周期偏好与提醒设置，随后进入主流程。
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  late int _cycleLength;
  late int _periodLength;
  late bool _reminderEnabled;
  late int _reminderDaysBefore;
  late bool _fertilityEnabled;
  late bool _biometric;
  final _usernameController = TextEditingController();
  final _heightController = TextEditingController();

  @override
  void initState() {
    super.initState();
    final s = StorageService().getSettings();
    _cycleLength = s.defaultCycleLength;
    _periodLength = s.defaultPeriodLength;
    _reminderEnabled = s.reminderEnabled;
    _reminderDaysBefore = s.reminderDaysBefore;
    _fertilityEnabled = s.fertilityReminderEnabled;
    _biometric = s.useBiometricLock;
    _usernameController.text = s.username ?? '';
    _heightController.text = s.heightCm?.round().toString() ?? '';
  }

  @override
  void dispose() {
    _usernameController.dispose();
    _heightController.dispose();
    super.dispose();
  }

  Future<void> _finish() async {
    final name = _usernameController.text.trim();
    final settings = StorageService().getSettings();
    settings
      ..username = name.isEmpty ? null : name
      ..defaultCycleLength = _cycleLength
      ..defaultPeriodLength = _periodLength
      ..heightCm = (() {
        final h = int.tryParse(_heightController.text.trim());
        return (h != null && h >= 120 && h <= 220) ? h.toDouble() : null;
      })()
      ..reminderEnabled = _reminderEnabled
      ..reminderDaysBefore = _reminderDaysBefore
      ..fertilityReminderEnabled = _fertilityEnabled
      ..useBiometricLock = _biometric
      ..onboardingDone = true;

    if (_reminderEnabled || _fertilityEnabled) {
      await NotificationService.instance.requestPermission();
    }
    await CycleService.instance.updateSettings(settings);

    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const LockScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bgPage,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(22, 28, 22, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHeader(),
              const SizedBox(height: 22),
              _buildNameCard(),
              const SizedBox(height: 14),
              _buildCard(
                title: '平均月经周期',
                hint: '从月经第一天到下次月经前一天',
                child: _buildSliderRow(
                  value: _cycleLength,
                  min: 21,
                  max: 35,
                  unit: '天',
                  onChanged: (v) => setState(() => _cycleLength = v),
                ),
              ),
              const SizedBox(height: 14),
              _buildCard(
                title: '平均经期长度',
                hint: '每次月经持续的天数',
                child: _buildSliderRow(
                  value: _periodLength,
                  min: 3,
                  max: 8,
                  unit: '天',
                  onChanged: (v) => setState(() => _periodLength = v),
                ),
              ),
              const SizedBox(height: 14),
              _buildCard(
                title: '身高（可选）',
                hint: '用于自动计算 BMI，可稍后在设置里修改',
                child: TextField(
                  controller: _heightController,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: const InputDecoration(
                    hintText: '例如 162',
                    suffixText: 'cm',
                    filled: true,
                    fillColor: AppColors.bgMuted,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.all(Radius.circular(16)),
                      borderSide: BorderSide.none,
                    ),
                    contentPadding:
                        EdgeInsets.symmetric(vertical: 14, horizontal: 16),
                  ),
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              const SizedBox(height: 14),
              _buildCard(
                title: '提醒设置',
                hint: '本地通知，全程离线',
                child: Column(
                  children: [
                    _buildToggle(
                      icon: Icons.notifications_outlined,
                      color: AppColors.amber,
                      bg: const Color(0xFFFFF7EF),
                      label: '经期提醒',
                      subtitle: '提前 $_reminderDaysBefore 天通知',
                      value: _reminderEnabled,
                      onChanged: (v) => setState(() => _reminderEnabled = v),
                    ),
                    if (_reminderEnabled)
                      Padding(
                        padding: const EdgeInsets.only(top: 8, bottom: 4),
                        child: _buildSliderRow(
                          value: _reminderDaysBefore,
                          min: 1,
                          max: 7,
                          unit: '天',
                          onChanged: (v) =>
                              setState(() => _reminderDaysBefore = v),
                        ),
                      ),
                    const Divider(height: 18, color: AppColors.borderSubtle),
                    _buildToggle(
                      icon: Icons.favorite_outline,
                      color: AppColors.lavender,
                      bg: const Color(0xFFF5F1F8),
                      label: '易孕期提醒',
                      subtitle: '易孕期开始时提醒',
                      value: _fertilityEnabled,
                      onChanged: (v) => setState(() => _fertilityEnabled = v),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              _buildCard(
                title: '隐私保护',
                hint: '数据只留在这台手机',
                child: _buildToggle(
                  icon: Icons.fingerprint,
                  color: AppColors.rosePrimary,
                  bg: AppColors.roseSoft,
                  label: '指纹 / 面容锁',
                  subtitle: '解锁时验证身份',
                  value: _biometric,
                  onChanged: (v) => setState(() => _biometric = v),
                ),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: _finish,
                  child: const Text('开始使用'),
                ),
              ),
              const SizedBox(height: 10),
              const Center(
                child: Text(
                  '无账号 · 无联网 · 数据不上传',
                  style: TextStyle(fontSize: 11, color: AppColors.textTertiary),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Container(
          width: 64,
          height: 64,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            gradient: const LinearGradient(
              colors: [Color(0xFFF58CA5), AppColors.rosePrimary, AppColors.roseDeep],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          child: const Center(
            child: Icon(Icons.nights_stay, color: Colors.white, size: 32),
          ),
        ),
        const SizedBox(height: 16),
        const Text(
          '欢迎使用 知序',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 4),
        const Text(
          '先告诉 知序 一些你的周期习惯，我们会更懂你',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
        ),
      ],
    );
  }

  Widget _buildNameCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.bgCard,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('怎么称呼你？',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              )),
          const SizedBox(height: 2),
          const Text('用于首页问候，仅保存在本机',
              style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
          const SizedBox(height: 12),
          TextField(
            controller: _usernameController,
            textAlign: TextAlign.center,
            maxLength: 12,
            decoration: InputDecoration(
              counterText: '',
              hintText: '例如：小雅 / 可可',
              hintStyle: const TextStyle(color: AppColors.textTertiary),
              filled: true,
              fillColor: AppColors.bgMuted,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide.none,
              ),
              contentPadding:
                  const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
            ),
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCard({
    required String title,
    required String hint,
    required Widget child,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.bgCard,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              )),
          const SizedBox(height: 2),
          Text(hint,
              style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
          const SizedBox(height: 12),
          child,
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
