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

                Row(
                  children: [
                    const Icon(
                      Icons.favorite,
                      color: Colors.red,
                    ),

                    const SizedBox(width: 8),

                    Expanded(
                      child: Text(
                        h.connected && h.hasHeartRate
                            ? 'Heart Rate: '
                            '${h.heartRate.toStringAsFixed(0)} BPM'
                            : 'Heart Rate: Unavailable',
                      ),
                    ),
                  ],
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
                            !h.connecting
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
                        onPressed: h.connecting || h.syncing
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

        const SectionTitle('Supported Health Services'),

        Card(
          child: Column(
            children: [
              ListTile(
                leading: const Icon(
                  Icons.favorite,
                  color: Colors.red,
                ),

                title: const Text('Heart Rate'),

                subtitle: const Text(
                  'Service: 180D | Characteristic: 2A37',
                ),

                trailing: Icon(
                  h.connected && h.hasHeartRate
                      ? Icons.check_circle
                      : Icons.remove_circle_outline,

                  color: h.connected && h.hasHeartRate
                      ? Colors.green
                      : Colors.grey,
                ),
              ),

              const Divider(height: 1),

              ListTile(
                leading: const Icon(
                  Icons.battery_full,
                  color: Colors.green,
                ),

                title: const Text('Battery Level'),

                subtitle: const Text(
                  'Service: 180F | Characteristic: 2A19',
                ),

                trailing: Icon(
                  h.connected && h.hasBattery
                      ? Icons.check_circle
                      : Icons.remove_circle_outline,

                  color: h.connected && h.hasBattery
                      ? Colors.green
                      : Colors.grey,
                ),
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
                      : 'Real BLE devices must expose compatible '
                      'Heart Rate (0x180D) or Battery (0x180F) '
                      'services to provide those readings. '
                      'Unsupported health measurements '
                      'are displayed as unavailable.',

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