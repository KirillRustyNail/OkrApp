import 'package:material_ui/material_ui.dart';
import '../models/meter_reading.dart';
import '../services/storage_service.dart';
import '../theme/theme_controller.dart';
import 'input_screen.dart';
import 'history_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final StorageService _storage = StorageService();
  List<MeterReading> _readings = [];
  int _currentIndex = 0;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final data = await _storage.loadReadings();
    setState(() {
      _readings = data;
    });
  }

  Future<void> _addReading(MeterReading reading) async {
    setState(() {
      _readings.add(reading);
      _readings.sort((a, b) => b.date.compareTo(a.date));
    });
    await _storage.saveReadings(_readings);
  }

  Future<void> _updateReading(MeterReading updated) async {
    setState(() {
      final index = _readings.indexWhere((r) => r.id == updated.id);
      if (index != -1) {
        _readings[index] = updated;
        _readings.sort((a, b) => b.date.compareTo(a.date));
      }
    });
    await _storage.saveReadings(_readings);
  }

  Future<void> _deleteReading(String id) async {
    setState(() {
      _readings.removeWhere((r) => r.id == id);
    });
    await _storage.saveReadings(_readings);
  }

  Future<void> _importJson(String jsonContent) async {
    try {
      final imported = _storage.parseJsonImport(jsonContent);
      setState(() {
        _readings.addAll(imported);
        _readings.sort((a, b) => b.date.compareTo(a.date));
      });
      await _storage.saveReadings(_readings);

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Импортировано записей: ${imported.length}')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Ошибка формата JSON: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      InputScreen(
        readings: _readings,
        onAddReading: _addReading,
        onImportJson: _importJson,
      ),
      HistoryScreen(
        readings: _readings,
        onUpdateReading: _updateReading,
        onDeleteReading: _deleteReading,
      ),
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text(_currentIndex == 0 ? 'Учёт показаний' : 'Все показания'),
        actions: const [ThemeToggle()],
      ),
      body: pages[_currentIndex],
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (index) => setState(() => _currentIndex = index),
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.edit_note),
            label: 'Ввод',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.list_alt),
            label: 'История',
          ),
        ],
      ),
    );
  }
}