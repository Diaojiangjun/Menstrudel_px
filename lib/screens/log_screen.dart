import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import '../models/cycle_models.dart';
import '../services/cycle_service.dart';
import '../services/storage_service.dart';
import '../theme/app_theme.dart';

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
  final _noteController = TextEditingController();
  final _weightController = TextEditingController();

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
    super.dispose();
  }

  void _loadExisting() {
    final log = CycleService.instance.getLog(_date);
    if (log == null) {
      // 智能默认值：无记录时沿用上一次选择的流量 / 痛感，减少重复操作
      final s = _storage.getSettings();
      _flow = s.lastFlowRate ?? FlowRate.none;
      _painLevel = s.lastPainLevel ?? PainLevel.none;
      return;
    }
    _hasExisting = true;
    _flow = log.flow;
    _painLevel = log.painLevel;
    _moods.addAll(log.moods);
    _symptoms.addAll(log.symptoms);
    _noteController.text = log.note ?? '';
    _weightController.text = log.weight?.toString() ?? '';
    setState(() {});
  }

  Future<void> _deleteLog() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('删除这一天的记录'),
        content: const Text('删除后无法恢复，确定继续？'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('取消'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.roseDeep),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('删除'),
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
      final log = DailyLog(
        date: _date,
        flow: _flow,
        painLevel: _painLevel,
        moods: _moods,
        symptoms: _symptoms,
        weight: weight,
        note: _noteController.text.isEmpty ? null : _noteController.text,
      );
      await CycleService.instance.saveLog(log);
      // 记住本次流量 / 痛感，作为下次快捷记录的默认值
      final s = _storage.getSettings();
      s.lastFlowRate = _flow;
      s.lastPainLevel = _painLevel;
      await _storage.saveSettings(s);
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('保存失败，请重试')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bgPage,
      appBar: AppBar(
        backgroundColor: AppColors.bgPage,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.close, color: AppColors.textPrimary),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(DateFormat('M月d日 EEEE', 'zh_CN').format(_date)),
        actions: [
          if (_hasExisting)
            IconButton(
              tooltip: '删除记录',
              icon: const Icon(
                Icons.delete_outline,
                color: AppColors.textSecondary,
              ),
              onPressed: _deleteLog,
            ),
        ],
        bottom: TabBar(
          controller: _tabController,
          indicator: BoxDecoration(
            color: AppColors.rosePrimary,
            borderRadius: BorderRadius.circular(100),
          ),
          indicatorSize: TabBarIndicatorSize.tab,
          labelColor: Colors.white,
          unselectedLabelColor: AppColors.textSecondary,
          labelStyle: const TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: 12,
          ),
          dividerColor: Colors.transparent,
          tabs: const [
            Tab(icon: Icon(Icons.water_drop_outlined), text: '经期'),
            Tab(icon: Icon(Icons.tune_outlined), text: '流量'),
            Tab(icon: Icon(Icons.healing_outlined), text: '痛感'),
            Tab(icon: Icon(Icons.emoji_emotions_outlined), text: '情绪'),
            Tab(icon: Icon(Icons.medical_information_outlined), text: '症状'),
          ],
        ),
      ),
      body: Column(
        children: [
          Expanded(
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
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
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
                      : const Text('保存'),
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
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionTitle('今天来月经了吗？'),
          _toggleCard(
            label: '正在经期',
            value: isOn,
            onChanged: (v) =>
                setState(() => _flow = v ? FlowRate.medium : FlowRate.none),
          ),
          if (isOn) ...[
            const SizedBox(height: 20),
            _sectionTitle('流量强度'),
            _flowSegment(),
          ],
        ],
      ),
    );
  }

  Widget _buildFlowTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionTitle('流量强度'),
          _flowSegment(),
          const SizedBox(height: 24),
          _sectionTitle('备注'),
          const SizedBox(height: 8),
          TextField(
            controller: _noteController,
            maxLines: 4,
            decoration: InputDecoration(
              hintText: '写点什么（可选）',
              filled: true,
              fillColor: AppColors.bgCard,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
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
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.bgCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.borderSubtle),
      ),
      child: Row(
        children: flows.map((f) {
          final active = _flow == f;
          return Expanded(
            child: GestureDetector(
              onTap: () => setState(() => _flow = f),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: BoxDecoration(
                  color: active ? f.color : Colors.transparent,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.water_drop,
                      size: 16,
                      color: active ? Colors.white : f.color,
                    ),
                    const SizedBox(height: 3),
                    Text(
                      f.label,
                      style: TextStyle(
                        color: active ? Colors.white : AppColors.textPrimary,
                        fontWeight: FontWeight.w600,
                        fontSize: 12,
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
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionTitle('痛感等级'),
          const SizedBox(height: 8),
          Text(
            '痛感：${_painLevel.label}',
            style: const TextStyle(
              fontSize: 14,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 20),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: PainLevel.values.map((p) {
              final selected = _painLevel == p;
              return GestureDetector(
                onTap: () => setState(() => _painLevel = p),
                child: Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: selected ? AppColors.rosePrimary : AppColors.bgCard,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: selected
                          ? AppColors.rosePrimary
                          : AppColors.borderSubtle,
                    ),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        p.icon,
                        size: 20,
                        color: selected
                            ? Colors.white
                            : AppColors.textSecondary,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        p.label,
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w500,
                          color: selected
                              ? Colors.white
                              : AppColors.textPrimary,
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
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionTitle('今天的情绪'),
          const SizedBox(height: 12),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              ...options.map(
                (label) => _tagChip(
                  label,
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
              _addCustomChip('情绪', (text) {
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
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionTitle('身体症状'),
          const SizedBox(height: 12),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              ...options.map(
                (label) => _tagChip(
                  label,
                  selected: _symptoms.contains(label),
                  onTap: () => setState(() {
                    if (_symptoms.contains(label)) {
                      _symptoms.remove(label);
                    } else {
                      _symptoms.add(label);
                    }
                  }),
                ),
              ),
              _addCustomChip('症状', (text) {
                final s = _storage.getSettings();
                final list = List<String>.from(s.customSymptoms);
                if (!list.contains(text)) list.add(text);
                s.customSymptoms = list;
                _storage.saveSettings(s);
                setState(() => _symptoms.add(text));
              }),
            ],
          ),
          const SizedBox(height: 24),
          _sectionTitle('体重（可选）'),
          const SizedBox(height: 8),
          TextField(
            controller: _weightController,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'^\d+\.?\d{0,1}')),
            ],
            decoration: InputDecoration(
              hintText: '例如 52.5',
              suffixText: 'kg',
              filled: true,
              fillColor: AppColors.bgCard,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide.none,
              ),
            ),
          ),
        ],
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
      backgroundColor: AppColors.bgCard,
      checkmarkColor: Colors.white,
      labelStyle: TextStyle(
        color: selected ? Colors.white : AppColors.textPrimary,
        fontWeight: FontWeight.w500,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(100),
        side: BorderSide(
          color: selected ? AppColors.rosePrimary : AppColors.borderSubtle,
        ),
      ),
    );
  }

  /// 「＋ 自定义」虚线 chip：弹窗输入并回调写入设置。
  Widget _addCustomChip(String kind, ValueChanged<String> onAdd) {
    return ActionChip(
      label: Text(
        '＋ 自定义$kind',
        style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
      ),
      onPressed: () async {
        final ctrl = TextEditingController();
        final text = await showDialog<String>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: Text('添加自定义$kind'),
            content: TextField(
              controller: ctrl,
              autofocus: true,
              maxLength: 10,
              decoration: InputDecoration(
                hintText: '输入$kind名称',
                filled: true,
                fillColor: AppColors.bgCard,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
              ),
              onSubmitted: (v) => Navigator.pop(ctx, v.trim()),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('取消'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(ctx, ctrl.text.trim()),
                child: const Text('添加'),
              ),
            ],
          ),
        );
        if (text != null && text.isNotEmpty) onAdd(text);
      },
      backgroundColor: AppColors.bgCard,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(100),
        side: BorderSide(color: AppColors.borderSubtle),
      ),
    );
  }

  Widget _sectionTitle(String text) => Text(
    text,
    style: const TextStyle(
      fontSize: 16,
      fontWeight: FontWeight.w600,
      color: AppColors.textPrimary,
    ),
  );

  Widget _toggleCard({
    required String label,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return Container(
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: value ? AppColors.roseSoft : AppColors.bgCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: value
              ? AppColors.rosePrimary.withValues(alpha: 0.35)
              : AppColors.borderSubtle,
        ),
      ),
      child: Row(
        children: [
          Icon(
            Icons.water_drop_outlined,
            size: 20,
            color: value ? AppColors.rosePrimary : AppColors.textSecondary,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: value ? AppColors.rosePrimary : AppColors.textPrimary,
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
