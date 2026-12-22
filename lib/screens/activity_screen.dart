import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/health_provider.dart';
import '../providers/profile_provider.dart';
import '../widgets/common.dart';

class ActivityScreen extends StatelessWidget {
  const ActivityScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final h = context.watch<HealthProvider>();
    final p = context.watch<ProfileProvider>();

    final theme = Theme.of(context);
    final t = theme.textTheme;
    final colors = theme.colorScheme;

    final data = h.healthData;

    final hasSteps = h.hasActivityData;
    final hasDistance = data.distance != null;
    final hasCalories = data.calories != null;
    final hasActiveTime = h.demoMode && h.connected;

    final steps = data.steps ?? 0;

    final progress = hasSteps && p.stepGoal > 0
        ? (steps / p.stepGoal)
        .clamp(0.0, 1.0)
        .toDouble()
        : 0.0;

    final progressColor =
    hasSteps ? Colors.teal : Colors.grey;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [

        Text(
          'Daily Activity',
          style: t.headlineSmall?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),

        const SizedBox(height: 4),

        Text(
          'Track your steps, distance and activity.',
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

              const SizedBox(width: 12),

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

                      style: t.titleSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),

                    const SizedBox(height: 4),

                    Text(
                      h.connecting
                          ? 'Please wait.'
                          : h.demoMode
                          ? 'Activity readings are simulated.'
                          : h.connected
                          ? hasSteps
                          ? 'Receiving activity data.'
                          : 'Activity data is unavailable.'
                          : 'Connect a compatible wearable.',

                      style: t.bodySmall,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 12),

        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),

            child: Column(
              children: [
                Text(
                  'Daily Step Progress',
                  style: t.titleLarge,
                ),

                const SizedBox(height: 20),

                SizedBox(
                  width: 160,
                  height: 160,

                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      SizedBox.expand(
                        child: CircularProgressIndicator(
                          value: progress,
                          strokeWidth: 12,
                          color: progressColor,

                          backgroundColor:
                          progressColor.withValues(
                            alpha: 0.15,
                          ),
                        ),
                      ),

                      Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.directions_walk,
                            size: 28,
                            color: progressColor,
                          ),

                          const SizedBox(height: 4),

                          Text(
                            hasSteps ? '$steps' : 'N/A',

                            style: t.headlineLarge?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: progressColor,
                            ),
                          ),

                          Text(
                            'of ${p.stepGoal} steps',
                            style: t.bodySmall,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 16),

                Text(
                  !hasSteps
                      ? 'Step data unavailable'
                      : progress >= 1
                      ? 'Goal reached! 🎉'
                      : '${(progress * 100).round()}%'
                      ' of your daily goal',

                  style: t.titleMedium,
                  textAlign: TextAlign.center,
                ),

                if (hasSteps) ...[
                  const SizedBox(height: 6),

                  Text(
                    progress >= 1
                        ? 'Daily step goal completed.'
                        : '${p.stepGoal - steps}'
                        ' steps remaining',

                    style: t.bodySmall?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),

        const SectionTitle('Activity Overview'),

        LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;

            final double cardHeight = width < 360
                ? 125
                : width < 600
                ? 130
                : width < 900
                ? 140
                : 150;

            final cards = <Widget>[

              // Steps
              SimpleMetricCard(
                icon: Icons.directions_walk,
                label: 'Steps',

                value: hasSteps ? '$steps' : 'N/A',

                unit: hasSteps ? 'steps' : '',

                color: hasSteps
                    ? Colors.teal
                    : Colors.grey,
              ),

              // Distance
              SimpleMetricCard(
                icon: Icons.route,
                label: 'Distance',

                value: hasDistance
                    ? data.distance!.toStringAsFixed(2)
                    : 'N/A',

                unit: hasDistance ? 'km' : '',

                color: hasDistance
                    ? Colors.blue
                    : Colors.grey,
              ),

              // Calories
              SimpleMetricCard(
                icon: Icons.local_fire_department,
                label: 'Calories',

                value: hasCalories
                    ? '${data.calories!.round()}'
                    : 'N/A',

                unit: hasCalories ? 'kcal' : '',

                color: hasCalories
                    ? Colors.deepOrange
                    : Colors.grey,
              ),

              // Active Time
              SimpleMetricCard(
                icon: Icons.timer,
                label: 'Active Time',

                value: hasActiveTime
                    ? '${h.activeMinutes}'
                    : 'N/A',

                unit: hasActiveTime ? 'min' : '',

                color: hasActiveTime
                    ? Colors.indigo
                    : Colors.grey,
              ),
            ];

            return GridView.builder(
              shrinkWrap: true,

              physics:
              const NeverScrollableScrollPhysics(),

              itemCount: cards.length,

              gridDelegate:
              SliverGridDelegateWithMaxCrossAxisExtent(
                maxCrossAxisExtent: 240,
                mainAxisExtent: cardHeight,
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
              ),

              itemBuilder: (context, index) {
                return cards[index];
              },
            );
          },
        ),

        const SectionTitle('Daily Step Goal'),

        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),

            child: Column(
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.flag_outlined,
                      color: Colors.teal,
                    ),

                    const SizedBox(width: 8),

                    Expanded(
                      child: Text(
                        'Set your daily goal',
                        style: t.titleMedium,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 12),

                Text(
                  '${p.stepGoal}',
                  style: t.headlineMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: Colors.teal,
                  ),
                ),

                Text(
                  'steps / day',
                  style: t.bodySmall,
                ),

                Slider(
                  value: p.stepGoal
                      .toDouble()
                      .clamp(2000.0, 20000.0)
                      .toDouble(),

                  min: 2000,
                  max: 20000,
                  divisions: 36,

                  label: '${p.stepGoal}',

                  activeColor: Colors.teal,

                  onChanged: (value) {
                    p.setStepGoal(value.round());
                  },
                ),

                Row(
                  mainAxisAlignment:
                  MainAxisAlignment.spaceBetween,

                  children: [
                    Text(
                      '2,000',
                      style: t.bodySmall,
                    ),

                    Text(
                      '20,000',
                      style: t.bodySmall,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),

        if (h.demoMode && h.connected) ...[
          const SectionTitle('Demo Controls'),

          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),

              child: Column(
                crossAxisAlignment:
                CrossAxisAlignment.stretch,

                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.science_outlined,
                        color: Colors.orange,
                      ),

                      const SizedBox(width: 8),

                      Expanded(
                        child: Text(
                          'Simulate Activity',
                          style: t.titleMedium,
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 8),

                  Text(
                    'Add simulated steps to test the '
                        'activity dashboard.',

                    style: t.bodySmall,
                  ),

                  const SizedBox(height: 12),

                  OutlinedButton.icon(
                    onPressed: () => h.addSteps(500),

                    icon: const Icon(Icons.add),

                    label: const Text('Add 500 Steps'),
                  ),

                  OutlinedButton.icon(
                    onPressed: () => h.addSteps(1000),

                    icon: const Icon(
                      Icons.directions_walk,
                    ),

                    label: const Text('Add 1000 Steps'),
                  ),
                ],
              ),
            ),
          ),
        ],

        if (h.connected && !h.demoMode) ...[
          const SizedBox(height: 12),

          FilledButton.tonalIcon(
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
              h.syncing ? 'Syncing...' : 'Sync Device',
            ),
          ),
        ],

        if (h.error != null) ...[
          const SizedBox(height: 12),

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

        const SizedBox(height: 16),

        Container(
          padding: const EdgeInsets.all(14),

          decoration: BoxDecoration(
            color: h.demoMode
                ? Colors.orange.withValues(alpha: 0.08)
                : colors.surfaceContainerHighest,

            borderRadius: BorderRadius.circular(12),
          ),

          child: Row(
            crossAxisAlignment:
            CrossAxisAlignment.start,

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
                      ? 'All activity readings are simulated. '
                      'Distance, calories and active time '
                      'are estimated for demonstration.'

                      : h.connected
                      ? 'Real activity tracking requires '
                      'compatible step, distance and '
                      'activity characteristics. '
                      'Unsupported readings are '
                      'displayed as N/A.'

                      : 'Connect a compatible BLE wearable '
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