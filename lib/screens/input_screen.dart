import 'package:file_selector/file_selector.dart';
import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import '../models/meter_reading.dart';
import '../models/meter_type.dart';
import '../theme/obsidian_theme.dart';
import 'chart_screen.dart';

class InputScreen extends StatefulWidget {
  final List<MeterReading> readings;
  final Set<MeterType> enabledMeters;
  final Function(MeterReading) onAddReading;
  final Function(String jsonContent) onImportJson;

  const InputScreen({
    super.key,
    required this.readings,
    required this.enabledMeters,
    required this.onAddReading,
    required this.onImportJson,
  });

  @override
  State<InputScreen> createState() => _InputScreenState();
}

class _InputScreenState extends State<InputScreen> {
  DateTime _selectedDate = DateTime.now();
  final _waterController = TextEditingController();
  final _gasController = TextEditingController();
  final _electricityController = TextEditingController();

  @override
  void dispose() {
    _waterController.dispose();
    _gasController.dispose();
    _electricityController.dispose();
    super.dispose();
  }

  double? _parseOptionalDouble(String text) {
    final trimmed = text.trim().replaceAll(',', '.');
    if (trimmed.isEmpty) return null;
    return double.tryParse(trimmed);
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null) {
      setState(() {
        _selectedDate = picked;
      });
    }
  }

  void _saveReading() {
    final hasWater = widget.enabledMeters.contains(MeterType.water);
    final hasGas = widget.enabledMeters.contains(MeterType.gas);
    final hasElectricity =
        widget.enabledMeters.contains(MeterType.electricity);

    final water = hasWater ? _parseOptionalDouble(_waterController.text) : null;
    final gas = hasGas ? _parseOptionalDouble(_gasController.text) : null;
    final electricity = hasElectricity
        ? _parseOptionalDouble(_electricityController.text)
        : null;

    if ((hasWater &&
            _waterController.text.trim().isNotEmpty &&
            water == null) ||
        (hasGas && _gasController.text.trim().isNotEmpty && gas == null) ||
        (hasElectricity &&
            _electricityController.text.trim().isNotEmpty &&
            electricity == null)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Введите корректные числовые значения')),
      );
      return;
    }

    final reading = MeterReading(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      date: _selectedDate,
      water: water,
      gas: gas,
      electricity: electricity,
    );

    widget.onAddReading(reading);

    _waterController.clear();
    _gasController.clear();
    _electricityController.clear();
    FocusScope.of(context).unfocus();

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Показания сохранены')),
    );
  }

  Future<void> _importFromJson() async {
    try {
      final XFile? file = await openFile();
      if (file != null) {
        final content = await file.readAsString();
        widget.onImportJson(content);
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Ошибка выбора файла: $e')),
      );
    }
  }

  void _openChart() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => ChartScreen(
          readings: widget.readings,
          enabledMeters: widget.enabledMeters,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = ObsidianPalette.of(context);
    final dateFormatted = DateFormat('dd.MM.yyyy').format(_selectedDate);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Поле даты
          InkWell(
            onTap: _pickDate,
            borderRadius: BorderRadius.circular(12),
            child: InputDecorator(
              decoration: InputDecoration(
                labelText: 'Дата',
                prefixIcon: const Icon(Icons.calendar_today),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: Text(
                dateFormatted,
                style: const TextStyle(fontSize: 16),
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Вода
          if (widget.enabledMeters.contains(MeterType.water)) ...[
            TextField(
              controller: _waterController,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(
                labelText: 'Вода (необязательно)',
                prefixIcon: Icon(Icons.water_drop, color: palette.water),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            const SizedBox(height: 16),
          ],

          // Газ
          if (widget.enabledMeters.contains(MeterType.gas)) ...[
            TextField(
              controller: _gasController,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(
                labelText: 'Газ (необязательно)',
                prefixIcon:
                    Icon(Icons.local_fire_department, color: palette.gas),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            const SizedBox(height: 16),
          ],

          // Электричество
          if (widget.enabledMeters.contains(MeterType.electricity))
            TextField(
              controller: _electricityController,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(
                labelText: 'Электричество (необязательно)',
                prefixIcon: Icon(Icons.bolt, color: palette.electricity),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          const SizedBox(height: 24),

          // Кнопка сохранения
          ElevatedButton.icon(
            onPressed: _saveReading,
            icon: const Icon(Icons.save),
            label: const Text('Сохранить показания'),
            style: ElevatedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
          const SizedBox(height: 24),
          const Divider(),
          const SizedBox(height: 16),

          // Кнопка 1: Показать график
          OutlinedButton.icon(
            onPressed: _openChart,
            icon: const Icon(Icons.show_chart),
            label: const Text('Показать график'),
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
          const SizedBox(height: 12),

          // Кнопка 2: Импорт JSON
          OutlinedButton.icon(
            onPressed: _importFromJson,
            icon: const Icon(Icons.file_upload),
            label: const Text('Импортировать JSON с телефона'),
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ],
      ),
    );
  }
}