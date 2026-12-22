enum HealthDataSource {
  ble,
  demo,
  manual,
  unknown,
}

class HealthData {
  final String? deviceId;

  // Health parameters
  final int? heartRate;
  final double? spo2;
  final int? systolic;
  final int? diastolic;
  final double? temperature;

  // Activity parameters
  final int? steps;
  final double? distance;
  final double? calories;

  // Device information
  final int? battery;
  final DateTime timestamp;
  final HealthDataSource source;

  const HealthData({
    this.deviceId,
    this.heartRate,
    this.spo2,
    this.systolic,
    this.diastolic,
    this.temperature,
    this.steps,
    this.distance,
    this.calories,
    this.battery,
    required this.timestamp,
    this.source = HealthDataSource.unknown,
  });

  // Empty health data
  factory HealthData.empty() {
    return HealthData(
      timestamp: DateTime.now(),
    );
  }

  // Check whether data comes from a real BLE device
  bool get isRealData =>
      source == HealthDataSource.ble;

  // Check whether data is simulated
  bool get isSimulated =>
      source == HealthDataSource.demo;

  // Check available health readings
  bool get hasHeartRate => heartRate != null;

  bool get hasSpO2 => spo2 != null;

  bool get hasTemperature => temperature != null;

  bool get hasBloodPressure =>
      systolic != null && diastolic != null;

  // Formatted blood pressure
  String get bloodPressure {
    if (!hasBloodPressure) return '--';

    return '$systolic/$diastolic';
  }

  // Update individual values
  HealthData copyWith({
    String? deviceId,
    int? heartRate,
    double? spo2,
    int? systolic,
    int? diastolic,
    double? temperature,
    int? steps,
    double? distance,
    double? calories,
    int? battery,
    DateTime? timestamp,
    HealthDataSource? source,
  }) {
    return HealthData(
      deviceId: deviceId ?? this.deviceId,
      heartRate: heartRate ?? this.heartRate,
      spo2: spo2 ?? this.spo2,
      systolic: systolic ?? this.systolic,
      diastolic: diastolic ?? this.diastolic,
      temperature: temperature ?? this.temperature,
      steps: steps ?? this.steps,
      distance: distance ?? this.distance,
      calories: calories ?? this.calories,
      battery: battery ?? this.battery,
      timestamp: timestamp ?? this.timestamp,
      source: source ?? this.source,
    );
  }

  // Convert health data into JSON
  Map<String, dynamic> toJson() {
    return {
      'deviceId': deviceId,
      'heartRate': heartRate,
      'spo2': spo2,
      'systolic': systolic,
      'diastolic': diastolic,
      'temperature': temperature,
      'steps': steps,
      'distance': distance,
      'calories': calories,
      'battery': battery,
      'timestamp': timestamp.toUtc().toIso8601String(),
      'source': source.name,
    };
  }

  // Create health data from JSON
  factory HealthData.fromJson(
      Map<String, dynamic> json,
      ) {
    return HealthData(
      deviceId: json['deviceId'] as String?,
      heartRate: _toInt(json['heartRate']),
      spo2: _toDouble(json['spo2']),
      systolic: _toInt(json['systolic']),
      diastolic: _toInt(json['diastolic']),
      temperature: _toDouble(json['temperature']),
      steps: _toInt(json['steps']),
      distance: _toDouble(json['distance']),
      calories: _toDouble(json['calories']),
      battery: _toInt(json['battery']),
      timestamp: DateTime.parse(
        json['timestamp'] as String,
      ).toLocal(),
      source: HealthDataSource.values.firstWhere(
            (value) => value.name == json['source'],
        orElse: () => HealthDataSource.unknown,
      ),
    );
  }

  // Convert dynamic value to integer
  static int? _toInt(dynamic value) {
    if (value == null) return null;

    if (value is num) return value.toInt();

    return int.tryParse(value.toString());
  }

  // Convert dynamic value to double
  static double? _toDouble(dynamic value) {
    if (value == null) return null;

    if (value is num) return value.toDouble();

    return double.tryParse(value.toString());
  }

  @override
  String toString() {
    return 'HealthData('
        'heartRate: $heartRate, '
        'spo2: $spo2, '
        'bloodPressure: $bloodPressure, '
        'temperature: $temperature, '
        'steps: $steps, '
        'distance: $distance, '
        'calories: $calories, '
        'battery: $battery, '
        'source: ${source.name}, '
        'timestamp: $timestamp'
        ')';
  }
}