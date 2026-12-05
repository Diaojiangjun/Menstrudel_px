import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import '../l10n/labels.dart';
import '../l10n/l10n.dart';
import '../models/cycle_models.dart';
import '../services/cycle_service.dart';
import '../services/storage_service.dart';
import '../theme/app_theme.dart';
import '../theme/design_tokens.dart';
import '../widgets/animations.dart';

class LogScreen extends StatefulWidget {
  final DateTime? date;
  final int initialTab;
  const LogScreen({super.key, this.date, this.initialTab = 0});

  @override
  State<LogScreen> createState() => _LogScreenState();
}

class _LogScreenState extends State<LogScreen>
    with SingleTickerProviderStateMixin {
  final StorageService _storage = StorageService();
  late TabController _tabController;
  late DateTime _date;

  FlowRate _flow = FlowRate.none;
  PainLevel _painLevel = PainLevel.none;
  final Set<String> _moods = {};
  final Set<String> _symptoms = {};

  /// 症状强度：标签 → 1 轻 / 2 中 / 3 重。
  final Map<String, int> _symptomIntensity = {};
  final _noteController = TextEditingController();
  final _weightController = TextEditingController();
  final _bbtController = TextEditingController();
  final _sleepController = TextEditingController();

  /// 备孕观察项（可选）。
  bool _clots = false;
  CervicalMucus? _cervicalMucus;
  LhTest? _lhTest;

  /// 保存中：防止快速双击造成重复写入与重复 pop。
  bool _saving = false;

  /// 当前日期是否已有记录，用于显示删除入口。
  bool _hasExisting = false;

  @override
  void initState() {
    super.initState();
    _date = widget.date ?? DateTime.now();
    _tabController = TabController(
      length: 5,
      vsync: this,
      initialIndex: widget.initialTab.clamp(0, 4),
    );
    _loadExisting();
  }

  @override
  void dispose() {
    _noteController.dispose();
    _weightController.dispose();
    _bbtController.dispose();
    _sleepController.dispose();
    super.dispose();
  }

  void _loadExisting() {
    final log = CycleService.instance.getLog(_date);
    if (log == null) {
      // 新记录不沿用历史流量 / 痛感：此前只补记情绪或症状时，也会把上次的
      // 流量、痛感静默写入，污染周期与图表数据。打开「正在经期」开关时
      // 仍会自动选中中等流量。
      _flow = FlowRate.none;
      _painLevel = PainLevel.none;
      return;
    }
    _hasExisting = true;
    _flow = log.flow;
    _painLevel = log.painLevel;
    _moods.addAll(log.moods);
    _symptoms.addAll(log.symptoms);
    _symptomIntensity.addAll(log.symptomIntensity);
    _noteController.text = log.note ?? '';
    _weightController.text = log.weight?.toString() ?? '';
    _bbtController.text = log.bbt?.toString() ?? '';
    _sleepController.text = log.sleepHours?.toString() ?? '';
    _clots = log.clots;
    _cervicalMucus = log.cervicalMucus;
    _lhTest = log.lhTest;
    setState(() {});
  }

  Future<void> _deleteLog() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(tr('删除这一天的记录')),
        content: Text(tr('删除后无法恢复，确定继续？')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(tr('取消')),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.of(context).accentDeep,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(tr('删除')),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await CycleService.instance.deleteLog(_date);
    if (mounted) Navigator.pop(context, true);
  }

  Future<void> _save() async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      final weightText = _weightController.text.trim();
      final weight = double.tryParse(weightText);
      final bbt = double.tryParse(_bbtController.text.trim());
      final sleepHours = double.tryParse(_sleepController.text.trim());
      final log = DailyLog(
        date: _date,
        flow: _flow,
        painLevel: _painLevel,
        moods: _moods,
        symptoms: _symptoms,
        symptomIntensity: <String, int>{
          for (final s in _symptoms) s: _symptomIntensity[s] ?? 1,
        },
        weight: weight,
        note: _noteController.text.isEmpty ? null : _noteController.text,
        clots: _clots,
        bbt: bbt,
        sleepHours: sleepHours,
        cervicalMucus: _cervicalMucus,
        lhTest: _lhTest,
      );
      await CycleService.instance.saveLog(log);
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(tr('保存失败，请重试'))));
    }
  }

  /// 标题日期：中文用「12月5日 星期五」，英文用「Fri, Dec 5」。
  String _formatTitleDate() {
    final locale = L10n.localeTag;
    if (locale.startsWith('en')) {
      return DateFormat.MMMEd(locale).format(_date);
    }
    return DateFormat('M月d日 EEEE', locale).format(_date);
  }

  @override
  Widget build(BuildContext context) {
    final tabs = TabBar(
      controller: _tabController,
      // 首尾留出页边距，避免选中胶囊贴死屏幕边缘。
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.pageH,
        0,
        AppSpacing.pageH,
        AppSpacing.sp8,
      ),
      indicator: BoxDecoration(
        color: AppColors.of(context).rosePrimary,
        borderRadius: AppRadius.circular(context, AppRadiusToken.pill),
      ),
      indicatorSize: TabBarIndicatorSize.tab,
      labelColor: AppColors.of(context).onPrimary,
      unselectedLabelColor: AppColors.of(context).textSecondary,
      labelStyle: const TextStyle(
        fontWeight: FontWeight.w600,
        fontSize: AppTypography.caption,
      ),
      dividerColor: Colors.transparent,
      tabs: [
        Tab(icon: const Icon(Icons.water_drop_outlined), text: tr('经期')),
        Tab(icon: const Icon(Icons.tune_outlined), text: tr('流量')),
        Tab(icon: const Icon(Icons.healing_outlined), text: tr('痛感')),
        Tab(icon: const Icon(Icons.emoji_emotions_outlined), text: tr('情绪')),
        Tab(icon: const Icon(Icons.medical_information_outlined), text: tr('症状')),
      ],
    );
    return Scaffold(
      backgroundColor: AppColors.of(context).bgPage,
      appBar: AppBar(
        backgroundColor: AppColors.of(context).bgPage,
        elevation: 0,
        // 平板横屏标题居中，与限宽内容保持视觉中线一致；手机保持左对齐。
        centerTitle: AppLayout.isWide(context),
        leading: IconButton(
          icon: Icon(Icons.close, color: AppColors.of(context).textPrimary),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(_formatTitleDate()),
        actions: [
          if (_hasExisting)
            IconButton(
              tooltip: tr('删除记录'),
              icon: Icon(
                Icons.delete_outline,
                color: AppColors.of(context).textSecondary,
              ),
              onPressed: _deleteLog,
            ),
        ],
        // 平板横屏：Tab 栏与表单/保存按钮统一限制在阅读宽度内。
        bottom: PreferredSize(
          preferredSize: Size.fromHeight(tabs.preferredSize.height),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: AppLayout.readingMaxWidth,
              ),
              child: tabs,
            ),
          ),
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: AppLayout.readingMaxWidth,
                ),
                child: TabBarView(
                  controller: _tabController,
                  children: [
                    _buildPeriodTab(),
                    _buildFlowTab(),
                    _buildPainTab(),
                    _buildMoodTab(),
                    _buildSymptomTab(),
                  ],
                ),
              ),
            ),
          ),
          SafeArea(
            top: false,
            child: Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: AppLayout.readingMaxWidth,
                ),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.pageH,
                    AppSpacing.sp12,
                    AppSpacing.pageH,
                    AppSpacing.sp20,
                  ),
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: AppRadius.circular(
                        context,
                        AppRadiusToken.md,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.rosePrimary.withValues(alpha: 0.25),
                          blurRadius: 20,
                          offset: const Offset(0, 8),
                          spreadRadius: -4,
                        ),
                      ],
                    ),
                    child: FilledButton(
                      onPressed: _saving ? null : _save,
                      child: _saving
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : Text(tr('保存')),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPeriodTab() {
    final isOn = _flow != FlowRate.none;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.pageH),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionTitle(tr('今天来月经了吗？')),
          _toggleCard(
            label: tr('正在经期'),
            value: isOn,
            onChanged: (v) =>
                setState(() => _flow = v ? FlowRate.medium : FlowRate.none),
          ),
          if (isOn) ...[
            const SizedBox(height: AppSpacing.sp20),
            _sectionTitle(tr('流量强度')),
            _flowSegment(),
          ],
        ],
      ),
    );
  }

  Widget _buildFlowTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.pageH),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionTitle(tr('流量强度')),
          _flowSegment(),
          const SizedBox(height: AppSpacing.sp24),
          _sectionTitle(tr('备注')),
          const SizedBox(height: AppSpacing.sp8),
          TextField(
            controller: _noteController,
            maxLines: 4,
            decoration: InputDecoration(
              hintText: tr('写点什么（可选）'),
              filled: true,
              fillColor: AppColors.of(context).bgCard,
              border: OutlineInputBorder(
                borderRadius: AppRadius.circular(context, AppRadiusToken.md),
                borderSide: BorderSide.none,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _flowSegment() {
    final flows = FlowRate.periodFlows;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.sp4),
      decoration: BoxDecoration(
        color: AppColors.of(context).bgCard,
        borderRadius: AppRadius.circular(context, AppRadiusToken.md),
        border: Border.all(color: AppColors.of(context).borderSubtle),
      ),
      child: Row(
        children: flows.map((f) {
          final active = _flow == f;
          return Expanded(
            child: AppPressable(
              pressedScale: 0.95,
              onTap: () => setState(() => _flow = f),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.sp12),
                decoration: BoxDecoration(
                  color: active ? f.color : Colors.transparent,
                  borderRadius: AppRadius.circular(context, AppRadiusToken.sm),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.water_drop,
                      size: AppIconSize.sm,
                      color: active ? Colors.white : f.color,
                    ),
                    const SizedBox(height: AppSpacing.sp2),
                    Text(
                      f.l10nLabel,
                      style: TextStyle(
                        color: active
                            ? Colors.white
                            : AppColors.of(context).textPrimary,
                        fontWeight: FontWeight.w600,
                        fontSize: AppTypography.caption,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildPainTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.pageH),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionTitle(tr('痛感等级')),
          const SizedBox(height: AppSpacing.sp8),
          Text(
            tr('痛感：{level}', {'level': _painLevel.l10nLabel}),
            style: TextStyle(
              fontSize: AppTypography.body,
              color: AppColors.of(context).textSecondary,
            ),
          ),
          const SizedBox(height: AppSpacing.sp20),
          Wrap(
            spacing: AppSpacing.sp12,
            runSpacing: AppSpacing.sp12,
            children: PainLevel.values.map((p) {
              final selected = _painLevel == p;
              return AppPressable(
                pressedScale: 0.93,
                onTap: () => setState(() => _painLevel = p),
                child: Container(
                  width: AppHitArea.avatarTap,
                  height: AppHitArea.avatarTap,
                  decoration: BoxDecoration(
                    color: selected
                        ? AppColors.rosePrimary
                        : AppColors.of(context).bgCard,
                    borderRadius: AppRadius.circular(
                      context,
                      AppRadiusToken.md,
                    ),
                    border: Border.all(
                      color: selected
                          ? AppColors.rosePrimary
                          : AppColors.of(context).borderSubtle,
                    ),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        p.icon,
                        size: AppIconSize.lg,
                        color: selected
                            ? Colors.white
                            : AppColors.of(context).textSecondary,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        p.l10nLabel,
                        style: TextStyle(
                          fontSize: AppTypography.micro,
                          fontWeight: FontWeight.w500,
                          color: selected
                              ? Colors.white
                              : AppColors.of(context).textPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildMoodTab() {
    final options = <String>[
      ...Mood.values.map((m) => m.label),
      ..._storage.getSettings().customMoods,
    ];
    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.pageH),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionTitle(tr('今天的情绪')),
          const SizedBox(height: AppSpacing.sp12),
          Wrap(
            spacing: AppSpacing.sp12,
            runSpacing: AppSpacing.sp12,
            children: [
              ...options.map(
                (label) => _tagChip(
                  tr(label),
                  selected: _moods.contains(label),
                  onTap: () => setState(() {
                    if (_moods.contains(label)) {
                      _moods.remove(label);
                    } else {
                      _moods.add(label);
                    }
                  }),
                ),
              ),
              _addCustomChip(tr('情绪'), (text) {
                final s = _storage.getSettings();
                final list = List<String>.from(s.customMoods);
                if (!list.contains(text)) list.add(text);
                s.customMoods = list;
                _storage.saveSettings(s);
                setState(() => _moods.add(text));
              }),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSymptomTab() {
    final options = <String>[
      ...Symptom.values.map((s) => s.label),
      ..._storage.getSettings().customSymptoms,
    ];
    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.pageH),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionTitle(tr('身体症状')),
          const SizedBox(height: AppSpacing.sp12),
          Wrap(
            spacing: AppSpacing.sp12,
            runSpacing: AppSpacing.sp12,
            children: [
              ...options.map(
                (label) => _tagChip(
                  tr(label),
                  selected: _symptoms.contains(label),
                  onTap: () => setState(() {
                    if (_symptoms.contains(label)) {
                      _symptoms.remove(label);
                      _symptomIntensity.remove(label);
                    } else {
                      _symptoms.add(label);
                      _symptomIntensity.putIfAbsent(label, () => 1);
                    }
                  }),
                ),
              ),
              _addCustomChip(tr('症状'), (text) {
                final s = _storage.getSettings();
                final list = List<String>.from(s.customSymptoms);
                if (!list.contains(text)) list.add(text);
                s.customSymptoms = list;
                _storage.saveSettings(s);
                setState(() {
                  _symptoms.add(text);
                  _symptomIntensity.putIfAbsent(text, () => 1);
                });
              }),
            ],
          ),
          if (_symptoms.isNotEmpty) ...<Widget>[
            const SizedBox(height: AppSpacing.sp20),
            _sectionTitle(tr('症状强度')),
            const SizedBox(height: AppSpacing.sp4),
            Text(
              tr('1 轻 · 2 中 · 3 重'),
              style: TextStyle(
                fontSize: AppTypography.caption,
                color: AppColors.of(context).textSecondary,
              ),
            ),
            const SizedBox(height: AppSpacing.sp8),
            for (final label in _symptoms.toList()..sort())
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.sp8),
                child: Row(
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        tr(label),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: AppTypography.bodySm,
                          color: AppColors.of(context).textPrimary,
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sp8),
                    SegmentedButton<int>(
                      segments: <ButtonSegment<int>>[
                        ButtonSegment<int>(value: 1, label: Text(tr('轻'))),
                        ButtonSegment<int>(value: 2, label: Text(tr('中'))),
                        ButtonSegment<int>(value: 3, label: Text(tr('重'))),
                      ],
                      showSelectedIcon: false,
                      selected: <int>{_symptomIntensity[label] ?? 1},
                      onSelectionChanged: (selected) => setState(
                        () => _symptomIntensity[label] = selected.first,
                      ),
                    ),
                  ],
                ),
              ),
          ],
          const SizedBox(height: AppSpacing.sp24),
          _sectionTitle(tr('体重（可选）')),
          const SizedBox(height: AppSpacing.sp8),
          _buildNumberField(
            controller: _weightController,
            hint: tr('例如 52.5'),
            suffix: 'kg',
            allow: RegExp(r'^\d+\.?\d{0,1}'),
          ),
          const SizedBox(height: AppSpacing.sp24),
          _sectionTitle(tr('备孕与身体指标（可选）')),
          const SizedBox(height: AppSpacing.sp8),
          _buildNumberField(
            controller: _bbtController,
            hint: tr('基础体温，例如 36.6'),
            suffix: '℃',
            allow: RegExp(r'^\d{0,2}\.?\d{0,2}'),
          ),
          const SizedBox(height: AppSpacing.sp12),
          _buildNumberField(
            controller: _sleepController,
            hint: tr('睡眠时长，例如 7.5'),
            suffix: tr('小时'),
            allow: RegExp(r'^\d{0,2}\.?\d{0,1}'),
          ),
          const SizedBox(height: AppSpacing.sp16),
          _sectionTitle(tr('宫颈粘液')),
          const SizedBox(height: AppSpacing.sp8),
          Wrap(
            spacing: AppSpacing.sp12,
            runSpacing: AppSpacing.sp12,
            children: CervicalMucus.values
                .map(
                  (m) => _tagChip(
                    m.l10nLabel,
                    selected: _cervicalMucus == m,
                    onTap: () => setState(
                      () => _cervicalMucus = _cervicalMucus == m ? null : m,
                    ),
                  ),
                )
                .toList(),
          ),
          const SizedBox(height: AppSpacing.sp16),
          _sectionTitle(tr('排卵试纸')),
          const SizedBox(height: AppSpacing.sp8),
          Wrap(
            spacing: AppSpacing.sp12,
            runSpacing: AppSpacing.sp12,
            children: LhTest.values
                .map(
                  (t) => _tagChip(
                    t.l10nLabel,
                    selected: _lhTest == t,
                    onTap: () =>
                        setState(() => _lhTest = _lhTest == t ? null : t),
                  ),
                )
                .toList(),
          ),
          const SizedBox(height: AppSpacing.sp16),
          _sectionTitle(tr('经期观察')),
          const SizedBox(height: AppSpacing.sp8),
          Wrap(
            spacing: AppSpacing.sp12,
            runSpacing: AppSpacing.sp12,
            children: <Widget>[
              _tagChip(
                tr('有血块'),
                selected: _clots,
                onTap: () => setState(() => _clots = !_clots),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// 数值输入框（体重 / BBT / 睡眠共用样式）。
  Widget _buildNumberField({
    required TextEditingController controller,
    required String hint,
    required String suffix,
    required RegExp allow,
  }) {
    return TextField(
      controller: controller,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      inputFormatters: [FilteringTextInputFormatter.allow(allow)],
      decoration: InputDecoration(
        hintText: hint,
        suffixText: suffix,
        filled: true,
        fillColor: AppColors.of(context).bgCard,
        border: OutlineInputBorder(
          borderRadius: AppRadius.circular(context, AppRadiusToken.md),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }

  /// 通用标签 chip（情绪/症状共用），选中态用主色。
  Widget _tagChip(
    String label, {
    required bool selected,
    required VoidCallback onTap,
  }) {
    return FilterChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onTap(),
      selectedColor: AppColors.rosePrimary,
      backgroundColor: AppColors.of(context).bgCard,
      checkmarkColor: Colors.white,
      labelStyle: TextStyle(
        color: selected ? Colors.white : AppColors.of(context).textPrimary,
        fontWeight: FontWeight.w500,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: AppRadius.circular(context, AppRadiusToken.pill),
        side: BorderSide(
          color: selected
              ? AppColors.rosePrimary
              : AppColors.of(context).borderSubtle,
        ),
      ),
    );
  }

  /// 「＋ 自定义」虚线 chip：弹窗输入并回调写入设置。
  Widget _addCustomChip(String kind, ValueChanged<String> onAdd) {
    return ActionChip(
      label: Text(
        tr('＋ 自定义{kind}', {'kind': kind}),
        style: TextStyle(
          color: AppColors.of(context).textSecondary,
          fontSize: AppTypography.bodySm,
        ),
      ),
      onPressed: () async {
        final ctrl = TextEditingController();
        final text = await showDialog<String>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: Text(tr('添加自定义{kind}', {'kind': kind})),
            content: TextField(
              controller: ctrl,
              autofocus: true,
              maxLength: 10,
              decoration: InputDecoration(
                hintText: tr('输入{kind}名称', {'kind': kind}),
                filled: true,
                fillColor: AppColors.of(context).bgCard,
                border: OutlineInputBorder(
                  borderRadius: AppRadius.circular(context, AppRadiusToken.sm),
                  borderSide: BorderSide.none,
                ),
              ),
              onSubmitted: (v) => Navigator.pop(ctx, v.trim()),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: Text(tr('取消')),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(ctx, ctrl.text.trim()),
                child: Text(tr('添加')),
              ),
            ],
          ),
        );
        if (text != null && text.isNotEmpty) onAdd(text);
      },
      backgroundColor: AppColors.of(context).bgCard,
      shape: RoundedRectangleBorder(
        borderRadius: AppRadius.circular(context, AppRadiusToken.pill),
        side: BorderSide(color: AppColors.of(context).borderSubtle),
      ),
    );
  }

  Widget _sectionTitle(String text) => Text(
    text,
    style: TextStyle(
      fontSize: AppTypography.h2,
      fontWeight: FontWeight.w600,
      color: AppColors.of(context).textPrimary,
    ),
  );

  Widget _toggleCard({
    required String label,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return Container(
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sp16,
        vertical: AppSpacing.sp12,
      ),
      decoration: BoxDecoration(
        color: value
            ? AppColors.of(context).roseSoft
            : AppColors.of(context).bgCard,
        borderRadius: AppRadius.circular(context, AppRadiusToken.md),
        border: Border.all(
          color: value
              ? AppColors.rosePrimary.withValues(alpha: 0.35)
              : AppColors.of(context).borderSubtle,
        ),
      ),
      child: Row(
        children: [
          Icon(
            Icons.water_drop_outlined,
            size: AppIconSize.lg,
            color: value
                ? AppColors.rosePrimary
                : AppColors.of(context).textSecondary,
          ),
          const SizedBox(width: AppSpacing.sp12),
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                fontSize: AppTypography.body,
                fontWeight: FontWeight.w600,
                color: value
                    ? AppColors.rosePrimary
                    : AppColors.of(context).textPrimary,
              ),
            ),
          ),
          Switch(
            value: value,
            onChanged: onChanged,
            activeThumbColor: AppColors.rosePrimary,
            activeTrackColor: AppColors.rosePrimary.withValues(alpha: 0.4),
          ),
        ],
      ),
    );
  }
}
