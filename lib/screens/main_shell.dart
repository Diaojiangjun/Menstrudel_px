import 'package:flutter/material.dart';
import '../services/cycle_service.dart';
import '../services/storage_service.dart';
import '../widgets/bottom_nav.dart';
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

  void _maybeShowPrivacy() {
    final s = StorageService().getSettings();
    if (s.privacyAccepted || !mounted) return;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => AlertDialog(
        title: const Text('隐私说明'),
        content: const Text(
          '知序 的所有经期与健康数据仅存储在你本机设备上，不会上传到任何服务器。'
          '你可以随时在「设置 → 隐私说明」中查看，并自行导出或删除数据。',
        ),
        actions: [
          TextButton(
            onPressed: () {
              final updated = StorageService().getSettings()
                ..privacyAccepted = true;
              CycleService.instance.updateSettings(updated);
              Navigator.pop(context);
            },
            child: const Text('我已知晓'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _index,
        children: List.generate(
          _screens.length,
          (i) => _visited.contains(i) ? _screens[i] : const SizedBox.shrink(),
        ),
      ),
      bottomNavigationBar: BottomNav(
        currentIndex: _index,
        onTap: (i) => setState(() {
          _index = i;
          _visited.add(i);
        }),
      ),
    );
  }
}
