import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/health_provider.dart';
import '../providers/profile_provider.dart';
import '../utils/status.dart';
import '../widgets/common.dart';

class DashboardScreen extends StatelessWidget {
  final void Function(int) onNavigate;

  const DashboardScreen({
    super.key,
    required this.onNavigate,
  });

  @override
  Widget build(BuildContext context) {
    final h = context.watch<HealthProvider>();
    final p = context.watch<ProfileProvider>();

    final theme = Theme.of(context);
    final t = theme.textTheme;
    final colors = theme.colorScheme;

    final hasScore = h.hasHealthScore;
    final score = h.healthScore(p.stepGoal);

    final scoreColor = !hasScore
        ? Colors.grey
        : score >= 80
        ? levelColor(Level.good)
        : score >= 60
        ? levelColor(Level.warn)
        : levelColor(Level.bad);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          'Hello, ${p.name} 👋',
          style: t.headlineSmall?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),

        const SizedBox(height: 6),

        Text(
          'Monitor your health and daily activity.',
          style: t.bodyMedium?.copyWith(
            color: colors.onSurfaceVariant,
          ),
        ),

        const SizedBox(height: 12),

        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: h.demoMode
                ? Colors.orange.withValues(alpha: 0.10)
                : h.connected
                ? Colors.green.withValues(alpha: 0.10)
                : colors.surfaceContainerHighest,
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
                color: h.demoMode
                    ? Colors.orange
                    : h.connected
                    ? Colors.green
                    : Colors.grey,
              ),

              const SizedBox(width: 10),

              Expanded(
                child: Column(
                  crossAxisAlignment:
                  CrossAxisAlignment.start,
                  children: [
                    Text(
                      h.connecting
                          ? 'Connecting to device...'
                          : h.demoMode
                          ? 'Demo Mode'
                          : h.connected
                          ? 'Real BLE Mode'
                          : 'No Device Connected',
                      style: t.titleSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),

                    const SizedBox(height: 3),

                    Text(
                      h.connecting
                          ? 'Please wait.'
                          : h.demoMode
                          ? 'Displaying simulated health data.'
                          : h.connected
                          ? 'Receiving supported sensor data.'
                          : 'Connect a BLE device to monitor health.',
                      style: t.bodySmall,
                    ),
                  ],
                ),
              ),

              if (!h.connected && !h.connecting)
                IconButton(
                  onPressed: () => onNavigate(5),
                  icon: const Icon(
                    Icons.arrow_forward_ios,
                    size: 18,
                  ),
                ),
            ],
          ),
        ),

        const SizedBox(height: 12),

        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [

                SizedBox(
                  width: 96,
                  height: 96,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [

                      SizedBox.expand(
                        child: CircularProgressIndicator(
                          value: hasScore
                              ? score / 100
                              : 0.0,
                          strokeWidth: 9,
                          color: scoreColor,
                          backgroundColor:
                          scoreColor.withValues(
                            alpha: 0.15,
                          ),
                        ),
                      ),

                      Text(
                        hasScore ? '$score' : '--',
                        style: t.headlineMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: scoreColor,
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(width: 16),

                Expanded(
                  child: Column(
                    crossAxisAlignment:
                    CrossAxisAlignment.start,
                    children: [

                      Text(
                        h.demoMode
                            ? 'Demo Health Score'
                            : 'Health Score',
                        style: t.titleLarge,
                      ),

                      const SizedBox(height: 4),

                      Text(
                        !hasScore
                            ? 'Insufficient sensor data to '
                            'calculate a health score.'
                            : score >= 80
                            ? 'High score based on the '
                            'available readings.'
                            : score >= 60
                            ? 'Some readings may '
                            'need attention.'
                            : 'Review the available '
                            'health readings.',
                        style: t.bodyMedium,
                      ),

                      const SizedBox(height: 8),

                      ActionChip(
                        avatar: Icon(
                          h.connected
                              ? Icons.bluetooth_connected
                              : Icons.bluetooth_disabled,
                          size: 18,
                        ),

                        label: Text(
                          h.connected
                              ? h.deviceName
                              : 'Connect Device',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),

                        onPressed: () => onNavigate(5),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),

        if (h.connected) ...[
          const SizedBox(height: 8),

          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [

                  Icon(
                    Icons.battery_full,
                    color: !h.hasBattery
                        ? Colors.grey
                        : h.battery <= 20
                        ? Colors.red
                        : Colors.green,
                  ),

                  const SizedBox(width: 8),

                  Expanded(
                    child: Text(
                      h.hasBattery
                          ? 'Battery: ${h.battery}%'
                          : 'Battery: N/A',
                      style: t.bodyMedium,
                    ),
                  ),

                  TextButton.icon(
                    onPressed: h.syncing || h.connecting
                        ? null
                        : h.syncData,

                    icon: h.syncing
                        ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                      ),
                    )
                        : const Icon(Icons.sync),

                    label: Text(
                      h.syncing ? 'Syncing...' : 'Sync',
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],

        if (h.error != null) ...[
          const SizedBox(height: 8),

          Card(
            color: colors.errorContainer,
            child: ListTile(
              leading: Icon(
                Icons.error_outline,
                color: colors.onErrorContainer,
              ),

              title: Text(
                h.error!,
                style: TextStyle(
                  color: colors.onErrorContainer,
                ),
              ),

              trailing: IconButton(
                onPressed: h.clearError,
                icon: const Icon(Icons.close),
              ),
            ),
          ),
        ],

        const SectionTitle('Today'),

        LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;

            // Responsive grid columns
            final int columns = width < 280
                ? 1
                : width < 600
                ? 2
                : width < 900
                ? 3
                : 4;

            // Responsive card height
            final double cardHeight = width < 360
                ? 145
                : width < 600
                ? 150
                : width < 900
                ? 155
                : 160;

            return GridView.count(
              crossAxisCount: columns,
              shrinkWrap: true,
              physics:
              const NeverScrollableScrollPhysics(),

              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              mainAxisExtent: cardHeight,

              children: [

                MetricCard(
                  icon: Icons.favorite,
                  label: 'Heart Rate',

                  value: h.hasHeartRate
                      ? '${h.heartRate.round()}'
                      : 'N/A',

                  unit: h.hasHeartRate ? 'bpm' : '',

                  color: h.hasHeartRate
                      ? Colors.redAccent
                      : Colors.grey,

                  status: h.hasHeartRate
                      ? hrStatus(h.heartRate)
                      : null,

                  onTap: () => onNavigate(1),
                ),

                MetricCard(
                  icon: Icons.air,
                  label: 'SpO₂',

                  value: h.hasSpO2
                      ? '${h.spo2.round()}'
                      : 'N/A',

                  unit: h.hasSpO2 ? '%' : '',

                  color: h.hasSpO2
                      ? Colors.blue
                      : Colors.grey,

                  status: h.hasSpO2
                      ? spo2Status(h.spo2)
                      : null,

                  onTap: () => onNavigate(1),
                ),
                MetricCard(
                  icon: Icons.speed,
                  label: 'Blood Pressure',

                  value: h.hasBloodPressure
                      ? '${h.systolic.round()}/'
                      '${h.diastolic.round()}'
                      : 'N/A',

                  unit: h.hasBloodPressure
                      ? 'mmHg'
                      : '',

                  color: h.hasBloodPressure
                      ? Colors.purple
                      : Colors.grey,

                  status: h.hasBloodPressure
                      ? bpStatus(
                    h.systolic,
                    h.diastolic,
                  )
                      : null,

                  onTap: () => onNavigate(1),
                ),

                MetricCard(
                  icon: Icons.thermostat,
                  label: 'Temperature',

                  value: h.hasTemperature
                      ? h.temperature.toStringAsFixed(1)
                      : 'N/A',

                  unit: h.hasTemperature ? '°C' : '',

                  color: h.hasTemperature
                      ? Colors.orange
                      : Colors.grey,

                  status: h.hasTemperature
                      ? tempStatus(h.temperature)
                      : null,

                  onTap: () => onNavigate(1),
                ),

                MetricCard(
                  icon: Icons.directions_walk,
                  label: 'Steps',

                  value: h.hasActivityData
                      ? '${h.steps}'
                      : 'N/A',

                  unit: h.hasActivityData
                      ? '/ ${p.stepGoal}'
                      : '',

                  color: h.hasActivityData
                      ? Colors.teal
                      : Colors.grey,

                  onTap: () => onNavigate(2),
                ),

                MetricCard(
                  icon: Icons.local_fire_department,
                  label: 'Calories',

                  value: h.healthData.calories != null
                      ? '${h.healthData.calories!.round()}'
                      : 'N/A',

                  unit: h.healthData.calories != null
                      ? 'kcal'
                      : '',

                  color: h.healthData.calories != null
                      ? Colors.deepOrange
                      : Colors.grey,

                  onTap: () => onNavigate(2),
                ),

                MetricCard(
                  icon: Icons.timer,
                  label: 'Activity',

                  value: h.demoMode
                      ? '${h.activeMinutes}'
                      : 'N/A',

                  unit: h.demoMode
                      ? 'min active'
                      : '',

                  color: h.demoMode
                      ? Colors.indigo
                      : Colors.grey,

                  onTap: () => onNavigate(2),
                ),

                MetricCard(
                  icon: Icons.smart_toy,
                  label: 'AI Insights',

                  value: 'View',
                  unit: '',

                  color: Colors.green,

                  onTap: () => onNavigate(3),
                ),
              ],
            );
          },
        ),

        const SizedBox(height: 16),

        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: colors.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            crossAxisAlignment:
            CrossAxisAlignment.start,
            children: [

              Icon(
                Icons.info_outline,
                color: colors.primary,
              ),

              const SizedBox(width: 10),

              Expanded(
                child: Text(
                  h.demoMode
                      ? 'All readings are simulated for '
                      'demonstration and testing.'
                      : h.connected
                      ? 'Only readings received from your '
                      'BLE device are displayed. N/A means '
                      'the sensor is unsupported or no '
                      'reading has been received.'
                      : 'Connect a compatible BLE device '
                      'or enable Demo Mode from the '
                      'Device screen.',

                  style: t.bodySmall,
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 12),

        const Disclaimer(),
      ],
    );
  }
}