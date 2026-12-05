import 'package:flutter/material.dart';
import '../l10n/l10n.dart';
import '../services/cycle_service.dart';
import '../services/storage_service.dart';
import '../theme/app_theme.dart';
import '../theme/design_tokens.dart';
import '../widgets/ai_glow_fab.dart';
import '../widgets/animations.dart';
import '../widgets/bottom_nav.dart';
import '../widgets/privacy_notice_dialog.dart';
import 'ai_advisor_screen.dart';
import 'calendar_screen.dart';
import 'home_screen.dart';
import 'insights_screen.dart';
import 'settings_screen.dart';
import 'care_screen.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _index = 0;

  /// 已访问过的 Tab；配合 IndexedStack 保留页面状态，同时避免启动时构建全部页面。
  final Set<int> _visited = {0};

  final _screens = const [
    HomeScreen(),
    CalendarScreen(),
    InsightsScreen(),
    CareScreen(),
    SettingsScreen(),
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _maybeShowPrivacy());
  }

  /// 隐私弹窗弹出过就不再重复弹（Tab 切换导致的重建、保存失败都不会重复打扰）。
  bool _privacyPromptShown = false;

  void _maybeShowPrivacy() {
    if (_privacyPromptShown) return;
    final s = StorageService().getSettings();
    if (s.privacyAccepted || !mounted) return;
    _privacyPromptShown = true;
    showPrivacyNoticeDialog(context, onAccepted: _markPrivacyAccepted);
  }

  /// 持久化「已知晓」。保存失败不影响弹窗关闭，异常由弹窗内部兜底。
  Future<void> _markPrivacyAccepted() async {
    final updated = StorageService().getSettings()..privacyAccepted = true;
    await CycleService.instance.updateSettings(updated);
  }

  /// 进入 AI 顾问页（独立路由），退出时由页面 dispose 清空内存会话。
  Future<void> _openAdvisor() async {
    await Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (_) => const AiAdvisorScreen()));
  }

  void _select(int i) {
    if (i == _index) return;
    setState(() {
      _index = i;
      _visited.add(i);
    });
  }

  @override
  Widget build(BuildContext context) {
    final wide = AppLayout.isWide(context);
    final stack = AppAnimations.wrapTab(
      tabKey: _index,
      child: IndexedStack(
        index: _index,
        children: List.generate(
          _screens.length,
          (i) => _visited.contains(i) ? _screens[i] : const SizedBox.shrink(),
        ),
      ),
    );
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      // 平板横屏：左侧 NavigationRail + 居中的限宽内容区，避免卡片被拉宽。
      body: wide
          ? Row(
              children: <Widget>[
                _buildRail(context),
                Expanded(
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        maxWidth: AppLayout.wideContentMaxWidth,
                      ),
                      child: stack,
                    ),
                  ),
                ),
              ],
            )
          : stack,
      // 真正悬空的 AI 悬浮球：透明底 + 柔和光晕（无淡紫实心块）。
      floatingActionButton: AiGlowFab(onPressed: _openAdvisor),
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
      bottomNavigationBar: wide
          ? null
          : BottomNav(currentIndex: _index, onTap: _select),
    );
  }

  /// 平板横屏侧边导航：与底部导航同图标同文案，选中态沿用强调色。
  Widget _buildRail(BuildContext context) {
    final palette = AppColors.of(context);
    return Container(
      decoration: BoxDecoration(
        color: palette.bgCard,
        border: Border(right: BorderSide(color: palette.borderSubtle)),
      ),
      child: NavigationRail(
        selectedIndex: _index,
        onDestinationSelected: _select,
        backgroundColor: Colors.transparent,
        labelType: NavigationRailLabelType.all,
        indicatorColor: palette.rosePrimary.withValues(alpha: 0.14),
        selectedIconTheme: IconThemeData(
          color: palette.roseAccent,
          size: AppIconSize.lg,
        ),
        unselectedIconTheme: IconThemeData(
          color: palette.textSecondary,
          size: AppIconSize.lg,
        ),
        selectedLabelTextStyle: TextStyle(
          fontSize: AppTypography.micro,
          fontWeight: FontWeight.w600,
          color: palette.roseAccent,
        ),
        unselectedLabelTextStyle: TextStyle(
          fontSize: AppTypography.micro,
          fontWeight: FontWeight.w500,
          color: palette.textSecondary,
        ),
        destinations: <NavigationRailDestination>[
          NavigationRailDestination(
            icon: const Icon(Icons.home_rounded),
            label: Text(tr('今日')),
          ),
          NavigationRailDestination(
            icon: const Icon(Icons.calendar_month_rounded),
            label: Text(tr('日历')),
          ),
          NavigationRailDestination(
            icon: const Icon(Icons.bar_chart_rounded),
            label: Text(tr('分析')),
          ),
          NavigationRailDestination(
            icon: const Icon(Icons.spa_outlined),
            label: Text(tr('关怀')),
          ),
          NavigationRailDestination(
            icon: const Icon(Icons.person_outline_rounded),
            label: Text(tr('我的')),
          ),
        ],
      ),
    );
  }
}
