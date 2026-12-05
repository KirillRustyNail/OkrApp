import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/meter_reading.dart';

class HistoryScreen extends StatelessWidget {
  final List<MeterReading> readings;
  final Function(MeterReading) onUpdateReading;
  final Function(String id) onDeleteReading;

  const HistoryScreen({
    super.key,
    required this.readings,
    required this.onUpdateReading,
    required this.onDeleteReading,
  });

  void _showEditDialog(BuildContext context, MeterReading reading) {
    DateTime editDate = reading.date;
    final waterCtrl = TextEditingController(text: reading.water?.toString() ?? '');
    final gasCtrl = TextEditingController(text: reading.gas?.toString() ?? '');
    final elecCtrl =
        TextEditingController(text: reading.electricity?.toString() ?? '');

    double? parse(String txt) {
      final t = txt.trim().replaceAll(',', '.');
      return t.isEmpty ? null : double.tryParse(t);
    }

    showDialog(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              backgroundColor: Colors.white,
              title: const Text('Редактировать запись'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.calendar_today),
                      title: Text(DateFormat('dd.MM.yyyy').format(editDate)),
                      onTap: () async {
                        final picked = await showDatePicker(
                          context: context,
                          initialDate: editDate,
                          firstDate: DateTime(2000),
                          lastDate: DateTime(2100),
                        );
                        if (picked != null) {
                          setDialogState(() => editDate = picked);
                        }
                      },
                    ),
                    TextField(
                      controller: waterCtrl,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(labelText: 'Вода'),
                    ),
                    TextField(
                      controller: gasCtrl,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(labelText: 'Газ'),
                    ),
                    TextField(
                      controller: elecCtrl,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(labelText: 'Электричество'),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('Отмена'),
                ),
                ElevatedButton(
                  onPressed: () {
                    final updated = MeterReading(
                      id: reading.id,
                      date: editDate,
                      water: parse(waterCtrl.text),
                      gas: parse(gasCtrl.text),
                      electricity: parse(elecCtrl.text),
                    );
                    onUpdateReading(updated);
                    Navigator.pop(ctx);
                  },
                  child: const Text('Сохранить'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    if (readings.isEmpty) {
      return const Center(
        child: Text(
          'Записей пока нет',
          style: TextStyle(fontSize: 16, color: Colors.grey),
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: readings.length,
      separatorBuilder: (_, __) => const SizedBox(height: 8),
      itemBuilder: (context, index) {
        final item = readings[index];
        final dateStr = DateFormat('dd.MM.yyyy').format(item.date);

        return Card(
          color: Colors.white,
          elevation: 1,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(color: Colors.grey.shade200),
          ),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        dateStr,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text('Вода: ${item.water?.toString() ?? "—"}'),
                      Text('Газ: ${item.gas?.toString() ?? "—"}'),
                      Text('Электричество: ${item.electricity?.toString() ?? "—"}'),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.edit, color: Colors.blue),
                  onPressed: () => _showEditDialog(context, item),
                  tooltip: 'Редактировать',
                ),
                IconButton(
                  icon: const Icon(Icons.delete, color: Colors.red),
                  onPressed: () => onDeleteReading(item.id),
                  tooltip: 'Удалить',
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}