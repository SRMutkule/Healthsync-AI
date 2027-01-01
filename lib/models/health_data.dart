enum HealthDataSource { ble, demo, manual, unknown }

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

  // Individual sensor timestamps
  final DateTime? heartRateUpdatedAt;
  final DateTime? spo2UpdatedAt;
  final DateTime? bloodPressureUpdatedAt;
  final DateTime? temperatureUpdatedAt;
  final DateTime? activityUpdatedAt;
  final DateTime? batteryUpdatedAt;

  // Overall update information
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
    this.heartRateUpdatedAt,
    this.spo2UpdatedAt,
    this.bloodPressureUpdatedAt,
    this.temperatureUpdatedAt,
    this.activityUpdatedAt,
    this.batteryUpdatedAt,
    required this.timestamp,
    this.source = HealthDataSource.unknown,
  });

  // Empty health data
  factory HealthData.empty() {
    return HealthData(timestamp: DateTime.now());
  }

  // Data source
  bool get isRealData => source == HealthDataSource.ble;

  bool get isSimulated => source == HealthDataSource.demo;

  // Available health readings
  bool get hasHeartRate => heartRate != null;

  bool get hasSpO2 => spo2 != null;

  bool get hasTemperature => temperature != null;

  bool get hasBloodPressure => systolic != null && diastolic != null;

  bool get hasActivity => steps != null || distance != null || calories != null;

  bool get hasBattery => battery != null;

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
    DateTime? heartRateUpdatedAt,
    DateTime? spo2UpdatedAt,
    DateTime? bloodPressureUpdatedAt,
    DateTime? temperatureUpdatedAt,
    DateTime? activityUpdatedAt,
    DateTime? batteryUpdatedAt,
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

      heartRateUpdatedAt: heartRateUpdatedAt ?? this.heartRateUpdatedAt,

      spo2UpdatedAt: spo2UpdatedAt ?? this.spo2UpdatedAt,

      bloodPressureUpdatedAt:
          bloodPressureUpdatedAt ?? this.bloodPressureUpdatedAt,

      temperatureUpdatedAt: temperatureUpdatedAt ?? this.temperatureUpdatedAt,

      activityUpdatedAt: activityUpdatedAt ?? this.activityUpdatedAt,

      batteryUpdatedAt: batteryUpdatedAt ?? this.batteryUpdatedAt,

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

      'heartRateUpdatedAt': heartRateUpdatedAt?.toUtc().toIso8601String(),

      'spo2UpdatedAt': spo2UpdatedAt?.toUtc().toIso8601String(),

      'bloodPressureUpdatedAt': bloodPressureUpdatedAt
          ?.toUtc()
          .toIso8601String(),

      'temperatureUpdatedAt': temperatureUpdatedAt?.toUtc().toIso8601String(),

      'activityUpdatedAt': activityUpdatedAt?.toUtc().toIso8601String(),

      'batteryUpdatedAt': batteryUpdatedAt?.toUtc().toIso8601String(),

      'timestamp': timestamp.toUtc().toIso8601String(),
      'source': source.name,
    };
  }

  // Create health data from JSON
  factory HealthData.fromJson(Map<String, dynamic> json) {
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

      heartRateUpdatedAt: _toDateTime(json['heartRateUpdatedAt']),

      spo2UpdatedAt: _toDateTime(json['spo2UpdatedAt']),

      bloodPressureUpdatedAt: _toDateTime(json['bloodPressureUpdatedAt']),

      temperatureUpdatedAt: _toDateTime(json['temperatureUpdatedAt']),

      activityUpdatedAt: _toDateTime(json['activityUpdatedAt']),

      batteryUpdatedAt: _toDateTime(json['batteryUpdatedAt']),

      timestamp: DateTime.parse(json['timestamp'] as String).toLocal(),

      source: HealthDataSource.values.firstWhere(
        (value) => value.name == json['source'],
        orElse: () => HealthDataSource.unknown,
      ),
    );
  }

  // Convert dynamic value to integer
  static int? _toInt(dynamic value) {
    if (value == null) return null;

    if (value is num) {
      return value.isFinite ? value.toInt() : null;
    }

    return int.tryParse(value.toString());
  }

  // Convert dynamic value to double
  static double? _toDouble(dynamic value) {
    if (value == null) return null;

    final result = value is num
        ? value.toDouble()
        : double.tryParse(value.toString());

    if (result == null || !result.isFinite) {
      return null;
    }

    return result;
  }

  // Convert dynamic value to DateTime
  static DateTime? _toDateTime(dynamic value) {
    if (value is! String) return null;

    return DateTime.tryParse(value)?.toLocal();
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
