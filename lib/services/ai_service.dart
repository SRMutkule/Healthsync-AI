import '../models/insight.dart';
import '../providers/health_provider.dart';
import '../providers/profile_provider.dart';
import '../utils/status.dart';

/// Local rule-based health analysis engine.
///
/// Supports partial BLE data and simulated demo data.
/// Missing measurements are never treated as zero.
///
/// This service provides informational guidance,
/// not medical diagnoses.
class AiService {

  static bool hasHealthData(HealthProvider h) {
    return h.hasHeartRate ||
        h.hasSpO2 ||
        h.hasBloodPressure ||
        h.hasTemperature ||
        h.hasActivityData;
  }

  static String _source(HealthProvider h) {
    return h.demoMode ? 'Simulated' : 'Latest';
  }

  static String _demoNotice(HealthProvider h) {
    return h.demoMode
        ? 'Demo Mode: These readings are simulated.\n\n'
        : '';
  }

  static List<Insight> analyze(
      HealthProvider h,
      ProfileProvider p,
      ) {
    final out = <Insight>[];

    // HEART RATE
    if (h.hasHeartRate) {
      final hr = hrStatus(h.heartRate);

      out.add(
        Insight(
          '${_source(h)} heart rate: '
              '${h.heartRate.round()} bpm',

          hr.level == Level.good
              ? 'Within the typical adult resting range. '
              'Interpret this reading alongside activity '
              'and symptoms.'
              : 'Outside the typical adult resting range. '
              'If you feel well, rest and re-check. '
              'Seek medical advice if unusual readings persist.',

          hr.level,
        ),
      );
    }

    // BLOOD OXYGEN
    if (h.hasSpO2) {
      final o2 = spo2Status(h.spo2);

      out.add(
        Insight(
          '${_source(h)} oxygen saturation: '
              '${h.spo2.round()}%',

          o2.level == Level.good
              ? 'Within the typical reference range '
              'for many healthy adults.'
              : 'Outside the typical reference range. '
              'Check sensor fit and measurement accuracy. '
              'Seek prompt medical advice for persistent '
              'low readings.',

          o2.level,
        ),
      );
    }

    // BLOOD PRESSURE
    if (h.hasBloodPressure) {
      final bp = bpStatus(
        h.systolic,
        h.diastolic,
      );

      out.add(
        Insight(
          '${_source(h)} blood pressure: '
              '${h.systolic.round()}/'
              '${h.diastolic.round()} mmHg',

          bp.level == Level.good
              ? 'Within the configured reference range. '
              'A single reading does not establish '
              'your overall health.'
              : 'Outside the configured reference range. '
              'Re-measure using a validated monitor '
              'after resting, and seek medical advice '
              'if unusual readings persist.',

          bp.level,
        ),
      );
    }

    // TEMPERATURE
    if (h.hasTemperature) {
      final temp = tempStatus(h.temperature);

      out.add(
        Insight(
          '${_source(h)} temperature: '
              '${h.temperature.toStringAsFixed(1)} °C',

          temp.level == Level.good
              ? 'Within the configured temperature range.'
              : 'Outside the configured temperature range. '
              'Confirm with a reliable thermometer. '
              'Consider symptoms and measurement location.',

          temp.level,
        ),
      );
    }

    // DAILY ACTIVITY
    final steps = h.healthData.steps;

    if (steps != null && p.stepGoal > 0) {
      final ratio = steps / p.stepGoal;

      out.add(
        Insight(
          '${_source(h)} steps: '
              '$steps / ${p.stepGoal}',

          ratio >= 1
              ? 'Daily step goal reached.'
              : ratio >= 0.5
              ? 'You are over halfway to your daily goal.'
              : 'You have completed '
              '${(ratio * 100).round()}% '
              'of your daily goal.',

          ratio >= 0.5
              ? Level.good
              : Level.warn,
        ),
      );
    }

    // MEDICAL HISTORY
    final conditions =
    (p.data['conditions'] ?? '').toString().trim();

    if (out.isNotEmpty && conditions.isNotEmpty) {
      out.add(
        const Insight(
          'Personal health context',
          'Discuss your readings and medical history '
              'with a healthcare professional to determine '
              'appropriate personal targets.',
          Level.warn,
        ),
      );
    }

    return out;
  }

  static List<String> recommendations(
      HealthProvider h,
      ProfileProvider p,
      ) {
    final r = <String>[];

    // Simulated data must not generate
    // personalized medical recommendations.
    if (h.demoMode) {
      r.add(
        'Demo Mode is active. Sensor-specific suggestions '
            'are for demonstration only.',
      );
    }

    // HEART RATE
    if (h.hasHeartRate &&
        hrStatus(h.heartRate).level != Level.good) {
      r.add(
        'If you feel well, rest and re-check your heart rate. '
            'Seek medical advice if unusual readings persist.',
      );
    }

    // BLOOD OXYGEN
    if (h.hasSpO2 &&
        spo2Status(h.spo2).level != Level.good) {
      r.add(
        'Check the oxygen sensor fit and keep your hand still. '
            'Seek prompt medical advice for persistent low readings.',
      );
    }

    // BLOOD PRESSURE
    if (h.hasBloodPressure &&
        bpStatus(
          h.systolic,
          h.diastolic,
        ).level != Level.good) {
      r.add(
        'Re-check blood pressure with a validated monitor '
            'after sitting quietly for five minutes.',
      );
    }

    // TEMPERATURE
    if (h.hasTemperature &&
        tempStatus(h.temperature).level != Level.good) {
      r.add(
        'Confirm your temperature with a reliable thermometer. '
            'Seek medical advice if abnormal readings persist '
            'or you feel unwell.',
      );
    }

    // ACTIVITY
    final steps = h.healthData.steps;

    if (steps != null &&
        p.stepGoal > 0 &&
        steps < p.stepGoal) {
      final remaining = p.stepGoal - steps;

      r.add(
        '$remaining steps remain toward your daily goal. '
            'Stay active as appropriate for your health.',
      );
    }

    // GENERAL WELLNESS
    r.addAll([
      'Drink fluids according to your individual needs.',

      'Maintain a consistent sleep schedule. '
          'Most adults need around 7–9 hours of sleep.',

      'Include regular physical activity appropriate '
          'for your health and fitness level.',

      'Eat a balanced diet with vegetables, fruits, '
          'whole grains and suitable protein sources.',

      'Take regular breaks during long periods of sitting.',

      'Do not rely on wearable measurements alone '
          'for medical decisions.',
    ]);

    return r;
  }

  static bool _isEmergency(String question) {
    final q = question.toLowerCase();

    const keywords = [
      'chest pain',
      'chest pressure',
      'faint',
      'unconscious',
      'stroke',
      "can't breathe",
      'can’t breathe',
      'cannot breathe',
      'difficulty breathing',
      'severe breathlessness',
      'heart attack',
      'severe bleeding',
      'emergency',
    ];

    return keywords.any(q.contains);
  }


  static String answer(
      String q,
      HealthProvider h,
      ProfileProvider p,
      ) {
    final s = q.toLowerCase().trim();

    bool has(List<String> words) =>
        words.any(s.contains);

    final demo = _demoNotice(h);

    if (s.isEmpty) {
      return 'Please enter a health question.';
    }

    if (_isEmergency(s)) {
      return 'If you or someone else is experiencing '
          'these symptoms, seek emergency medical help '
          'immediately. Call your local emergency number '
          '(112 in India). Do not wait for app readings.';
    }

    if (has([
      'bluetooth',
      'connected',
      'device status',
    ])) {
      if (h.connecting) {
        return 'Your BLE device is connecting.';
      }

      if (!h.connected) {
        return 'No device is connected. Open the Device '
            'screen and scan for a compatible BLE device.';
      }

      return 'Connected device: ${h.deviceName}.\n'
          'Mode: ${h.demoMode ? "Demo" : "Real BLE"}.\n'
          'Battery: '
          '${h.hasBattery ? "${h.battery}%" : "Unavailable"}.';
    }

    if (has(['heart', 'pulse', 'bpm'])) {
      if (!h.hasHeartRate) {
        return 'Heart-rate data is unavailable. '
            'Connect a compatible BLE heart-rate sensor '
            'and wait for a measurement.\n\n'
            'A typical resting heart rate for many '
            'adults is 60–100 bpm.';
      }

      return '${demo}Your latest heart rate is '
          '${h.heartRate.round()} bpm.\n\n'
          'A typical adult resting range is 60–100 bpm. '
          'Exercise, medication, stress and other factors '
          'can affect heart rate. A single reading cannot '
          'determine your overall health.';
    }

    if (has([
      'spo2',
      'spo₂',
      'oxygen',
      'saturation',
    ])) {
      if (!h.hasSpO2) {
        return 'SpO₂ data is unavailable. '
            'Your device or current BLE service may not '
            'support oxygen saturation measurements.';
      }

      return '${demo}Your latest SpO₂ reading is '
          '${h.spo2.round()}%.\n\n'
          'A typical range for many healthy adults '
          'is 95–100%. Sensor accuracy and individual '
          'health conditions can affect readings. '
          'Seek prompt medical advice for persistent '
          'low readings.';
    }

    if (has([
      'blood pressure',
      'systolic',
      'diastolic',
      'hypertension',
    ]) || RegExp(r'\bbp\b').hasMatch(s)) {
      if (!h.hasBloodPressure) {
        return 'Blood pressure data is unavailable. '
            'Connect a compatible, validated blood '
            'pressure monitor.';
      }

      return '${demo}Your latest blood pressure is '
          '${h.systolic.round()}/'
          '${h.diastolic.round()} mmHg.\n\n'
          'Blood pressure varies throughout the day. '
          'Repeated measurements using a validated '
          'monitor are more informative than a '
          'single reading.';
    }

    if (has(['temperature', 'fever'])) {
      if (!h.hasTemperature) {
        return 'Temperature data is unavailable. '
            'A compatible temperature sensor is required.';
      }

      return '${demo}Your latest temperature is '
          '${h.temperature.toStringAsFixed(1)} °C.\n\n'
          'Temperature depends on the measurement site, '
          'time of day and sensor accuracy. Confirm '
          'unusual readings with a reliable thermometer.';
    }

    if (has([
      'step',
      'walk',
      'activity',
      'active',
      'exercise',
      'workout',
    ])) {
      final data = h.healthData;

      if (data.steps == null) {
        return 'Step data is unavailable.\n\n'
            'Your daily goal is ${p.stepGoal} steps. '
            'A compatible activity sensor or pedometer '
            'integration is required.';
      }

      final result = StringBuffer(demo);

      result.writeln('Steps: ${data.steps}');
      result.writeln('Daily goal: ${p.stepGoal}');

      if (p.stepGoal > 0) {
        final progress =
        (data.steps! / p.stepGoal * 100).round();

        result.writeln('Goal progress: $progress%');
      }

      if (data.distance != null) {
        result.writeln(
          'Distance: '
              '${data.distance!.toStringAsFixed(2)} km',
        );
      } else {
        result.writeln('Distance: Unavailable');
      }

      if (data.calories != null) {
        result.writeln(
          'Estimated calories: '
              '${data.calories!.round()} kcal',
        );
      } else {
        result.writeln('Calories: Unavailable');
      }

      if (h.demoMode) {
        result.writeln(
          'Simulated active time: ${h.activeMinutes} min',
        );
      }

      return result.toString().trim();
    }

    if (has(['distance', 'kilometer', 'kilometre'])) {
      final distance = h.healthData.distance;

      if (distance == null) {
        return 'Distance data is unavailable.';
      }

      return '${demo}Recorded distance: '
          '${distance.toStringAsFixed(2)} km.';
    }

    if (has(['calorie', 'kcal'])) {
      final calories = h.healthData.calories;

      if (calories == null) {
        return 'Calorie data is unavailable.';
      }

      return '${demo}Estimated calories: '
          '${calories.round()} kcal.\n\n'
          'Wearable calorie measurements are estimates.';
    }

    if (has(['battery', 'charging'])) {
      if (!h.hasBattery) {
        return 'Battery information is unavailable.';
      }

      return '${demo}Device battery: ${h.battery}%.';
    }

    if (has(['score'])) {
      if (!h.hasHealthScore || p.stepGoal <= 0) {
        return 'Insufficient sensor data to calculate '
            'a health score.\n\n'
            'The score requires the supported vital '
            'measurements and activity data.';
      }

      return '${demo}Your experimental Health Score is '
          '${h.healthScore(p.stepGoal)}/100.\n\n'
          'This score combines configured health '
          'indicators and activity progress. '
          'It is not a clinically validated assessment.';
    }

    if (has([
      'summary',
      'overall health',
      'health report',
      'all readings',
    ])) {
      if (!hasHealthData(h)) {
        return 'No health measurements are available. '
            'Connect a compatible BLE device.';
      }

      final result = StringBuffer(demo);

      result.writeln('Health measurement summary:\n');

      result.writeln(
        'Heart rate: ${h.hasHeartRate
            ? "${h.heartRate.round()} bpm"
            : "N/A"}',
      );

      result.writeln(
        'SpO₂: ${h.hasSpO2
            ? "${h.spo2.round()}%"
            : "N/A"}',
      );

      result.writeln(
        'Blood pressure: ${h.hasBloodPressure
            ? "${h.systolic.round()}/${h.diastolic.round()} mmHg"
            : "N/A"}',
      );

      result.writeln(
        'Temperature: ${h.hasTemperature
            ? "${h.temperature.toStringAsFixed(1)} °C"
            : "N/A"}',
      );

      result.writeln(
        'Steps: ${h.healthData.steps ?? "N/A"}',
      );

      result.writeln(
        'Battery: ${h.hasBattery
            ? "${h.battery}%"
            : "N/A"}',
      );

      result.writeln(
        '\nThis summary is informational, '
            'not a medical diagnosis.',
      );

      return result.toString();
    }

    if (has(['sleep', 'insomnia'])) {
      return 'Most adults need around 7–9 hours of sleep.\n\n'
          'Maintain a regular sleep schedule, avoid '
          'caffeine close to bedtime and keep your '
          'sleeping environment comfortable.\n\n'
          'HealthSync does not currently measure sleep.';
    }

    if (has(['water', 'hydrat'])) {
      return 'Drink fluids regularly according to your '
          'activity, environment and health needs. '
          'Follow any fluid restrictions recommended '
          'by your healthcare professional.';
    }

    if (has([
      'diet',
      'food',
      'nutrition',
      'weight',
    ])) {
      return 'Build meals around vegetables, fruits, '
          'whole grains, legumes and suitable protein '
          'sources. Individual nutritional needs vary. '
          'Consult a registered dietitian for a '
          'personalized plan.';
    }

    if (has([
      'stress',
      'anxiety',
      'mental',
    ])) {
      return 'Consider relaxation exercises, regular '
          'sleep, journaling or appropriate physical '
          'activity. If stress or anxiety persists, '
          'consider speaking with a mental health '
          'professional.';
    }

    if (has([
      'recommendation',
      'suggestion',
      'tips',
      'advice',
    ])) {
      final tips = recommendations(h, p);

      return tips
          .asMap()
          .entries
          .map((e) => '${e.key + 1}. ${e.value}')
          .join('\n\n');
    }

    return 'I am the HealthSync rule-based assistant.\n\n'
        'You can ask me about:\n'
        '• Heart rate\n'
        '• SpO₂\n'
        '• Blood pressure\n'
        '• Temperature\n'
        '• Steps and activity\n'
        '• Distance and calories\n'
        '• Device battery\n'
        '• Health score\n'
        '• Health summary\n'
        '• Sleep, diet and hydration\n\n'
        'I cannot diagnose medical conditions.';
  }
}