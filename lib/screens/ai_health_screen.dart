import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/insight.dart';
import '../providers/health_provider.dart';
import '../providers/profile_provider.dart';
import '../services/ai_service.dart';
import '../utils/status.dart';
import '../widgets/common.dart';

class AiHealthScreen extends StatelessWidget {
  const AiHealthScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final h = context.watch<HealthProvider>();

    return DefaultTabController(
      length: 3,
      child: LayoutBuilder(
        builder: (context, bounds) {
          final keyboard = MediaQuery.viewInsetsOf(context).bottom > 0;
          final compact = bounds.maxWidth < 360 || bounds.maxHeight < 420;
          return Column(
            children: [
              if (!keyboard && bounds.maxHeight >= 420)
                Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 1100),
                    child: _DataSourceBanner(health: h),
                  ),
                ),
              if (!keyboard || bounds.maxHeight >= 220)
                TabBar(
                  isScrollable:
                      compact ||
                      MediaQuery.textScalerOf(context).scale(14) > 20,
                  tabs: [
                    Tab(
                      icon: compact ? null : const Icon(Icons.analytics),
                      text: 'Analysis',
                    ),
                    Tab(
                      icon: compact ? null : const Icon(Icons.lightbulb),
                      text: 'Tips',
                    ),
                    Tab(
                      icon: compact ? null : const Icon(Icons.chat),
                      text: 'Ask',
                    ),
                  ],
                ),
              const Expanded(
                child: TabBarView(
                  children: [_AnalysisTab(), _RecommendationsTab(), _AskTab()],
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

  const _DataSourceBanner({required this.health});

  @override
  Widget build(BuildContext context) {
    final h = health;
    final theme = Theme.of(context);

    final color = h.connecting
        ? theme.colorScheme.primary
        : h.demoMode
        ? Colors.orange
        : h.connected
        ? Colors.green
        : Colors.grey;

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 8),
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

          const SizedBox(width: 12),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  h.connecting
                      ? 'Connecting...'
                      : h.demoMode
                      ? 'Demo AI Analysis'
                      : h.connected
                      ? 'Real BLE Mode'
                      : 'No Device Connected',

                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 4),

                Text(
                  h.connecting
                      ? 'Please wait.'
                      : h.demoMode
                      ? 'Using simulated health readings.'
                      : h.connected
                      ? 'Using available sensor readings.'
                      : 'General health information only.',

                  style: theme.textTheme.bodySmall,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _AnalysisTab extends StatelessWidget {
  const _AnalysisTab();

  @override
  Widget build(BuildContext context) {
    final h = context.watch<HealthProvider>();
    final p = context.watch<ProfileProvider>();

    final theme = Theme.of(context);
    final t = theme.textTheme;

    final availableCount = [
      h.hasHeartRate,
      h.hasSpO2,
      h.hasBloodPressure,
      h.hasTemperature,
      h.hasActivityData,
    ].where((value) => value).length;

    final canAnalyze = AiService.hasHealthData(h);

    final List<Insight> items = canAnalyze
        ? AiService.analyze(h, p)
        : <Insight>[];

    return _AdaptivePage(
      children: [
        Text(
          'Health Analysis',
          style: t.headlineSmall?.copyWith(fontWeight: FontWeight.bold),
        ),

        const SizedBox(height: 6),

        Text('Review your available health measurements.', style: t.bodyMedium),

        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),

            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,

              children: [
                Text('Available Health Data', style: t.titleLarge),

                const SizedBox(height: 8),

                Text(
                  '$availableCount of 5 measurement '
                  'categories available',
                ),

                const SizedBox(height: 12),

                LinearProgressIndicator(
                  value: availableCount / 5,
                  minHeight: 8,
                  color: theme.colorScheme.primary,
                  borderRadius: BorderRadius.circular(8),
                ),

                const SizedBox(height: 12),

                _AdaptiveCards(
                  children: [
                    _SensorTile(
                      icon: Icons.favorite,
                      label: 'Heart Rate',
                      available: h.hasHeartRate,

                      value: h.hasHeartRate
                          ? '${h.heartRate.round()} bpm'
                          : 'N/A',
                    ),

                    _SensorTile(
                      icon: Icons.air,
                      label: 'SpO₂',
                      available: h.hasSpO2,

                      value: h.hasSpO2 ? '${h.spo2.round()}%' : 'N/A',
                    ),

                    _SensorTile(
                      icon: Icons.speed,
                      label: 'Blood Pressure',
                      available: h.hasBloodPressure,

                      value: h.hasBloodPressure
                          ? '${h.systolic.round()}/'
                                '${h.diastolic.round()} mmHg'
                          : 'N/A',
                    ),

                    _SensorTile(
                      icon: Icons.thermostat,
                      label: 'Temperature',
                      available: h.hasTemperature,

                      value: h.hasTemperature
                          ? '${h.temperature.toStringAsFixed(1)} °C'
                          : 'N/A',
                    ),

                    _SensorTile(
                      icon: Icons.directions_walk,
                      label: 'Activity',
                      available: h.hasActivityData,

                      value: h.hasActivityData ? '${h.steps} steps' : 'N/A',
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SectionTitle('Health Insights'),

        const SizedBox(height: 8),

        if (canAnalyze && items.isNotEmpty)
          for (final i in items)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: levelColor(i.level).withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          i.level == Level.good
                              ? Icons.check_circle_outline
                              : i.level == Level.warn
                              ? Icons.warning_amber_rounded
                              : Icons.error_outline_rounded,
                          color: levelColor(i.level),
                          size: 24,
                        ),
                      ),

                      const SizedBox(width: 12),

                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Wrap(
                              spacing: 8,
                              runSpacing: 6,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Text(
                                  i.title,
                                  style: t.titleSmall?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                                  softWrap: true,
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: levelColor(i.level)
                                        .withValues(alpha: 0.12),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    i.severityLabel,
                                    style: t.labelSmall?.copyWith(
                                      color: levelColor(i.level),
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ],
                            ),

                            const SizedBox(height: 8),

                            Text(i.detail, style: t.bodyMedium, softWrap: true),

                            if (i.hasRecommendation) ...[
                              const SizedBox(height: 12),

                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: Theme.of(context)
                                      .colorScheme
                                      .surfaceContainerHighest
                                      .withValues(alpha: 0.4),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Icon(
                                      Icons.lightbulb_outline_rounded,
                                      size: 18,
                                      color: Theme.of(context)
                                          .colorScheme
                                          .primary,
                                    ),

                                    const SizedBox(width: 8),

                                    Expanded(
                                      child: Text(
                                        i.recommendation!,
                                        style: t.bodySmall,
                                        softWrap: true,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            )
        else
          Card(
            child: SizedBox(
              width: double.infinity,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 24,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Theme.of(context).colorScheme.primaryContainer,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        !h.connected && !h.demoMode
                            ? Icons.bluetooth_disabled_rounded
                            : !canAnalyze
                            ? Icons.monitor_heart_outlined
                            : Icons.analytics_outlined,
                        size: 32,
                        color: Theme.of(context).colorScheme.onPrimaryContainer,
                      ),
                    ),

                    const SizedBox(height: 16),

                    Text(
                      !h.connected && !h.demoMode
                          ? 'No Device Connected'
                          : !canAnalyze
                          ? 'Incomplete Health Data'
                          : 'No Insights Available',
                      textAlign: TextAlign.center,
                      softWrap: true,
                      style: t.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),

                    const SizedBox(height: 8),

                    Text(
                      !h.connected && !h.demoMode
                          ? 'Connect a compatible BLE device '
                                'or enable Demo Mode.'
                          : !canAnalyze
                          ? 'Some sensor readings are missing. '
                                'Full analysis is disabled until '
                                'the AI service supports partial data.'
                          : 'No analysis results are available.',
                      textAlign: TextAlign.center,
                      softWrap: true,
                      style: t.bodyMedium?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                        height: 1.5,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

        if (!canAnalyze && availableCount > 0) ...[
          const SectionTitle('Individual Readings'),

          if (h.hasHeartRate)
            Card(
              child: _ResponsiveTile(
                leading: const Icon(Icons.favorite, color: Colors.redAccent),

                title: Text('Heart Rate: ${h.heartRate.round()} bpm'),

                subtitle: const Text(
                  'Interpret heart rate in the context '
                  'of activity, rest and symptoms.',
                ),
              ),
            ),

          if (h.hasSpO2)
            Card(
              child: _ResponsiveTile(
                leading: const Icon(Icons.air, color: Colors.blue),

                title: Text('SpO₂: ${h.spo2.round()}%'),

                subtitle: const Text(
                  'Latest available oxygen saturation reading.',
                ),
              ),
            ),

          if (h.hasBloodPressure)
            Card(
              child: _ResponsiveTile(
                leading: const Icon(Icons.speed, color: Colors.purple),

                title: Text(
                  'Blood Pressure: '
                  '${h.systolic.round()}/'
                  '${h.diastolic.round()} mmHg',
                ),

                subtitle: const Text(
                  'Latest available blood pressure reading.',
                ),
              ),
            ),

          if (h.hasTemperature)
            Card(
              child: _ResponsiveTile(
                leading: const Icon(Icons.thermostat, color: Colors.orange),

                title: Text(
                  'Temperature: '
                  '${h.temperature.toStringAsFixed(1)} °C',
                ),
              ),
            ),
        ],

        const SizedBox(height: 12),

        const Disclaimer(),
      ],
    );
  }
}

class _SensorTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final bool available;

  const _SensorTile({
    required this.icon,
    required this.label,
    required this.value,
    required this.available,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    final color = available ? cs.primary : cs.outline;

    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: cs.surfaceContainerLow,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 20, color: color),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: theme.textTheme.bodySmall),
                const SizedBox(height: 3),
                Text(
                  value,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: available ? cs.onSurface : cs.outline,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 4),
          Icon(
            available
                ? Icons.check_circle_outline
                : Icons.remove_circle_outline,
            size: 16,
            color: color,
          ),
        ],
      ),
    );
  }
}

class _RecommendationsTab extends StatelessWidget {
  const _RecommendationsTab();

  @override
  Widget build(BuildContext context) {
    final h = context.watch<HealthProvider>();
    final p = context.watch<ProfileProvider>();

    final t = Theme.of(context).textTheme;

    final canAnalyze = AiService.hasHealthData(h);

    final List<String> tips = canAnalyze
        ? AiService.recommendations(h, p)
        : [
            'Drink water regularly according to your needs.',
            'Maintain a balanced and nutritious diet.',
            'Include regular physical activity appropriate '
                'for your health and fitness level.',
            'Maintain a consistent sleep schedule.',
            'Take regular breaks during long sitting periods.',
            'Consult a healthcare professional if you '
                'experience concerning symptoms.',
          ];

    return _AdaptivePage(
      children: [
        Text(
          'Health Recommendations',
          style: t.headlineSmall?.copyWith(fontWeight: FontWeight.bold),
        ),

        const SizedBox(height: 8),

        Card(
          child: _ResponsiveTile(
            leading: const Icon(Icons.info_outline, color: Colors.blue),

            title: Text(
              canAnalyze
                  ? h.demoMode
                        ? 'Demo Recommendations'
                        : 'Data-Based Recommendations'
                  : 'General Wellness Tips',
            ),

            subtitle: Text(
              canAnalyze
                  ? h.demoMode
                        ? 'Based on simulated measurements.'
                        : 'Based on available health readings.'
                  : 'Not personalized to sensor readings.',
            ),
          ),
        ),

        const SizedBox(height: 8),

        _AdaptiveCards(
          children: [
            for (final tip in tips)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(
                            color: Colors.amber.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(
                            Icons.tips_and_updates_outlined,
                            color: Colors.amber,
                            size: 24,
                          ),
                        ),

                        const SizedBox(width: 12),

                        Expanded(
                          child: Text(
                            tip,
                            style: Theme.of(context).textTheme.bodyMedium
                                ?.copyWith(height: 1.5),
                            softWrap: true,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 12),

        const Disclaimer(),
      ],
    );
  }
}

class _Msg {
  final String text;
  final bool user;

  const _Msg(this.text, this.user);
}

class _AskTab extends StatefulWidget {
  const _AskTab();

  @override
  State<_AskTab> createState() => _AskTabState();
}

class _AskTabState extends State<_AskTab>
    with AutomaticKeepAliveClientMixin<_AskTab> {
  final _ctrl = TextEditingController();
  final _scroll = ScrollController();

  final List<_Msg> _msgs = [
    const _Msg(
      'Hi! I am your HealthSync health assistant. '
      'Ask me about available sensor readings, '
      'activity, sleep or general wellness. '
      'I cannot provide medical diagnoses.',
      false,
    ),
  ];

  @override
  bool get wantKeepAlive => true;

  String _safeAnswer(String question, HealthProvider h, ProfileProvider p) {
    final q = question.toLowerCase();

    if (q.contains('heart') || q.contains('pulse') || q.contains('bpm')) {
      if (!h.hasHeartRate) {
        return 'Heart-rate data is unavailable. '
            'Connect a compatible heart-rate sensor.';
      }

      return '${h.demoMode ? "Simulated" : "Latest"} '
          'heart rate: ${h.heartRate.round()} bpm. '
          'Heart rate varies with rest, exercise, '
          'medication and other factors. '
          'A single reading cannot determine your health.';
    }

    if (q.contains('spo2') || q.contains('spo₂') || q.contains('oxygen')) {
      if (!h.hasSpO2) {
        return 'SpO₂ data is unavailable. '
            'Your current device or BLE service '
            'may not support oxygen measurements.';
      }

      return '${h.demoMode ? "Simulated" : "Latest"} '
          'SpO₂: ${h.spo2.round()}%. '
          'Sensor accuracy and measurement conditions '
          'can affect this reading.';
    }

    if (q.contains('blood pressure') ||
        q.contains('bp') ||
        q.contains('systolic') ||
        q.contains('diastolic')) {
      if (!h.hasBloodPressure) {
        return 'Blood pressure data is unavailable. '
            'A compatible blood pressure monitor '
            'is required.';
      }

      return '${h.demoMode ? "Simulated" : "Latest"} '
          'blood pressure: '
          '${h.systolic.round()}/'
          '${h.diastolic.round()} mmHg. '
          'A single reading does not establish '
          'a diagnosis.';
    }

    if (q.contains('temperature') || q.contains('fever')) {
      if (!h.hasTemperature) {
        return 'Temperature data is unavailable. '
            'Connect a compatible temperature sensor.';
      }

      return '${h.demoMode ? "Simulated" : "Latest"} '
          'temperature: '
          '${h.temperature.toStringAsFixed(1)} °C. '
          'Temperature depends on the measurement '
          'site and sensor accuracy.';
    }

    if (q.contains('step') ||
        q.contains('active') ||
        q.contains('activity') ||
        q.contains('exercise')) {
      if (!h.hasActivityData) {
        return 'Activity data is unavailable. '
            'Your daily step goal is ${p.stepGoal} steps. '
            'A compatible activity sensor is needed '
            'to measure your progress.';
      }

      return '${h.demoMode ? "Simulated" : "Recorded"} '
          'steps: ${h.steps}. '
          'Your daily goal is ${p.stepGoal} steps.';
    }

    if (q.contains('calorie')) {
      final calories = h.healthData.calories;

      if (calories == null) {
        return 'Calorie data is unavailable.';
      }

      return '${h.demoMode ? "Simulated" : "Reported"} '
          'calories: ${calories.round()} kcal. '
          'Wearable calorie measurements are estimates.';
    }

    if (q.contains('sleep')) {
      return 'Maintain a regular sleep schedule, '
          'avoid caffeine close to bedtime, and '
          'keep your sleeping environment comfortable. '
          'HealthSync does not currently measure sleep.';
    }

    if (q.contains('diet') || q.contains('food') || q.contains('nutrition')) {
      return 'Eat a balanced diet with vegetables, '
          'fruits, whole grains and suitable protein '
          'sources. Individual nutritional needs vary.';
    }

    if (q.contains('battery')) {
      return h.hasBattery
          ? 'Device battery level: ${h.battery}%.'
          : 'Battery information is unavailable.';
    }

    if (q.contains('score')) {
      if (!h.hasHealthScore) {
        return 'There is insufficient sensor data '
            'to calculate a health score.';
      }

      return 'Your experimental health score is '
          '${h.healthScore(p.stepGoal)}/100. '
          'This score is not a medical assessment.';
    }

    final canAnalyze = AiService.hasHealthData(h);

    if (canAnalyze) {
      final answer = AiService.answer(q, h, p);

      return h.demoMode ? 'Demo data: $answer' : answer;
    }

    return 'I can provide general wellness information '
        'and report available sensor measurements. '
        'Some health data is currently unavailable. '
        'Try asking about heart rate, activity, '
        'sleep, diet or battery level.';
  }

  void _send([String? preset]) {
    final q = (preset ?? _ctrl.text).trim();

    if (q.isEmpty) return;

    final h = context.read<HealthProvider>();
    final p = context.read<ProfileProvider>();

    final String answer;

    try {
      answer = _safeAnswer(q, h, p);
    } catch (_) {
      setState(() {
        _msgs.add(_Msg(q, true));

        _msgs.add(
          const _Msg(
            'Unable to process this question. '
            'Please try again.',
            false,
          ),
        );

        _ctrl.clear();
      });

      _scrollToBottom();
      return;
    }

    setState(() {
      _msgs.add(_Msg(q, true));
      _msgs.add(_Msg(answer, false));
      _ctrl.clear();
    });

    _scrollToBottom();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scroll.hasClients) return;

      _scroll.animateTo(
        _scroll.position.maxScrollExtent,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    });
  }

  void _clearChat() {
    setState(() {
      _msgs.clear();

      _msgs.add(const _Msg('Chat cleared. How can I help you?', false));
    });
  }

  @override
  void dispose() {
    _ctrl.dispose();
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final h = context.watch<HealthProvider>();
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final keyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;
    const suggestions = [
      'What is my heart rate?',
      'What is my SpO₂?',
      'How is my blood pressure?',
      'Tips for better sleep',
      'How many steps have I taken?',
      'What is my health score?',
      'Battery level',
    ];
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 900),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final compact = constraints.maxWidth < 360;
            final showHeader = !keyboardOpen && constraints.maxHeight > 440;
            return Column(
              children: [
                if (showHeader) ...[
                  Padding(
                    padding: const EdgeInsets.all(12),
                    child: Card(
                      child: _ResponsiveTile(
                        leading: CircleAvatar(
                          backgroundColor: cs.primaryContainer,
                          child: Icon(
                            Icons.smart_toy_outlined,
                            color: cs.onPrimaryContainer,
                          ),
                        ),
                        title: Text(
                          'HealthSync Assistant',
                          style: theme.textTheme.titleMedium,
                        ),
                        subtitle: Text(
                          h.demoMode
                              ? 'Demo Mode'
                              : h.connected
                              ? 'BLE device connected'
                              : 'General wellness mode',
                        ),
                        trailing: IconButton(
                          tooltip: 'Clear chat',
                          onPressed: _clearChat,
                          icon: const Icon(Icons.delete_outline),
                        ),
                      ),
                    ),
                  ),
                  SizedBox(
                    height: 52,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      itemCount: suggestions.length,
                      separatorBuilder: (context, index) =>
                          const SizedBox(width: 8),
                      itemBuilder: (context, index) => ActionChip(
                        label: Text(suggestions[index]),
                        onPressed: () => _send(suggestions[index]),
                      ),
                    ),
                  ),
                ],
                const Divider(height: 1),
                Expanded(
                  child: ListView.builder(
                    controller: _scroll,
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    padding: EdgeInsets.all(compact ? 8 : 12),
                    itemCount: _msgs.length,
                    itemBuilder: (context, index) {
                      final m = _msgs[index];
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Row(
                          mainAxisAlignment: m.user
                              ? MainAxisAlignment.end
                              : MainAxisAlignment.start,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (!m.user && !compact) ...[
                              CircleAvatar(
                                radius: 16,
                                backgroundColor: cs.primaryContainer,
                                child: Icon(
                                  Icons.smart_toy_outlined,
                                  size: 18,
                                  color: cs.onPrimaryContainer,
                                ),
                              ),
                              const SizedBox(width: 8),
                            ],
                            Flexible(
                              child: Container(
                                constraints: BoxConstraints(
                                  maxWidth: constraints.maxWidth * 0.78,
                                ),
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: m.user
                                      ? cs.primaryContainer
                                      : cs.surface,
                                  border: Border.all(color: cs.outlineVariant),
                                  borderRadius: BorderRadius.circular(18),
                                ),
                                child: SelectableText(
                                  m.text,
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    height: 1.5,
                                    color: m.user
                                        ? cs.onPrimaryContainer
                                        : cs.onSurface,
                                  ),
                                ),
                              ),
                            ),
                            if (m.user && !compact) ...[
                              const SizedBox(width: 8),
                              CircleAvatar(
                                radius: 16,
                                backgroundColor: cs.secondaryContainer,
                                child: Icon(
                                  Icons.person_outline,
                                  size: 18,
                                  color: cs.onSecondaryContainer,
                                ),
                              ),
                            ],
                          ],
                        ),
                      );
                    },
                  ),
                ),
                SafeArea(
                  top: false,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Padding(
                        padding: const EdgeInsets.all(8),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Expanded(
                              child: TextField(
                                controller: _ctrl,
                                minLines: 1,
                                maxLines: constraints.maxHeight < 300 ? 1 : 3,
                                textInputAction: TextInputAction.send,
                                onSubmitted: (_) => _send(),
                                decoration: const InputDecoration(
                                  hintText: 'Ask a health question...',
                                  isDense: true,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            ValueListenableBuilder<TextEditingValue>(
                              valueListenable: _ctrl,
                              builder: (context, value, child) =>
                                  IconButton.filled(
                                    tooltip: 'Send message',
                                    onPressed: value.text.trim().isEmpty
                                        ? null
                                        : () => _send(),
                                    icon: const Icon(Icons.send_rounded),
                                  ),
                            ),
                          ],
                        ),
                      ),
                      if (showHeader)
                        Padding(
                          padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
                          child: Text(
                            'For informational purposes only. Not a substitute for medical advice.',
                            textAlign: TextAlign.center,
                            style: theme.textTheme.bodySmall,
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _ResponsiveTile extends StatelessWidget {
  final Widget leading;
  final Widget title;
  final Widget? subtitle;
  final Widget? trailing;

  const _ResponsiveTile({
    required this.leading,
    required this.title,
    this.subtitle,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          leading,
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                title,
                if (subtitle != null) ...[
                  const SizedBox(height: 6),
                  DefaultTextStyle.merge(
                    style: Theme.of(context).textTheme.bodySmall,
                    child: subtitle!,
                  ),
                ],
              ],
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}

class _AdaptivePage extends StatelessWidget {
  final List<Widget> children;
  const _AdaptivePage({required this.children});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, bounds) {
        final padding = bounds.maxWidth < 360 ? 8.0 : 16.0;
        return SingleChildScrollView(
          padding: EdgeInsets.all(padding),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1100),
              child: SizedBox(
                width: double.infinity,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: children,
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _AdaptiveCards extends StatelessWidget {
  final List<Widget> children;

  const _AdaptiveCards({required this.children});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, bounds) {
        final width = bounds.maxWidth;

        final largeText = MediaQuery.textScalerOf(context).scale(14) > 20;

        final columns = largeText
            ? 1
            : width >= 1000
            ? 4
            : width >= 650
            ? 3
            : width >= 540
            ? 2
            : 1;

        const gap = 8.0;

        final itemWidth = (width - gap * (columns - 1)) / columns;

        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (final child in children)
              SizedBox(width: itemWidth, child: child),
          ],
        );
      },
    );
  }
}
