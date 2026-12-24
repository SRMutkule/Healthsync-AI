import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/health_provider.dart';
import '../widgets/common.dart';

class DeviceScreen extends StatelessWidget {
  const DeviceScreen({super.key});

  String _ago(DateTime? d) {
    if (d == null) return 'Never';

    final s = DateTime.now().difference(d);

    if (s.inSeconds < 60) return 'Just now';
    if (s.inMinutes < 60) return '${s.inMinutes} min ago';
    if (s.inHours < 24) return '${s.inHours} h ago';

    return '${s.inDays} days ago';
  }

  // Bluetooth signal strength
  String _signalStrength(int rssi) {
    if (rssi >= -50) return 'Excellent';
    if (rssi >= -65) return 'Good';
    if (rssi >= -80) return 'Fair';

    return 'Weak';
  }

  IconData _signalIcon(int rssi) {
    if (rssi >= -50) {
      return Icons.signal_cellular_alt;
    }

    if (rssi >= -65) {
      return Icons.signal_cellular_alt_2_bar;
    }

    return Icons.signal_cellular_alt_1_bar;
  }

  Color _signalColor(int rssi) {
    if (rssi >= -65) return Colors.green;
    if (rssi >= -80) return Colors.orange;

    return Colors.red;
  }

  Color _batteryColor(int battery) {
    if (battery <= 20) return Colors.red;
    if (battery <= 50) return Colors.orange;

    return Colors.green;
  }

  Widget _readingRow(IconData icon, Color color, String reading) {
    return Row(
      children: [
        Icon(icon, color: color),
        const SizedBox(width: 8),
        Expanded(child: Text(reading)),
      ],
    );
  }

  Widget _serviceTile({
    required HealthProvider h,
    required IconData icon,
    required Color color,
    required String title,
    required String source,
    required bool received,
  }) {
    final available = h.connected && received;
    final String status;

    if (!h.connected) {
      status = 'Not connected';
    } else if (h.demoMode) {
      status = available ? 'Simulated reading' : 'Unavailable';
    } else {
      status = available ? 'Reading received' : 'No reading received';
    }

    return ListTile(
      leading: Icon(icon, color: color),
      title: Text(title),
      subtitle: Text(
        h.demoMode ? status : '$source\n$status',
      ),
      trailing: Icon(
        available
            ? h.demoMode
            ? Icons.science_outlined
            : Icons.check_circle
            : Icons.remove_circle_outline,
        color: available
            ? h.demoMode
            ? Colors.orange
            : Colors.green
            : Colors.grey,
      ),
    );
  }

  Widget _measurementControls(BuildContext context, HealthProvider h) {
    final theme = Theme.of(context);
    final canSend = h.canRequestMoyoungMeasurement &&
        !h.measurementCommandBusy &&
        !h.syncing &&
        !h.connecting;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Moyoung V2 controls', style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            Text(
              h.canRequestMoyoungMeasurement
                  ? 'Experimental remote commands. Readings update only '
                  'when the watch sends a measurement.'
                  : 'Measurement command channel is unavailable. '
                  'Try starting measurements directly on the watch.',
              style: theme.textTheme.bodySmall,
            ),
            if (h.measurementCommandBusy) ...[
              const SizedBox(height: 12),
              const LinearProgressIndicator(),
              const SizedBox(height: 6),
              const Text('Sending command…'),
            ],
            const SizedBox(height: 16),
            const Text('Heart rate'),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                FilledButton.tonalIcon(
                  onPressed: canSend ? h.startHeartRateMeasurement : null,
                  icon: const Icon(Icons.play_arrow),
                  label: const Text('Start heart rate'),
                ),
                OutlinedButton.icon(
                  onPressed: canSend ? h.stopHeartRateMeasurement : null,
                  icon: const Icon(Icons.stop),
                  label: const Text('Stop'),
                ),
              ],
            ),
            const SizedBox(height: 16),
            const Text('SpO₂'),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                FilledButton.tonalIcon(
                  onPressed: canSend ? h.startSpO2Measurement : null,
                  icon: const Icon(Icons.play_arrow),
                  label: const Text('Start SpO₂'),
                ),
                OutlinedButton.icon(
                  onPressed: canSend ? h.stopSpO2Measurement : null,
                  icon: const Icon(Icons.stop),
                  label: const Text('Stop'),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              'For blood pressure, start a measurement on the watch if '
                  'available. Remote blood-pressure commands are not implemented.',
              style: theme.textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final h = context.watch<HealthProvider>();
    final theme = Theme.of(context);
    final t = theme.textTheme;
    final colors = theme.colorScheme;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [

                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: h.connected
                            ? Colors.blue.withValues(alpha: 0.1)
                            : colors.surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: h.connecting
                          ? const SizedBox(
                        width: 30,
                        height: 30,
                        child: CircularProgressIndicator(
                          strokeWidth: 3,
                        ),
                      )
                          : Icon(
                        h.connected
                            ? Icons.bluetooth_connected
                            : Icons.bluetooth_disabled,
                        size: 32,
                        color: h.connected
                            ? Colors.blue
                            : Colors.grey,
                      ),
                    ),

                    const SizedBox(width: 12),

                    Expanded(
                      child: Column(
                        crossAxisAlignment:
                        CrossAxisAlignment.start,
                        children: [
                          Text(
                            h.connecting
                                ? 'Connecting...'
                                : h.connected
                                ? 'Connected'
                                : 'Not connected',
                            style: t.titleLarge,
                          ),

                          const SizedBox(height: 4),

                          Text(
                            'Device: ${h.deviceName}',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),

                // Real or Demo mode indicator
                if (h.connected) ...[
                  const SizedBox(height: 12),

                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: h.demoMode
                          ? Colors.orange.withValues(alpha: 0.12)
                          : Colors.green.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          h.demoMode
                              ? Icons.science_outlined
                              : Icons.sensors,
                          size: 16,
                          color: h.demoMode
                              ? Colors.orange
                              : Colors.green,
                        ),

                        const SizedBox(width: 6),

                        Text(
                          h.demoMode
                              ? 'Demo Mode'
                              : 'Real BLE Device',
                          style: TextStyle(
                            color: h.demoMode
                                ? Colors.orange
                                : Colors.green,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],

                const Divider(height: 28),

                Row(
                  children: [
                    Icon(
                      Icons.battery_full,
                      color: h.connected && h.hasBattery
                          ? _batteryColor(h.battery)
                          : Colors.grey,
                    ),

                    const SizedBox(width: 8),

                    Text(
                      h.connected && h.hasBattery
                          ? 'Battery: ${h.battery}%'
                          : 'Battery: Unavailable',
                    ),
                  ],
                ),

                if (h.connected && h.hasBattery) ...[
                  const SizedBox(height: 10),

                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: LinearProgressIndicator(
                      value: (h.battery / 100)
                          .clamp(0.0, 1.0)
                          .toDouble(),
                      minHeight: 8,
                      color: _batteryColor(h.battery),
                      backgroundColor:
                      colors.surfaceContainerHighest,
                    ),
                  ),
                ],

                const SizedBox(height: 16),

                _readingRow(
                  Icons.favorite,
                  Colors.red,
                  h.connected && h.hasHeartRate
                      ? 'Heart Rate: ${h.heartRate.round()} bpm'
                      : 'Heart Rate: Unavailable',
                ),
                const SizedBox(height: 16),

                _readingRow(
                  Icons.air,
                  Colors.blue,
                  h.connected && h.hasSpO2
                      ? 'SpO₂: ${h.spo2.round()}%'
                      : 'SpO₂: Unavailable',
                ),
                const SizedBox(height: 16),

                _readingRow(
                  Icons.speed,
                  Colors.purple,
                  h.connected && h.hasBloodPressure
                      ? 'Blood Pressure: ${h.systolic.round()}/'
                      '${h.diastolic.round()} mmHg'
                      : 'Blood Pressure: Unavailable',
                ),
                const SizedBox(height: 16),

                _readingRow(
                  Icons.thermostat,
                  Colors.orange,
                  h.connected && h.hasTemperature
                      ? 'Temperature: ${h.temperature.toStringAsFixed(1)} °C'
                      : 'Temperature: Unavailable',
                ),
                const SizedBox(height: 16),
                _readingRow(
                  Icons.directions_walk,
                  Colors.teal,
                  h.connected && h.hasActivityData
                      ? 'Steps: ${h.steps}'
                      : 'Steps: Unavailable',
                ),
                const SizedBox(height: 16),
                _readingRow(
                  Icons.local_fire_department,
                  Colors.deepOrange,
                  h.connected && h.healthData.calories != null
                      ? 'Estimated calories: ${h.healthData.calories!.round()} kcal'
                      : 'Calories: Unavailable',
                ),
                const SizedBox(height: 16),
                _readingRow(
                  Icons.route,
                  Colors.blue,
                  h.connected && h.healthData.distance != null
                      ? 'Distance: ${h.healthData.distance!.toStringAsFixed(2)} km'
                      : 'Distance: Unavailable',
                ),
                const SizedBox(height: 16),

                Row(
                  children: [
                    const Icon(Icons.sync),

                    const SizedBox(width: 8),

                    Expanded(
                      child: Text(
                        'Last sync: ${_ago(h.lastSync)}',
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 20),

                Row(
                  children: [
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: h.connected &&
                            !h.syncing &&
                            !h.connecting &&
                            !h.measurementCommandBusy
                            ? h.syncData
                            : null,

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
                          h.syncing
                              ? 'Syncing...'
                              : 'Sync Data',
                        ),
                      ),
                    ),

                    if (h.connected) ...[
                      const SizedBox(width: 8),

                      OutlinedButton(
                        onPressed: h.connecting ||
                            h.syncing ||
                            h.measurementCommandBusy
                            ? null
                            : h.disconnect,

                        child: const Text('Disconnect'),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ),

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

        if (h.connected && !h.demoMode && !h.connecting) ...[
          const SizedBox(height: 8),
          if (h.supportsMoyoungV2)
            _measurementControls(context, h)
          else
            const Card(
              child: ListTile(
                leading: Icon(Icons.info_outline),
                title: Text('Waiting for BLE measurements'),
                subtitle: Text(
                  'Start a measurement on the watch if available. '
                      'HealthSync displays compatible notifications when received.',
                ),
              ),
            ),
        ],

        const SizedBox(height: 12),

        const SectionTitle('BLE Connection'),

        const SizedBox(height: 8),

        Row(
          children: [
            Expanded(
              child: FilledButton.tonalIcon(
                onPressed: h.connecting || h.connected
                    ? null
                    : h.scanning
                    ? h.stopScan
                    : h.scan,

                icon: h.scanning
                    ? const Icon(Icons.stop_circle_outlined)
                    : const Icon(Icons.bluetooth_searching),

                label: Text(
                  h.scanning
                      ? 'Stop Scan'
                      : 'Scan for devices',
                ),
              ),
            ),

            const SizedBox(width: 8),

            OutlinedButton.icon(
              onPressed: h.connected ||
                  h.connecting ||
                  h.scanning
                  ? null
                  : h.connectDemo,

              icon: const Icon(Icons.science),

              label: const Text('Demo band'),
            ),
          ],
        ),

        const SizedBox(height: 12),

        if (h.scanning) ...[
          const LinearProgressIndicator(),

          const SizedBox(height: 12),

          const Center(
            child: Text('Searching for nearby BLE devices...'),
          ),

          const SizedBox(height: 12),
        ],

        if (h.scanResults.isNotEmpty) ...[
          SectionTitle(
            'Available Devices (${h.scanResults.length})',
          ),

          const SizedBox(height: 8),
        ],

        // No devices found
        if (h.scanResults.isEmpty &&
            !h.scanning &&
            !h.connected)

          Card(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  Icon(
                    Icons.bluetooth_searching,
                    size: 48,
                    color: colors.outline,
                  ),

                  const SizedBox(height: 12),

                  Text(
                    'No devices found',
                    style: t.titleMedium,
                  ),

                  const SizedBox(height: 8),

                  Text(
                    'Turn on your BLE device and make sure '
                        'it is advertising. Then tap Scan.',
                    style: t.bodyMedium,
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ),

        for (final r in h.scanResults)

          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: colors.primaryContainer,
                          borderRadius: BorderRadius.circular(12),
                        ),

                        child: Icon(
                          Icons.bluetooth,
                          color: colors.onPrimaryContainer,
                        ),
                      ),

                      const SizedBox(width: 12),

                      Expanded(
                        child: Column(
                          crossAxisAlignment:
                          CrossAxisAlignment.start,
                          children: [
                            Text(
                              r.device.platformName.isEmpty
                                  ? 'Unknown BLE Device'
                                  : r.device.platformName,

                              style: t.titleMedium,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),

                            const SizedBox(height: 4),

                            Text(
                              r.device.remoteId.str,
                              style: t.bodySmall,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),

                      Icon(
                        _signalIcon(r.rssi),
                        color: _signalColor(r.rssi),
                      ),
                    ],
                  ),

                  const SizedBox(height: 12),

                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${_signalStrength(r.rssi)} signal'
                              ' • ${r.rssi} dBm',

                          style: t.bodySmall?.copyWith(
                            color: _signalColor(r.rssi),
                          ),
                        ),
                      ),

                      FilledButton(
                        onPressed: h.connected || h.connecting
                            ? null
                            : () => h.connect(r.device),

                        child: Text(
                          h.connecting
                              ? 'Connecting...'
                              : 'Connect',
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),

        const SizedBox(height: 16),

        const SectionTitle('Measurement data sources'),

        Card(
          child: Column(
            children: [
              _serviceTile(
                h: h,
                icon: Icons.favorite,
                color: Colors.red,
                title: 'Heart Rate',
                source: '180D / 2A37 or Moyoung V2 FEE3',
                received: h.hasHeartRate,
              ),
              const Divider(height: 1),
              _serviceTile(
                h: h,
                icon: Icons.air,
                color: Colors.blue,
                title: 'SpO₂',
                source: 'Moyoung V2 FEEA / FEE3 (0x6B)',
                received: h.hasSpO2,
              ),
              const Divider(height: 1),
              _serviceTile(
                h: h,
                icon: Icons.speed,
                color: Colors.purple,
                title: 'Blood Pressure',
                source: 'Moyoung V2 FEEA / FEE3 (0x69)',
                received: h.hasBloodPressure,
              ),
              const Divider(height: 1),
              _serviceTile(
                h: h,
                icon: Icons.battery_full,
                color: Colors.green,
                title: 'Battery Level',
                source: '180F / 2A19',
                received: h.hasBattery,
              ),
              const Divider(height: 1),
              _serviceTile(
                h: h,
                icon: Icons.directions_walk,
                color: Colors.teal,
                title: 'Steps, Distance & Calories',
                source: 'Moyoung V2 FEEA / FEE1',
                received: h.hasActivityData,
              ),
              const Divider(height: 1),
              _serviceTile(
                h: h,
                icon: Icons.thermostat,
                color: Colors.orange,
                title: 'Temperature',
                source: 'Health Thermometer 1809 / 2A1C',
                received: h.hasTemperature,
              ),
            ],
          ),
        ),

        const SizedBox(height: 12),

        Container(
          padding: const EdgeInsets.all(14),

          decoration: BoxDecoration(
            color: h.demoMode
                ? Colors.orange.withValues(alpha: 0.08)
                : colors.primaryContainer.withValues(alpha: 0.4),

            borderRadius: BorderRadius.circular(12),
          ),

          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                h.demoMode
                    ? Icons.warning_amber_rounded
                    : Icons.info_outline,

                color: h.demoMode
                    ? Colors.orange
                    : colors.primary,
              ),

              const SizedBox(width: 10),

              Expanded(
                child: Text(
                  h.demoMode
                      ? 'Demo mode is active. All health readings '
                      'are simulated for testing purposes.'
                      : 'Compatible watches may report heart rate, SpO₂, '
                      'blood pressure, battery and activity. Readings are the latest '
                      'values received, not necessarily continuous. '
                      'Sync Data refreshes battery and activity where supported. '
                      'Temperature requires a compatible thermometer service. '
                      'Watch readings and calorie estimates are informational.',

                  style: t.bodySmall,
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 16),
      ],
    );
  }
}