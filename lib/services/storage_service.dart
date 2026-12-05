import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/meter_reading.dart';

class StorageService {
  static const String _storageKey = 'meter_readings_data';

  Future<List<MeterReading>> loadReadings() async {
    final prefs = await SharedPreferences.getInstance();
    final String? jsonString = prefs.getString(_storageKey);

    if (jsonString == null || jsonString.isEmpty) {
      return [];
    }

    final List<dynamic> decoded = jsonDecode(jsonString);
    final readings = decoded
        .map((item) => MeterReading.fromJson(item as Map<String, dynamic>))
        .toList();

    readings.sort((a, b) => b.date.compareTo(a.date));
    return readings;
  }

  Future<void> saveReadings(List<MeterReading> readings) async {
    final prefs = await SharedPreferences.getInstance();
    final String encoded = jsonEncode(readings.map((r) => r.toJson()).toList());
    await prefs.setString(_storageKey, encoded);
  }

  List<MeterReading> parseJsonImport(String jsonContent) {
    final dynamic decoded = jsonDecode(jsonContent);
    if (decoded is! List) {
      throw const FormatException('JSON должен содержать массив записей');
    }

    final List<MeterReading> imported = [];
    for (int i = 0; i < decoded.length; i++) {
      final item = decoded[i];
      if (item is Map<String, dynamic>) {
        imported.add(
          MeterReading.fromJson(
            item,
            fallbackId: '${DateTime.now().microsecondsSinceEpoch}_$i',
            forceNotDemo: true,
          ),
        );
      }
    }
    return imported;
  }
}