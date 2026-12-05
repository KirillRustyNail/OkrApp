import 'dart:math' as math;

import '../models/meter_reading.dart';

class DemoDataService {
  const DemoDataService._();

  static const int _entries = 26;
  static const int _daysBetween = 7;

  static List<MeterReading> generate({DateTime? now}) {
    final base = now ?? DateTime.now();
    final today = DateTime(base.year, base.month, base.day, 12);

    final readings = <MeterReading>[];
    for (var i = 0; i < _entries; i++) {
      final date = today.subtract(Duration(days: (_entries - 1 - i) * _daysBetween));

      final water = 120 + i * 2.8 + math.sin(i * 1.3) * 1.5;
      final gas = 80 + i * 2.4 + math.sin(i * 1.1) * 1.2;
      final electricity = 1200 + i * 56 + math.sin(i * 0.9) * 25;

      readings.add(
        MeterReading(
          id: 'demo_$i',
          date: date,
          water: water.roundToDouble(),
          gas: gas.roundToDouble(),
          electricity: electricity.roundToDouble(),
          isDemo: true,
        ),
      );
    }

    return readings;
  }
}
