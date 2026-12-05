import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../models/meter_reading.dart';
import '../models/meter_type.dart';
import '../services/demo_data_service.dart';
import '../services/settings_service.dart';
import '../services/storage_service.dart';
import '../theme/theme_controller.dart';
import '../widgets/settings_dialog.dart';
import 'history_screen.dart';
import 'input_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final StorageService _storage = StorageService();
  final SettingsService _settings = SettingsService();

  List<MeterReading> _readings = [];
  Set<MeterType> _enabledMeters = MeterType.values.toSet();
  bool _demoMode = false;
  int _currentIndex = 0;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    var readings = await _storage.loadReadings();
    final enabled = await _settings.loadEnabledMeters();
    var demoMode = await _settings.loadDemoMode();

    if (!kDebugMode && demoMode) {
      demoMode = false;
      await _settings.saveDemoMode(false);
    }

    var readingsChanged = false;
    if (kDebugMode && demoMode && readings.isEmpty) {
      readings = DemoDataService.generate();
      readingsChanged = true;
    }

    readings.sort((a, b) => b.date.compareTo(a.date));

    if (!mounted) return;
    setState(() {
      _readings = readings;
      _enabledMeters = enabled;
      _demoMode = demoMode;
    });

    if (readingsChanged) {
      await _storage.saveReadings(_readings);
    }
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

  Future<void> _openSettings() async {
    final result = await showDialog<SettingsResult>(
      context: context,
      builder: (context) => SettingsDialog(
        enabledMeters: _enabledMeters,
        demoMode: _demoMode,
        showDemoOption: kDebugMode,
      ),
    );

    if (result == null || !mounted) return;

    var readings = _readings;
    var readingsChanged = false;
    var demoMode = _demoMode;

    if (kDebugMode) {
      demoMode = result.demoMode;

      if (demoMode && !_demoMode && readings.isEmpty) {
        readings = DemoDataService.generate();
        readingsChanged = true;
      } else if (!demoMode && _demoMode) {
        final withoutDemo = readings.where((r) => !r.isDemo).toList();
        if (withoutDemo.length != readings.length) {
          readings = withoutDemo;
          readingsChanged = true;
        }
      }
    } else {
      demoMode = false;
    }

    readings.sort((a, b) => b.date.compareTo(a.date));

    setState(() {
      _enabledMeters = result.enabledMeters;
      _demoMode = demoMode;
      _readings = readings;
    });

    await _settings.saveEnabledMeters(_enabledMeters);
    await _settings.saveDemoMode(_demoMode);
    if (readingsChanged) {
      await _storage.saveReadings(_readings);
    }
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      InputScreen(
        readings: _readings,
        enabledMeters: _enabledMeters,
        onAddReading: _addReading,
        onImportJson: _importJson,
      ),
      HistoryScreen(
        readings: _readings,
        enabledMeters: _enabledMeters,
        onUpdateReading: _updateReading,
        onDeleteReading: _deleteReading,
      ),
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text(_currentIndex == 0 ? 'Учёт показаний' : 'Все показания'),
        actions: [
          IconButton(
            onPressed: _openSettings,
            icon: const Icon(Icons.tune),
            tooltip: 'Настройки',
          ),
          const ThemeToggle(),
        ],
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
