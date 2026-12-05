import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';

import '../models/meter_reading.dart';
import '../models/meter_type.dart';
import '../theme/obsidian_theme.dart';
import '../theme/theme_controller.dart';

class ChartScreen extends StatefulWidget {
  final List<MeterReading> readings;
  final Set<MeterType> enabledMeters;

  const ChartScreen({
    super.key,
    required this.readings,
    required this.enabledMeters,
  });

  @override
  State<ChartScreen> createState() => _ChartScreenState();
}

class _ChartScreenState extends State<ChartScreen> {
  late DateTime _firstDate;
  final Map<MeterType, List<FlSpot>> _rawSpots = {};
  final Map<MeterType, double> _firstValues = {};
  late Set<MeterType> _visibleMeters;
  bool _normalized = false;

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

  static const double _leftReservedSize = 52;
  static const double _bottomReservedSize = 32;

  @override
  void initState() {
    super.initState();
    _visibleMeters = Set<MeterType>.from(widget.enabledMeters);
    _prepareData();
  }

  double? _valueFor(MeterReading reading, MeterType meter) => switch (meter) {
        MeterType.water => reading.water,
        MeterType.gas => reading.gas,
        MeterType.electricity => reading.electricity,
      };

  void _prepareData() {
    _rawSpots.clear();
    _firstValues.clear();

    if (widget.readings.isEmpty) {
      _firstDate = DateTime.now();
      _dataMinX = 0;
      _dataMaxX = 1;
      _dataMinY = 0;
      _dataMaxY = 10;
      _resetViewToData();
      return;
    }

    final sorted = List<MeterReading>.from(widget.readings)
      ..sort((a, b) => a.date.compareTo(b.date));

    _firstDate = DateTime(
      sorted.first.date.year,
      sorted.first.date.month,
      sorted.first.date.day,
    );

    for (final reading in sorted) {
      final currentDay =
          DateTime(reading.date.year, reading.date.month, reading.date.day);
      final x = currentDay.difference(_firstDate).inDays.toDouble();

      for (final meter in widget.enabledMeters) {
        final value = _valueFor(reading, meter);
        if (value == null) continue;
        _rawSpots.putIfAbsent(meter, () => []).add(FlSpot(x, value));
        _firstValues.putIfAbsent(meter, () => value);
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

    _recomputeYBounds();
    _resetViewToData();
  }

  List<FlSpot> _spotsFor(MeterType meter) {
    final raw = _rawSpots[meter] ?? const <FlSpot>[];
    if (!_normalized) return raw;

    final base = _firstValues[meter];
    if (base == null || base == 0) return raw;

    return raw
        .map((spot) => FlSpot(spot.x, (spot.y / base - 1) * 100))
        .toList();
  }

  double _rawValueFromSpot(MeterType meter, FlSpot spot) {
    if (!_normalized) return spot.y;
    final base = _firstValues[meter];
    if (base == null) return spot.y;
    return base * (1 + spot.y / 100);
  }

  Iterable<MeterType> get _chartMeters => MeterType.values.where(
        (meter) =>
            _visibleMeters.contains(meter) &&
            (_rawSpots[meter]?.isNotEmpty ?? false),
      );

  void _recomputeYBounds() {
    final allY = <double>[];
    for (final meter in _visibleMeters) {
      for (final spot in _spotsFor(meter)) {
        allY.add(spot.y);
      }
    }

    if (allY.isEmpty) {
      _dataMinY = 0;
      _dataMaxY = 10;
      return;
    }

    final minY = allY.reduce(math.min);
    final maxY = allY.reduce(math.max);
    final span = maxY - minY;
    final padding = span == 0
        ? (maxY.abs() * 0.05).clamp(1.0, double.infinity)
        : span * 0.1;

    var lower = minY - padding;
    if (!_normalized) {
      lower = lower.clamp(0, double.infinity);
    }

    _dataMinY = lower;
    _dataMaxY = maxY + padding;
  }

  void _resetViewToData() {
    _minX = _dataMinX;
    _maxX = _dataMaxX;
    _minY = _dataMinY;
    _maxY = _dataMaxY;
  }

  void _refreshBounds() {
    setState(() {
      _recomputeYBounds();
      _resetViewToData();
    });
  }

  void _toggleMeter(MeterType meter, bool visible) {
    if (visible) {
      _visibleMeters.add(meter);
    } else {
      _visibleMeters.remove(meter);
    }
    _refreshBounds();
  }

  void _setNormalized(bool value) {
    _normalized = value;
    _refreshBounds();
  }

  void _resetZoom() {
    setState(_resetViewToData);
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

    final maxAllowedSpanX =
        ((_dataMaxX - _dataMinX) * 3).clamp(4.0, double.infinity);
    final maxAllowedSpanY =
        ((_dataMaxY - _dataMinY) * 3).clamp(20.0, double.infinity);
    const minAllowedSpanX = 1.0; // минимум 1 день по горизонтали
    final minAllowedSpanY =
        ((_dataMaxY - _dataMinY) * 0.05).clamp(1.0, double.infinity);

    final newSpanX =
        (startSpanX / details.scale).clamp(minAllowedSpanX, maxAllowedSpanX);
    final newSpanY =
        (startSpanY / details.scale).clamp(minAllowedSpanY, maxAllowedSpanY);

    final startRelX =
        ((_startFocalLocal.dx - _leftReservedSize) / plotWidth).clamp(0.0, 1.0);
    final startRelY =
        1.0 - (_startFocalLocal.dy / plotHeight).clamp(0.0, 1.0);

    final relX = ((details.localFocalPoint.dx - _leftReservedSize) / plotWidth)
        .clamp(0.0, 1.0);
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

    if (!_normalized && newMinY < 0) {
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

  String _formatValue(double value) {
    if (value == value.roundToDouble()) {
      return value.toStringAsFixed(0);
    }
    return value.toStringAsFixed(1);
  }

  String _axisLabel(double value) {
    if (_normalized) return '${value.round()}%';
    return _formatValue(value);
  }

  @override
  Widget build(BuildContext context) {
    final palette = ObsidianPalette.of(context);
    final hasAnyData = _rawSpots.values.any((spots) => spots.isNotEmpty);
    final hasVisibleData = _chartMeters.isNotEmpty;

    return Scaffold(
      appBar: AppBar(
        title: const Text('График показаний'),
        actions: [
          if (hasVisibleData)
            IconButton(
              onPressed: _resetZoom,
              icon: const Icon(Icons.zoom_out_map),
              tooltip: 'Сбросить масштаб',
            ),
          const ThemeToggle(),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            _buildLegend(palette),
            const SizedBox(height: 8),
            _buildNormalizationSwitch(palette),
            const SizedBox(height: 8),
            Text(
              'Двигайте пальцем или используйте щипок для масштаба',
              style: TextStyle(fontSize: 12, color: palette.muted),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: !hasAnyData
                  ? Center(
                      child: Text(
                        'Нет данных для построения графика',
                        style: TextStyle(fontSize: 16, color: palette.muted),
                      ),
                    )
                  : !hasVisibleData
                      ? Center(
                          child: Text(
                            'Выберите хотя бы один счётчик',
                            style:
                                TextStyle(fontSize: 16, color: palette.muted),
                          ),
                        )
                      : LayoutBuilder(
                          builder: (context, constraints) {
                            final plotWidth =
                                (constraints.maxWidth - _leftReservedSize)
                                    .clamp(50.0, double.infinity);
                            final plotHeight =
                                (constraints.maxHeight - _bottomReservedSize)
                                    .clamp(50.0, double.infinity);

                            return GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onDoubleTap: _resetZoom,
                              onScaleStart: _onScaleStart,
                              onScaleUpdate: (details) => _onScaleUpdate(
                                details,
                                plotWidth,
                                plotHeight,
                              ),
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
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: 8,
      runSpacing: 4,
      children: [
        for (final meter in MeterType.values)
          if (widget.enabledMeters.contains(meter))
            FilterChip(
              selected: _visibleMeters.contains(meter),
              avatar: Icon(
                meter.icon,
                size: 16,
                color: _visibleMeters.contains(meter)
                    ? meter.color(palette)
                    : palette.muted,
              ),
              label: Text(meter.label),
              labelStyle: TextStyle(
                color: _visibleMeters.contains(meter)
                    ? palette.text
                    : palette.muted,
                fontSize: 12,
              ),
              selectedColor: meter.color(palette).withValues(alpha: 0.18),
              backgroundColor: palette.surface,
              side: BorderSide(
                color: _visibleMeters.contains(meter)
                    ? meter.color(palette)
                    : palette.border,
              ),
              showCheckmark: false,
              onSelected: (selected) => _toggleMeter(meter, selected),
            ),
      ],
    );
  }

  Widget _buildNormalizationSwitch(ObsidianPalette palette) {
    return Row(
      children: [
        Icon(Icons.percent, size: 18, color: palette.muted),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            'Нормализация (сравнить прирост)',
            style: TextStyle(color: palette.text, fontSize: 13),
          ),
        ),
        Switch(
          value: _normalized,
          onChanged: _setNormalized,
        ),
      ],
    );
  }

  Widget _buildChart(ObsidianPalette palette) {
    final spanX = _maxX - _minX;
    final xInterval = (spanX / 4).ceilToDouble().clamp(1.0, double.infinity);

    final meters = _chartMeters.toList();
    final lineBarsData = <LineChartBarData>[
      for (final meter in meters)
        LineChartBarData(
          spots: _spotsFor(meter),
          isCurved: false,
          color: meter.color(palette),
          barWidth: 3,
          dotData: const FlDotData(show: true),
        ),
    ];

    return LineChart(
      LineChartData(
        minX: _minX,
        maxX: _maxX,
        minY: _minY,
        maxY: _maxY,
        clipData: const FlClipData.all(),
        lineTouchData: LineTouchData(
          enabled: true,
          touchTooltipData: LineTouchTooltipData(
            getTooltipColor: (spot) => palette.surfaceHover,
            tooltipBorder: BorderSide(color: palette.border),
            getTooltipItems: (touchedSpots) {
              return [
                for (final touched in touchedSpots)
                  _tooltipItem(meters, touched, palette),
              ];
            },
          ),
        ),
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
          topTitles:
              const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles:
              const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: _leftReservedSize,
              getTitlesWidget: (value, meta) {
                return Text(
                  _axisLabel(value),
                  style: TextStyle(fontSize: 10, color: palette.muted),
                );
              },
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
        lineBarsData: lineBarsData,
      ),
    );
  }

  LineTooltipItem _tooltipItem(
    List<MeterType> meters,
    LineBarSpot touched,
    ObsidianPalette palette,
  ) {
    final meter = meters[touched.barIndex];
    final raw = _rawValueFromSpot(meter, touched);
    final label = _normalized
        ? '${meter.label}: ${_formatValue(raw)} (${touched.y.round()}%)'
        : '${meter.label}: ${_formatValue(raw)}';

    return LineTooltipItem(
      label,
      TextStyle(
        color: palette.text,
        fontSize: 12,
        fontWeight: FontWeight.w500,
      ),
    );
  }
}
