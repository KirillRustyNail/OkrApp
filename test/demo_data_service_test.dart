import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_application_1/services/demo_data_service.dart';

void main() {
  group('DemoDataService', () {
    final now = DateTime(2026, 1, 1);
    final readings = DemoDataService.generate(now: now);

    test('generates the expected number of records', () {
      expect(readings, hasLength(26));
    });

    test('marks all records as demo data', () {
      expect(readings.every((r) => r.isDemo), isTrue);
      expect(readings.every((r) => r.id.startsWith('demo_')), isTrue);
    });

    test('dates are ordered from oldest to newest', () {
      for (var i = 1; i < readings.length; i++) {
        expect(readings[i].date.isAfter(readings[i - 1].date), isTrue);
      }
    });

    test('uses realistic three and four digit values', () {
      for (final reading in readings) {
        expect(reading.water, inInclusiveRange(100, 999));
        expect(reading.gas, inInclusiveRange(10, 999));
        expect(reading.electricity, inInclusiveRange(1000, 9999));
      }
    });

    test('water and gas grow within a three digit range', () {
      expect(readings.first.water, lessThan(200));
      expect(readings.last.water, greaterThan(readings.first.water!));
      expect(readings.last.gas, greaterThan(readings.first.gas!));
    });

    test('electricity grows within a four digit range', () {
      expect(readings.first.electricity, lessThan(2000));
      expect(readings.last.electricity,
          greaterThan(readings.first.electricity!));
    });
  });
}
