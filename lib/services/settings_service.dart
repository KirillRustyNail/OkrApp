import 'package:shared_preferences/shared_preferences.dart';

import '../models/meter_type.dart';

class SettingsService {
  static const String _enabledMetersKey = 'enabled_meters';
  static const String _demoModeKey = 'demo_mode';

  Future<Set<MeterType>> loadEnabledMeters() async {
    final prefs = await SharedPreferences.getInstance();
    final stored = prefs.getStringList(_enabledMetersKey);

    if (stored == null || stored.isEmpty) {
      return MeterType.values.toSet();
    }

    final enabled = <MeterType>{};
    for (final key in stored) {
      final type = MeterType.fromStorageKey(key);
      if (type != null) enabled.add(type);
    }

    return enabled.isEmpty ? MeterType.values.toSet() : enabled;
  }

  Future<void> saveEnabledMeters(Set<MeterType> meters) async {
    final prefs = await SharedPreferences.getInstance();
    final safe = meters.isEmpty ? MeterType.values.toSet() : meters;
    await prefs.setStringList(
      _enabledMetersKey,
      safe.map((meter) => meter.storageKey).toList(),
    );
  }

  Future<bool> loadDemoMode() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_demoModeKey) ?? false;
  }

  Future<void> saveDemoMode(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_demoModeKey, enabled);
  }
}
