import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/health_provider.dart';
import '../utils/status.dart';
import '../widgets/common.dart';

class VitalsScreen extends StatelessWidget {
  const VitalsScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final h = context.watch<HealthProvider>();
    return DefaultTabController(
      length: 4,
      child: LayoutBuilder(
        builder: (context, bounds) {
          final compact = bounds.maxWidth < 600 ||
              bounds.maxHeight < 440;
          final largeText = MediaQuery.textScalerOf(context).scale(14) > 19;
          final scrollable = compact || largeText || bounds.maxWidth < 800;
          final labelHeight = MediaQuery.textScalerOf(context).scale(14) + 26;
          final tabHeight = (labelHeight + (compact ? 0 : 28))
              .clamp(compact ? 48.0 : 72.0, 120.0).toDouble();
          return Column(
            children: [
              TabBar(
                isScrollable: scrollable,
                tabAlignment: scrollable ? TabAlignment.start : TabAlignment.fill,
                tabs: [
                  Tab(height: tabHeight, icon: compact ? null : const Icon(Icons.favorite), text: 'Heart Rate'),
                  Tab(height: tabHeight, icon: compact ? null : const Icon(Icons.air), text: 'SpO₂'),
                  Tab(height: tabHeight, icon: compact ? null : const Icon(Icons.speed), text: 'Blood Pressure'),
                  Tab(height: tabHeight, icon: compact ? null : const Icon(Icons.thermostat), text: 'Temperature'),
                ],
              ),
              Expanded(
                child: TabBarView(
                  children: [
                    _VitalPage(
                      title: 'Heart Rate',
                      icon: Icons.favorite,
                      available: h.hasHeartRate,
                      connected: h.connected,
                      demoMode: h.demoMode,
                      value: h.hasHeartRate
                          ? '${h.heartRate.round()}'
                          : 'N/A',
                      unit: 'bpm',
                      status: h.hasHeartRate
                          ? hrStatus(h.heartRate)
                          : null,
                      range:
                      'Typical adult resting range: 60–100 bpm',
                      series: [h.hrHistory],
                      colors: const [Colors.redAccent],
                      labels: const ['Heart Rate'],
                      minY: 40,
                      maxY: 140,
                    ),
                    _VitalPage(
                      title: 'Blood Oxygen',
                      icon: Icons.air,
                      available: h.hasSpO2,
                      connected: h.connected,
                      demoMode: h.demoMode,
                      value: h.hasSpO2
                          ? '${h.spo2.round()}'
                          : 'N/A',
                      unit: '%',
                      status: h.hasSpO2
                          ? spo2Status(h.spo2)
                          : null,
                      range:
                      'Typical range for healthy adults: 95–100%',
                      series: [h.spo2History],
                      colors: const [Colors.blue],
                      labels: const ['SpO₂'],
                      minY: 85,
                      maxY: 100,
                    ),
                    _VitalPage(
                      title: 'Blood Pressure',
                      icon: Icons.speed,
                      available: h.hasBloodPressure,
                      connected: h.connected,
                      demoMode: h.demoMode,
                      value: h.hasBloodPressure
                          ? '${h.systolic.round()}/'
                          '${h.diastolic.round()}'
                          : 'N/A',
                      unit: 'mmHg',
                      status: h.hasBloodPressure
                          ? bpStatus(
                        h.systolic,
                        h.diastolic,
                      )
                          : null,
                      range:
                      'Normal adult reference: below 120/80 mmHg',
                      series: [
                        h.sysHistory,
                        h.diaHistory,
                      ],
                      colors: const [
                        Colors.purple,
                        Colors.pinkAccent,
                      ],
                      labels: const [
                        'Systolic',
                        'Diastolic',
                      ],
                      minY: 50,
                      maxY: 160,
                    ),
                    _VitalPage(
                      title: 'Body Temperature',
                      icon: Icons.thermostat,
                      available: h.hasTemperature,
                      connected: h.connected,
                      demoMode: h.demoMode,
                      value: h.hasTemperature
                          ? h.temperature.toStringAsFixed(1)
                          : 'N/A',
                      unit: '°C',
                      status: h.hasTemperature
                          ? tempStatus(h.temperature)
                          : null,
                      range:
                      'Temperature varies by person and measurement site.',
                      series: [h.tempHistory],
                      colors: const [Colors.orange],
                      labels: const ['Temperature'],
                      minY: 35,
                      maxY: 39,
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _DataSourceBanner extends StatelessWidget {
  final HealthProvider health;
  const _DataSourceBanner({
    required this.health,
  });
  @override
  Widget build(BuildContext context) {
    final h = health;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final Color color = h.demoMode
        ? Colors.orange
        : h.connected
        ? Colors.green
        : Colors.grey;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(
            h.connecting
                ? Icons.bluetooth_searching
                : h.demoMode
                ? Icons.science_outlined
                : h.connected
                ? Icons.sensors
                : Icons.bluetooth_disabled,
            color: color,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment:
              CrossAxisAlignment.start,
              children: [
                Text(
                  h.connecting
                      ? 'Connecting...'
                      : h.demoMode
                      ? 'Demo Mode'
                      : h.connected
                      ? 'Real BLE Mode'
                      : 'No Device Connected',
                  style: theme.textTheme.titleSmall
                      ?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  h.connecting
                      ? 'Please wait.'
                      : h.demoMode
                      ? 'Displaying simulated readings.'
                      : h.connected
                      ? 'Device: ${h.deviceName}'
                      : 'Connect a compatible BLE device.',
                  style: theme.textTheme.bodySmall
                      ?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          if (h.connected && !h.demoMode)
            IconButton(
              tooltip: 'Sync device',
              onPressed: h.syncing || h.connecting
                  ? null
                  : h.syncData,
              icon: h.syncing
                  ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                ),
              )
                  : const Icon(Icons.sync),
            ),
        ],
      ),
    );
  }
}

class _VitalPage extends StatelessWidget {
  final String title;
  final IconData icon;
  final String value;
  final String unit;
  final String range;
  final bool available;
  final bool connected;
  final bool demoMode;
  final Status? status;
  final List<List<double>> series;
  final List<Color> colors;
  final List<String> labels;
  final double minY;
  final double maxY;
  const _VitalPage({
    required this.title,
    required this.icon,
    required this.value,
    required this.unit,
    required this.range,
    required this.available,
    required this.connected,
    required this.demoMode,
    required this.status,
    required this.series,
    required this.colors,
    required this.labels,
    required this.minY,
    required this.maxY,
  });
  bool get hasChartData =>
      available &&
          series.any((values) => values.where((v) => v.isFinite).length >= 2);
  double get chartMinY {
    double result = minY;
    for (final values in series) {
      for (final value in values) {
        if (value.isFinite && value < result) {
          result = value;
        }
      }
    }
    return result;
  }
  double get chartMaxY {
    double result = maxY;
    for (final values in series) {
      for (final value in values) {
        if (value.isFinite && value > result) {
          result = value;
        }
      }
    }
    return result;
  }
  String get unavailableMessage {
    if (!connected) {
      return 'Connect a BLE device to receive readings.';
    }
    if (demoMode) {
      return 'Waiting for simulated readings.';
    }
    return 'Waiting for sensor data, or this measurement '
        'is not supported by your device.';
  }
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final t = theme.textTheme;
    final scheme = theme.colorScheme;
    final metricColor =
    available ? colors.first : Colors.grey;
    final h = context.watch<HealthProvider>();
    return LayoutBuilder(
      builder: (context, bounds) {
        final compact = bounds.maxWidth < 360 || bounds.maxHeight < 360;
        final largeText = MediaQuery.textScalerOf(context).scale(14) > 19;
        final padding = compact ? 8.0 : 16.0;
        final wide = bounds.maxWidth >= 820 && !largeText;
        final readingCard = Card(
          child: Padding(
            padding: EdgeInsets.all(compact ? 12 : 20),
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: metricColor.withValues(
                      alpha: 0.10,
                    ),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    icon,
                    size: compact ? 28 : 36,
                    color: metricColor,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  title,
                  style: t.titleLarge,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 12),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Row(
                    mainAxisAlignment:
                    MainAxisAlignment.center,
                    crossAxisAlignment:
                    CrossAxisAlignment.baseline,
                    textBaseline:
                    TextBaseline.alphabetic,
                    children: [
                      Text(
                        value,
                        style: t.displayMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: metricColor,
                        ),
                      ),
                      if (available) ...[
                        const SizedBox(width: 6),
                        Text(
                          unit,
                          style: t.titleMedium,
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                if (available && status != null)
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: StatusChip(status!),
                  )
                else
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.grey.withValues(
                        alpha: 0.12,
                      ),
                      borderRadius:
                      BorderRadius.circular(20),
                    ),
                    child: const Text(
                      'Unavailable',
                      style: TextStyle(
                        color: Colors.grey,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                const SizedBox(height: 10),
                Text(
                  available
                      ? demoMode
                      ? 'Simulated reading'
                      : 'Latest sensor reading'
                      : unavailableMessage,
                  style: t.bodySmall,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 12),
                const Divider(),
                Text(
                  range,
                  style: t.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        );
        final trendCard = Card(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              12, 20, 20, 16,
            ),
            child: Column(
              children: [
                if (!hasChartData)
                  _buildEmptyChart(context)
                else
                  LayoutBuilder(
                    builder: (context, chartBounds) {
                      final height = (chartBounds.maxWidth * 0.48)
                          .clamp(180.0, 360.0).toDouble();
                      return SizedBox(
                        height: height,
                        child: _buildChart(context),
                      );
                    },
                  ),
                if (hasChartData) ...[
                  const SizedBox(height: 16),
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 16,
                    runSpacing: 8,
                    children: [
                      for (
                      int i = 0;
                      i < labels.length;
                      i++
                      )
                        Row(
                          mainAxisSize:
                          MainAxisSize.min,
                          children: [
                            Container(
                              width: 12,
                              height: 12,
                              decoration: BoxDecoration(
                                color: colors[i],
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(labels[i], style: t.bodySmall),
                            ),
                          ],
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Latest ${HealthProvider.maxPoints} '
                        'readings (sample order)',
                    textAlign: TextAlign.center,
                    style: t.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
        final stats = <Widget>[
          if (hasChartData)
            for (var i = 0; i < series.length; i++)
              if (series[i].any((v) => v.isFinite))
                _StatisticsCard(
                  title: labels[i],
                  values: series[i],
                  color: colors[i],
                  unit: unit,
                ),
        ];
        return SingleChildScrollView(
          padding: EdgeInsets.all(padding),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1200),
              child: SizedBox(
                width: double.infinity,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _DataSourceBanner(health: h),
                    const SizedBox(height: 12),
                    if (wide)
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(flex: 2, child: readingCard),
                          const SizedBox(width: 16),
                          Expanded(
                            flex: 3,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                const SectionTitle('Recent Trend'),
                                trendCard,
                              ],
                            ),
                          ),
                        ],
                      )
                    else ...[
                      readingCard,
                      const SectionTitle('Recent Trend'),
                      trendCard,
                    ],
                    if (stats.isNotEmpty) ...[
                      const SectionTitle('Reading Statistics'),
                      _AdaptiveStatistics(children: stats),
                    ],
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: demoMode
                            ? Colors.orange.withValues(alpha: 0.08)
                            : scheme.surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        crossAxisAlignment:
                        CrossAxisAlignment.start,
                        children: [
                          Icon(
                            demoMode
                                ? Icons.warning_amber_rounded
                                : Icons.info_outline,
                            color: demoMode
                                ? Colors.orange
                                : scheme.primary,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              demoMode
                                  ? 'These readings are simulated for '
                                  'application testing.'
                                  : 'Only received sensor readings are '
                                  'displayed. Reference ranges and '
                                  'status indicators are informational '
                                  'and are not medical diagnoses.',
                              style: t.bodySmall,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    const Disclaimer(),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
  Widget _buildEmptyChart(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(
            Icons.show_chart,
            size: 48,
            color: Colors.grey,
          ),
          const SizedBox(height: 12),
          Text(
            available
                ? 'Collecting readings...'
                : 'No sensor data',
            style: t.titleMedium,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(
            available
                ? 'At least two readings are required.'
                : unavailableMessage,
            style: t.bodySmall,
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
  Widget _buildChart(BuildContext context) {
    final axisWidth = (MediaQuery.textScalerOf(context).scale(12) * 4.2)
        .clamp(42.0, 100.0).toDouble();
    return LineChart(
      LineChartData(
        minY: chartMinY,
        maxY: chartMaxY,
        gridData: const FlGridData(
          drawVerticalLine: false,
        ),
        borderData: FlBorderData(
          show: false,
        ),
        titlesData: FlTitlesData(
          topTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: false,
            ),
          ),
          rightTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: false,
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: false,
            ),
          ),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: axisWidth,
            ),
          ),
        ),
        lineBarsData: [
          for (
          int i = 0;
          i < series.length;
          i++
          )
            if (series[i].any((v) => v.isFinite))
              LineChartBarData(
                spots: [
                  for (
                  int j = 0;
                  j < series[i].length;
                  j++
                  )
                    if (series[i][j].isFinite)
                      FlSpot(
                        j.toDouble(),
                        series[i][j],
                      ),
                ],
                isCurved: false,
                color: colors[i],
                barWidth: 3,
                isStrokeCapRound: true,
                dotData: FlDotData(
                  show: series[i].length == 1,
                ),
                belowBarData: BarAreaData(
                  show: i == 0,
                  color: colors[i].withValues(
                    alpha: 0.12,
                  ),
                ),
              ),
        ],
      ),
    );
  }
}

class _StatisticsCard extends StatelessWidget {
  final String title;
  final List<double> values;
  final Color color;
  final String unit;
  const _StatisticsCard({
    required this.title,
    required this.values,
    required this.color,
    required this.unit,
  });
  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final validValues = values
        .where((value) => value.isFinite)
        .toList();
    if (validValues.isEmpty) {
      return const SizedBox.shrink();
    }
    final minimum = validValues.reduce(
          (a, b) => a < b ? a : b,
    );
    final maximum = validValues.reduce(
          (a, b) => a > b ? a : b,
    );
    final average = validValues.reduce(
          (a, b) => a + b,
    ) /
        validValues.length;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment:
          CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: t.titleMedium,
            ),
            const SizedBox(height: 16),
            LayoutBuilder(
              builder: (context, bounds) {
                final largeText = MediaQuery.textScalerOf(context).scale(14) > 19;
                final columns = bounds.maxWidth < 270 || largeText ? 1 : 3;
                const gap = 8.0;
                final width = (bounds.maxWidth - gap * (columns - 1)) / columns;
                return Wrap(
                  spacing: gap,
                  runSpacing: 12,
                  children: [
                    SizedBox(width: width, child: _stat(context, 'Minimum', minimum)),
                    SizedBox(width: width, child: _stat(context, 'Average', average)),
                    SizedBox(width: width, child: _stat(context, 'Maximum', maximum)),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
  Widget _stat(
      BuildContext context,
      String label,
      double value,
      ) {
    final t = Theme.of(context).textTheme;
    return Column(
      children: [
        Text(
          label,
          style: t.bodySmall,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 6),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            value.toStringAsFixed(1),
            style: t.titleLarge?.copyWith(
              color: color,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        Text(
          unit,
          style: t.bodySmall,
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}

class _AdaptiveStatistics extends StatelessWidget {
  final List<Widget> children;
  const _AdaptiveStatistics({required this.children});
  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, bounds) {
        final largeText = MediaQuery.textScalerOf(context).scale(14) > 19;
        final columns = bounds.maxWidth >= 720 && children.length > 1 && !largeText ? 2 : 1;
        const gap = 12.0;
        final width = (bounds.maxWidth - gap * (columns - 1)) / columns;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (final child in children)
              SizedBox(width: width, child: child),
          ],
        );
      },
    );
  }
}