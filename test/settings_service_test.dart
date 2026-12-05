import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:flutter_application_1/models/meter_type.dart';
import 'package:flutter_application_1/services/settings_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('SettingsService meter selection', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
    });

    test('defaults to all meters', () async {
      final settings = SettingsService();
      expect(await settings.loadEnabledMeters(), MeterType.values.toSet());
    });

    test('saves and loads a subset', () async {
      final settings = SettingsService();
      await settings.saveEnabledMeters(
        {MeterType.water, MeterType.electricity},
      );

      expect(
        await settings.loadEnabledMeters(),
        {MeterType.water, MeterType.electricity},
      );
    });

    test('never persists an empty selection', () async {
      final settings = SettingsService();
      await settings.saveEnabledMeters(<MeterType>{});

      expect(await settings.loadEnabledMeters(), MeterType.values.toSet());
    });
  });

  group('SettingsService demo mode', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
    });

    test('defaults to disabled', () async {
      final settings = SettingsService();
      expect(await settings.loadDemoMode(), isFalse);
    });

    test('saves and loads demo mode', () async {
      final settings = SettingsService();
      await settings.saveDemoMode(true);
      expect(await settings.loadDemoMode(), isTrue);

      await settings.saveDemoMode(false);
      expect(await settings.loadDemoMode(), isFalse);
    });
  });
}
