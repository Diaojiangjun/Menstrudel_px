import 'package:flutter_test/flutter_test.dart';
import 'package:menstrudel/models/cycle_models.dart';

void main() {
  group('生物识别设置', () {
    test('默认关闭，JSON 往返保留开关', () {
      expect(CycleSettings().biometricLockEnabled, isFalse);

      final settings = CycleSettings()..biometricLockEnabled = true;
      final back = CycleSettings.fromJson(settings.toJson());
      expect(back.biometricLockEnabled, isTrue);
    });

    test('旧备份缺少字段时回落关闭', () {
      final back = CycleSettings.fromJson({'onboardingDone': true});
      expect(back.biometricLockEnabled, isFalse);
    });

    test('坏字段只影响自身', () {
      final back = CycleSettings.fromJson({'biometricLockEnabled': 'yes'});
      expect(back.biometricLockEnabled, isFalse);
    });
  });
}
