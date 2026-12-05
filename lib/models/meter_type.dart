import 'package:material_ui/material_ui.dart';

import '../theme/obsidian_theme.dart';

enum MeterType {
  water,
  gas,
  electricity;

  String get label => switch (this) {
        MeterType.water => 'Вода',
        MeterType.gas => 'Газ',
        MeterType.electricity => 'Электричество',
      };

  String get storageKey => name;

  IconData get icon => switch (this) {
        MeterType.water => Icons.water_drop,
        MeterType.gas => Icons.local_fire_department,
        MeterType.electricity => Icons.bolt,
      };

  Color color(ObsidianPalette palette) => switch (this) {
        MeterType.water => palette.water,
        MeterType.gas => palette.gas,
        MeterType.electricity => palette.electricity,
      };

  static MeterType? fromStorageKey(String key) {
    for (final type in MeterType.values) {
      if (type.storageKey == key) return type;
    }
    return null;
  }
}
