import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import '../models/meter_reading.dart';
import '../theme/obsidian_theme.dart';
import '../theme/theme_controller.dart';

class ChartScreen extends StatefulWidget {
  final List<MeterReading> readings;

  const ChartScreen({super.key, required this.readings});

  @override
  State<ChartScreen> createState() => _ChartScreenState();
}

class _ChartScreenState extends State<ChartScreen> {
  late DateTime _firstDate;
  final List<FlSpot> _waterSpots = [];
  final List<FlSpot> _gasSpots = [];
  final List<FlSpot> _electricitySpots = [];

  double _dataMinX = 0;
  double _dataMaxX = 1;
  double _dataMinY = 0;
  double _dataMaxY = 10;

  // Текущие видимые границы графика
  double _minX = 0;
  double _maxX = 1;
  double _minY = 0;
  double _maxY = 10;

  // Переменные для расчёта жестов
  double _startMinX = 0;
  double _startMaxX = 1;
  double _startMinY = 0;
  double _startMaxY = 10;
  Offset _startFocalLocal = Offset.zero;

  static const double _leftReservedSize = 48;
  static const double _bottomReservedSize = 32;

  @override
  void initState() {
    super.initState();
    _prepareData();
  }

  void _prepareData() {
    if (widget.readings.isEmpty) return;

    final sorted = List<MeterReading>.from(widget.readings)
      ..sort((a, b) => a.date.compareTo(b.date));

    _firstDate = DateTime(
      sorted.first.date.year,
      sorted.first.date.month,
      sorted.first.date.day,
    );

    final List<double> allY = [];

    for (final r in sorted) {
      final currentDay = DateTime(r.date.year, r.date.month, r.date.day);
      final x = currentDay.difference(_firstDate).inDays.toDouble();

      if (r.water != null) {
        _waterSpots.add(FlSpot(x, r.water!));
        allY.add(r.water!);
      }
      if (r.gas != null) {
        _gasSpots.add(FlSpot(x, r.gas!));
        allY.add(r.gas!);
      }
      if (r.electricity != null) {
        _electricitySpots.add(FlSpot(x, r.electricity!));
        allY.add(r.electricity!);
      }
    }

    final lastDay = DateTime(
      sorted.last.date.year,
      sorted.last.date.month,
      sorted.last.date.day,
    );
    final maxX = lastDay.difference(_firstDate).inDays.toDouble();

    if (maxX == 0) {
      _dataMinX = -1;
      _dataMaxX = 1;
    } else {
      _dataMinX = 0;
      _dataMaxX = maxX;
    }

    if (allY.isEmpty) {
      _dataMinY = 0;
      _dataMaxY = 100;
    } else {
      double minY = allY.reduce((a, b) => a < b ? a : b);
      double maxY = allY.reduce((a, b) => a > b ? a : b);

      if (minY == maxY) {
        _dataMinY = (minY - 10).clamp(0, double.infinity);
        _dataMaxY = maxY + 10;
      } else {
        final padding = (maxY - minY) * 0.1;
        _dataMinY = (minY - padding).clamp(0, double.infinity);
        _dataMaxY = maxY + padding;
      }
    }

    _resetZoom();
  }

  void _resetZoom() {
    setState(() {
      _minX = _dataMinX;
      _maxX = _dataMaxX;
      _minY = _dataMinY;
      _maxY = _dataMaxY;
    });
  }

  void _onScaleStart(ScaleStartDetails details) {
    _startMinX = _minX;
    _startMaxX = _maxX;
    _startMinY = _minY;
    _startMaxY = _maxY;
    _startFocalLocal = details.localFocalPoint;
  }

  void _onScaleUpdate(
    ScaleUpdateDetails details,
    double plotWidth,
    double plotHeight,
  ) {
    final startSpanX = _startMaxX - _startMinX;
    final startSpanY = _startMaxY - _startMinY;

    final maxAllowedSpanX = ((_dataMaxX - _dataMinX) * 3).clamp(4.0, double.infinity);
    final maxAllowedSpanY = ((_dataMaxY - _dataMinY) * 3).clamp(20.0, double.infinity);
    const minAllowedSpanX = 1.0; // минимум 1 день по горизонтали
    final minAllowedSpanY = ((_dataMaxY - _dataMinY) * 0.05).clamp(1.0, double.infinity);

    final newSpanX = (startSpanX / details.scale).clamp(minAllowedSpanX, maxAllowedSpanX);
    final newSpanY = (startSpanY / details.scale).clamp(minAllowedSpanY, maxAllowedSpanY);

    final startRelX =
        ((_startFocalLocal.dx - _leftReservedSize) / plotWidth).clamp(0.0, 1.0);
    final startRelY =
        1.0 - (_startFocalLocal.dy / plotHeight).clamp(0.0, 1.0);

    final relX =
        ((details.localFocalPoint.dx - _leftReservedSize) / plotWidth).clamp(0.0, 1.0);
    final relY =
        1.0 - (details.localFocalPoint.dy / plotHeight).clamp(0.0, 1.0);

    final focalDataX = _startMinX + startRelX * startSpanX;
    final focalDataY = _startMinY + startRelY * startSpanY;

    double newMinX = focalDataX - relX * newSpanX;
    double newMaxX = newMinX + newSpanX;
    double newMinY = focalDataY - relY * newSpanY;
    double newMaxY = newMinY + newSpanY;

    // Не даём уйти слишком далеко за пределы данных
    final minBoundX = _dataMinX - maxAllowedSpanX * 0.5;
    final maxBoundX = _dataMaxX + maxAllowedSpanX * 0.5;
    if (newMinX < minBoundX) {
      newMinX = minBoundX;
      newMaxX = newMinX + newSpanX;
    } else if (newMaxX > maxBoundX) {
      newMaxX = maxBoundX;
      newMinX = newMaxX - newSpanX;
    }

    if (newMinY < 0) {
      newMinY = 0;
      newMaxY = newSpanY;
    }

    setState(() {
      _minX = newMinX;
      _maxX = newMaxX;
      _minY = newMinY;
      _maxY = newMaxY;
    });
  }

  @override
  Widget build(BuildContext context) {
    final palette = ObsidianPalette.of(context);
    final hasSpots = _waterSpots.isNotEmpty ||
        _gasSpots.isNotEmpty ||
        _electricitySpots.isNotEmpty;

    return Scaffold(
      appBar: AppBar(
        title: const Text('График показаний'),
        actions: [
          if (hasSpots)
            IconButton(
              onPressed: _resetZoom,
              icon: const Icon(Icons.zoom_out_map),
              tooltip: 'Сбросить масштаб',
            ),
          const ThemeToggle(),
        ],
      ),
      body: !hasSpots
          ? Center(
              child: Text(
                'Нет данных для построения графика',
                style: TextStyle(fontSize: 16, color: palette.muted),
              ),
            )
          : Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  _buildLegend(palette),
                  const SizedBox(height: 8),
                  Text(
                    'Двигайте пальцем или используйте щипок для масштаба',
                    style: TextStyle(fontSize: 12, color: palette.muted),
                  ),
                  const SizedBox(height: 16),
                  Expanded(
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        final plotWidth = (constraints.maxWidth - _leftReservedSize)
                            .clamp(50.0, double.infinity);
                        final plotHeight = (constraints.maxHeight - _bottomReservedSize)
                            .clamp(50.0, double.infinity);

                        return GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onDoubleTap: _resetZoom,
                          onScaleStart: _onScaleStart,
                          onScaleUpdate: (details) =>
                              _onScaleUpdate(details, plotWidth, plotHeight),
                          child: _buildChart(palette),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
    );
  }

  Widget _buildLegend(ObsidianPalette palette) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        _legendItem('Вода', palette.water),
        _legendItem('Газ', palette.gas),
        _legendItem('Электричество', palette.electricity),
      ],
    );
  }

  Widget _legendItem(String label, Color color) {
    return Row(
      children: [
        Container(
          width: 14,
          height: 14,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 6),
        Text(label, style: const TextStyle(fontWeight: FontWeight.w500)),
      ],
    );
  }

  Widget _buildChart(ObsidianPalette palette) {
    final spanX = _maxX - _minX;
    final xInterval = (spanX / 4).ceilToDouble().clamp(1.0, double.infinity);

    return LineChart(
      LineChartData(
        minX: _minX,
        maxX: _maxX,
        minY: _minY,
        maxY: _maxY,
        clipData: const FlClipData.all(),
        lineTouchData: const LineTouchData(enabled: false),
        gridData: FlGridData(
          show: true,
          getDrawingHorizontalLine: (value) =>
              FlLine(color: palette.border, strokeWidth: 1),
          getDrawingVerticalLine: (value) =>
              FlLine(color: palette.border, strokeWidth: 1),
        ),
        borderData: FlBorderData(
          show: true,
          border: Border.all(color: palette.border),
        ),
        titlesData: FlTitlesData(
          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          leftTitles: const AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: _leftReservedSize,
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: _bottomReservedSize,
              interval: xInterval,
              getTitlesWidget: (value, meta) {
                final date = _firstDate.add(Duration(days: value.round()));
                return Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    DateFormat('dd.MM').format(date),
                    style: TextStyle(fontSize: 10, color: palette.muted),
                  ),
                );
              },
            ),
          ),
        ),
        lineBarsData: [
          if (_waterSpots.isNotEmpty)
            LineChartBarData(
              spots: _waterSpots,
              isCurved: false,
              color: palette.water,
              barWidth: 3,
              dotData: const FlDotData(show: true),
            ),
          if (_gasSpots.isNotEmpty)
            LineChartBarData(
              spots: _gasSpots,
              isCurved: false,
              color: palette.gas,
              barWidth: 3,
              dotData: const FlDotData(show: true),
            ),
          if (_electricitySpots.isNotEmpty)
            LineChartBarData(
              spots: _electricitySpots,
              isCurved: false,
              color: palette.electricity,
              barWidth: 3,
              dotData: const FlDotData(show: true),
            ),
        ],
      ),
    );
  }
}