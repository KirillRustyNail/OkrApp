import 'package:material_ui/material_ui.dart';

import '../models/meter_type.dart';
import '../theme/obsidian_theme.dart';

class SettingsResult {
  const SettingsResult({
    required this.enabledMeters,
    required this.demoMode,
  });

  final Set<MeterType> enabledMeters;
  final bool demoMode;
}

class SettingsDialog extends StatefulWidget {
  const SettingsDialog({
    super.key,
    required this.enabledMeters,
    required this.demoMode,
    required this.showDemoOption,
  });

  final Set<MeterType> enabledMeters;
  final bool demoMode;
  final bool showDemoOption;

  @override
  State<SettingsDialog> createState() => _SettingsDialogState();
}

class _SettingsDialogState extends State<SettingsDialog> {
  late Set<MeterType> _enabled;
  late bool _demoMode;

  @override
  void initState() {
    super.initState();
    _enabled = Set<MeterType>.from(widget.enabledMeters);
    _demoMode = widget.demoMode;
  }

  void _toggleMeter(MeterType meter, bool value) {
    if (!value && _enabled.length == 1) return;
    setState(() {
      if (value) {
        _enabled.add(meter);
      } else {
        _enabled.remove(meter);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final palette = ObsidianPalette.of(context);

    return AlertDialog(
      title: const Text('Настройки'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Какие счётчики вести',
              style: TextStyle(
                color: palette.text,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 4),
            for (final meter in MeterType.values)
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                dense: true,
                secondary: Icon(meter.icon, color: meter.color(palette)),
                title: Text(meter.label),
                value: _enabled.contains(meter),
                onChanged: (value) => _toggleMeter(meter, value),
              ),
            if (widget.showDemoOption) ...[
              Divider(color: palette.border),
              Text(
                'Отладка',
                style: TextStyle(
                  color: palette.text,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 4),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                dense: true,
                secondary: Icon(Icons.science_outlined, color: palette.muted),
                title: const Text('Тестовые данные'),
                subtitle: Text(
                  'Добавить демо-записи, только если список пуст',
                  style: TextStyle(color: palette.muted, fontSize: 12),
                ),
                value: _demoMode,
                onChanged: (value) => setState(() => _demoMode = value),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Отмена'),
        ),
        FilledButton(
          onPressed: _enabled.isEmpty
              ? null
              : () => Navigator.pop(
                    context,
                    SettingsResult(
                      enabledMeters: _enabled,
                      demoMode: _demoMode,
                    ),
                  ),
          child: const Text('Сохранить'),
        ),
      ],
    );
  }
}
