import 'package:flutter/foundation.dart';
import 'package:home_widget/home_widget.dart';

/// 桌面小组件数据桥接层。
///
/// 通过 [HomeWidget] 把 Dart 侧计算好的周期数据写入原生 SharedPreferences，
/// 再通知 [HomeScreenWidgetProvider] 刷新环形容积视图。
/// 所有数据均来自本地，不上传任何服务器。
class WidgetController {
  static final WidgetController instance = WidgetController._();
  WidgetController._();

  // 必须与 AndroidManifest 中 receiver 的 android:name 类名一致。
  final String _androidWidgetName = 'HomeScreenWidgetProvider';
  final String _iOSWidgetName = 'HomeScreenWidgetProvider'; // iOS 暂未实现

  /// 保存并刷新一次桌面小组件。
  Future<void> update({
    required int currentValue,
    required int maxValue,
    required String largeText,
    required String smallText,
    required String predictionDate,
    String? tip,
  }) async {
    try {
      await HomeWidget.saveWidgetData<int>('widget_current_value', currentValue);
      await HomeWidget.saveWidgetData<int>('widget_max_value', maxValue);
      await HomeWidget.saveWidgetData<String>('widget_large_text', largeText);
      await HomeWidget.saveWidgetData<String>('widget_small_text', smallText);
      await HomeWidget.saveWidgetData<String>('prediction_date', predictionDate);
      await HomeWidget.saveWidgetData<String>('widget_tip', tip ?? '');

      await HomeWidget.updateWidget(
        androidName: _androidWidgetName,
        iOSName: _iOSWidgetName,
      );
    } catch (e) {
      debugPrint('桌面小组件刷新失败: $e');
    }
  }
}
