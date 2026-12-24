import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';

import '../models/health_data.dart';
import '../services/ble_service.dart';
import '../utils/status.dart';

class HealthProvider extends ChangeNotifier {
  static const maxPoints = 30;

  final BleService _bleService = BleService();
  final Random _rng = Random();

  Timer? _timer;

  bool _disposed = false;
  bool connecting = false;
  bool syncing = false;
  bool measurementCommandBusy = false;

  bool get supportsMoyoungV2 =>
      connected && !demoMode && _bleService.supportsMoyoungV2;

  bool get canRequestMoyoungMeasurement =>
      connected &&
          !demoMode &&
          !connecting &&
          _bleService.canRequestMoyoungMeasurement;

  bool get _acceptRealReading =>
      !_disposed && !demoMode && _bleService.isConnected;

  HealthData _healthData = HealthData.empty();

  HealthData get healthData => _healthData;

  bool get isRealData => _healthData.isRealData;

  bool get hasHeartRate => _healthData.heartRate != null;

  bool get hasSpO2 => _healthData.spo2 != null;

  bool get hasTemperature =>
      _healthData.temperature != null;

  bool get hasBloodPressure =>
      _healthData.hasBloodPressure;

  bool get hasBattery => _healthData.battery != null;

  bool get hasActivityData => _healthData.steps != null;

  double get heartRate =>
      _healthData.heartRate?.toDouble() ?? 0.0;

  double get spo2 => _healthData.spo2 ?? 0.0;

  double get systolic =>
      _healthData.systolic?.toDouble() ?? 0.0;

  double get diastolic =>
      _healthData.diastolic?.toDouble() ?? 0.0;

  double get temperature =>
      _healthData.temperature ?? 0.0;

  final List<double> hrHistory = [];
  final List<double> spo2History = [];
  final List<double> sysHistory = [];
  final List<double> diaHistory = [];
  final List<double> tempHistory = [];

  int steps = 0;
  int activeSeconds = 0;

  double get distanceKm =>
      demoMode ? steps * 0.00075 : (_healthData.distance ?? 0.0);

  double get calories =>
      demoMode
          ? steps * 0.04 + activeSeconds / 60 * 2
          : (_healthData.calories ?? 0.0);

  int get activeMinutes => activeSeconds ~/ 60;

  bool scanning = false;
  bool connected = false;
  bool demoMode = false;

  String deviceName = '—';

  int get battery => _healthData.battery ?? 0;

  DateTime? lastSync;
  String? error;

  List<ScanResult> scanResults = [];

  StreamSubscription<List<ScanResult>>? _scanSub;

  StreamSubscription<bool>? _scanningSub;
  StreamSubscription<bool>? _connectionSub;

  StreamSubscription<int>? _heartRateSub;
  StreamSubscription<int>? _batterySub;
  StreamSubscription<double>? _spo2Sub;
  StreamSubscription<double>? _temperatureSub;
  StreamSubscription<({int steps, double distanceKm, double calories})>?
  _activitySub;
  StreamSubscription<({int systolic, int diastolic})>? _bloodPressureSub;

  bool _initialized = false;

  void start() {
    if (_initialized || _disposed) return;

    _initialized = true;

    _listenToBleStreams();
  }

  void _safeNotify() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  void _listenToBleStreams() {
    // Scan results
    _scanSub = _bleService.scanResults.listen(
          (results) {
        scanResults = List<ScanResult>.from(results)
          ..sort((a, b) => b.rssi.compareTo(a.rssi));

        _safeNotify();
      },
      onError: (Object e) {
        error = 'BLE scan error: $e';
        _safeNotify();
      },
    );

    // Scanning status
    _scanningSub = _bleService.isScanning.listen(
          (value) {
        scanning = value;
        _safeNotify();
      },
    );

    // Connection status
    _connectionSub =
        _bleService.connectionStream.listen((value) {
          if (_disposed || demoMode) return;

          connected = value;

          if (value) {
            deviceName = _bleService.deviceName;
          } else {
            _resetDevice();
          }

          _safeNotify();
        });

    // Real heart-rate readings
    _heartRateSub =
        _bleService.heartRateStream.listen((bpm) {
          if (!_acceptRealReading || bpm <= 0) return;
          final now = DateTime.now();

          _healthData = _healthData.copyWith(
            deviceId: _bleService.device?.remoteId.str,
            heartRate: bpm,
            timestamp: now,
            source: HealthDataSource.ble,
          );

          _addHistory(hrHistory, bpm.toDouble());

          lastSync = now;

          _safeNotify();
        });

    // Real battery readings
    _batterySub =
        _bleService.batteryStream.listen((level) {
          if (!_acceptRealReading || level < 0 || level > 100) return;
          final now = DateTime.now();

          _healthData = _healthData.copyWith(
            deviceId: _bleService.device?.remoteId.str,
            battery: level,
            timestamp: now,
            source: HealthDataSource.ble,
          );

          lastSync = now;

          _safeNotify();
        });

    // Real SpO2 readings from the supported watch protocol.
    _spo2Sub = _bleService.spo2Stream.listen((value) {
      if (!_acceptRealReading ||
          !value.isFinite ||
          value <= 0 ||
          value > 100) {
        return;
      }

      final now = DateTime.now();
      _healthData = _healthData.copyWith(
        deviceId: _bleService.device?.remoteId.str,
        spo2: value,
        timestamp: now,
        source: HealthDataSource.ble,
      );

      _addHistory(spo2History, value);
      lastSync = now;
      _safeNotify();
    });

    _activitySub = _bleService.activityStream.listen((activity) {
      if (!_acceptRealReading ||
          activity.steps < 0 ||
          !activity.distanceKm.isFinite ||
          activity.distanceKm < 0 ||
          !activity.calories.isFinite ||
          activity.calories < 0) {
        return;
      }

      final now = DateTime.now();
      steps = activity.steps;
      _healthData = _healthData.copyWith(
        deviceId: _bleService.device?.remoteId.str,
        steps: activity.steps,
        distance: activity.distanceKm,
        calories: activity.calories,
        timestamp: now,
        source: HealthDataSource.ble,
      );

      lastSync = now;
      _safeNotify();
    });

    _temperatureSub = _bleService.temperatureStream.listen((value) {
      if (!_acceptRealReading || !value.isFinite || value <= 0) return;

      final now = DateTime.now();
      _healthData = _healthData.copyWith(
        deviceId: _bleService.device?.remoteId.str,
        temperature: value,
        timestamp: now,
        source: HealthDataSource.ble,
      );

      _addHistory(tempHistory, value);
      lastSync = now;
      _safeNotify();
    });

    // Both blood-pressure values come from the same received packet.
    _bloodPressureSub = _bleService.bloodPressureStream.listen((value) {
      if (!_acceptRealReading) return;

      final sys = value.systolic;
      final dia = value.diastolic;
      if (dia <= 0 || sys <= dia || sys >= 255) return;

      final now = DateTime.now();
      _healthData = _healthData.copyWith(
        deviceId: _bleService.device?.remoteId.str,
        systolic: sys,
        diastolic: dia,
        timestamp: now,
        source: HealthDataSource.ble,
      );

      _addHistory(sysHistory, sys.toDouble());
      _addHistory(diaHistory, dia.toDouble());
      lastSync = now;
      _safeNotify();
    });
  }

  void _addHistory(List<double> history, double value) {
    history.add(
      double.parse(value.toStringAsFixed(1)),
    );

    if (history.length > maxPoints) {
      history.removeAt(0);
    }
  }

  void _clearHistory() {
    hrHistory.clear();
    spo2History.clear();
    sysHistory.clear();
    diaHistory.clear();
    tempHistory.clear();
  }

  void _clearHealthData() {
    _healthData = HealthData.empty();

    steps = 0;
    activeSeconds = 0;

    lastSync = null;

    _clearHistory();
  }

  Future<void> scan() async {
    start();

    if (scanning || connecting || _disposed) return;

    error = null;
    scanResults = [];

    scanning = true;
    _safeNotify();

    try {
      await _bleService.scan();

      await _bleService.isScanning
          .where((value) => !value)
          .first
          .timeout(const Duration(seconds: 15));
    } catch (e) {
      error = 'Scan failed: $e';

      try {
        await _bleService.stopScan();
      } catch (_) {}
    } finally {
      scanning = false;
      _safeNotify();
    }
  }

  Future<void> stopScan() async {
    try {
      await _bleService.stopScan();
    } catch (e) {
      error = 'Unable to stop scanning: $e';
    } finally {
      scanning = false;
      _safeNotify();
    }
  }

  Future<void> connect(BluetoothDevice device) async {
    start();

    if (connecting || connected || _disposed) return;

    connecting = true;
    error = null;

    _stopDemo();

    demoMode = false;

    _clearHealthData();

    _safeNotify();

    try {
      await _bleService.connect(device);

      if (!_bleService.isConnected) {
        throw Exception('Device disconnected.');
      }

      connected = true;

      deviceName = device.platformName.isNotEmpty
          ? device.platformName
          : device.remoteId.str;

      _healthData = _healthData.copyWith(
        deviceId: device.remoteId.str,
        source: HealthDataSource.ble,
      );

      debugPrint('Connected to: $deviceName');
    } catch (e) {
      _resetDevice();

      error = 'Connection failed: $e';

      debugPrint(error);
    } finally {
      connecting = false;
      _safeNotify();
    }
  }

  void connectDemo() {
    start();

    if (connected || connecting || _disposed) return;

    _stopDemo();
    _clearHealthData();

    demoMode = true;
    connected = true;

    deviceName = 'HealthSync Band (Demo)';

    error = null;

    _healthData = HealthData(
      deviceId: 'demo-band',
      heartRate: 72,
      spo2: 98,
      systolic: 118,
      diastolic: 78,
      temperature: 36.7,
      steps: 0,
      distance: 0,
      calories: 0,
      battery: 40 + _rng.nextInt(55),
      timestamp: DateTime.now(),
      source: HealthDataSource.demo,
    );

    lastSync = DateTime.now();

    _startDemo();

    _safeNotify();
  }

  void _startDemo() {
    _timer?.cancel();

    _tickDemo();

    _timer = Timer.periodic(
      const Duration(seconds: 3),
          (_) => _tickDemo(),
    );
  }

  void _stopDemo() {
    _timer?.cancel();
    _timer = null;
  }

  double _walk(
      double value,
      double step,
      double minValue,
      double maxValue,
      ) {
    return (
        value + (_rng.nextDouble() - 0.5) * 2 * step
    ).clamp(minValue, maxValue).toDouble();
  }

  void _tickDemo() {
    if (!demoMode || !connected || _disposed) return;

    steps += _rng.nextInt(9);
    activeSeconds += _rng.nextInt(4);

    _healthData = _healthData.copyWith(
      heartRate: _walk(
        heartRate, 3, 58, 105,
      ).round(),

      spo2: _walk(
        spo2, 0.6, 94, 100,
      ),

      systolic: _walk(
        systolic, 2, 105, 135,
      ).round(),

      diastolic: _walk(
        diastolic, 1.5, 68, 88,
      ).round(),

      temperature: _walk(
        temperature, 0.05, 36.3, 37.2,
      ),

      steps: steps,
      distance: distanceKm,
      calories: calories,

      timestamp: DateTime.now(),
      source: HealthDataSource.demo,
    );

    _addHistory(hrHistory, heartRate);
    _addHistory(spo2History, spo2);
    _addHistory(sysHistory, systolic);
    _addHistory(diaHistory, diastolic);
    _addHistory(tempHistory, temperature);

    lastSync = DateTime.now();

    _safeNotify();
  }

  void addSteps(int n) {
    // Existing manual step simulation is demo-only.
    if (!demoMode || n <= 0) return;

    steps += n;
    activeSeconds += n ~/ 2;

    _healthData = _healthData.copyWith(
      steps: steps,
      distance: distanceKm,
      calories: calories,
      timestamp: DateTime.now(),
      source: HealthDataSource.demo,
    );

    _safeNotify();
  }

  List<Status> get statuses => [
    if (hasHeartRate)
      hrStatus(heartRate),

    if (hasSpO2)
      spo2Status(spo2),

    if (hasBloodPressure)
      bpStatus(systolic, diastolic),

    if (hasTemperature)
      tempStatus(temperature),
  ];

  bool get hasHealthScore =>
      hasHeartRate &&
          hasSpO2 &&
          hasBloodPressure &&
          hasTemperature &&
          hasActivityData;

  int healthScore(int stepGoal) {
    // Do not calculate a complete health score
    // using incomplete sensor information.
    if (!hasHealthScore) return 0;

    double score = 100;

    for (final status in statuses) {
      if (status.level == Level.warn) {
        score -= 8;
      }

      if (status.level == Level.bad) {
        score -= 20;
      }
    }

    final ratio =
    (steps / max(stepGoal, 1)).clamp(0.0, 1.0);

    score -= (1 - ratio) * 15;

    return score.clamp(0, 100).round();
  }

  // Optional, experimental remote commands. Never called automatically.
  // A successful write does not mean a measurement has been received.
  Future<void> startSpO2Measurement() =>
      _sendMeasurementCommand(_bleService.startSpO2Measurement);

  Future<void> stopSpO2Measurement() =>
      _sendMeasurementCommand(_bleService.stopSpO2Measurement);

  Future<void> startHeartRateMeasurement() =>
      _sendMeasurementCommand(_bleService.startHeartRateMeasurement);

  Future<void> stopHeartRateMeasurement() =>
      _sendMeasurementCommand(_bleService.stopHeartRateMeasurement);

  Future<void> _sendMeasurementCommand(
      Future<void> Function() command,
      ) async {
    if (_disposed || measurementCommandBusy || syncing) return;
    if (!canRequestMoyoungMeasurement) {
      error = 'Measurement command channel is not ready.';
      _safeNotify();
      return;
    }

    measurementCommandBusy = true;
    error = null;
    _safeNotify();

    try {
      await command();
    } catch (e) {
      error = 'Measurement command failed: $e';
    } finally {
      measurementCommandBusy = false;
      _safeNotify();
    }
  }

  Future<void> syncData() async {
    if (_disposed ||
        !connected ||
        syncing ||
        connecting ||
        measurementCommandBusy) {
      return;
    }

    syncing = true;
    error = null;

    _safeNotify();

    try {
      if (demoMode) {
        _tickDemo();
      } else {
        await _bleService.syncData();

        // Vitals are updated by incoming BLE notifications.
        // Sync reads battery and activity; it does not force a vital measurement.
      }
    } catch (e) {
      error = 'Sync failed: $e';
    } finally {
      syncing = false;
      _safeNotify();
    }
  }

  Future<void> disconnect() async {
    if (_disposed || connecting) return;

    _stopDemo();

    error = null;

    try {
      if (!demoMode) {
        await _bleService.disconnect();
      }
    } catch (e) {
      error = 'Disconnection failed: $e';
    } finally {
      _resetDevice();
      _safeNotify();
    }
  }

  void _resetDevice() {
    _stopDemo();

    connected = false;
    demoMode = false;

    deviceName = '—';

    _clearHealthData();
  }

  void clearError() {
    error = null;
    _safeNotify();
  }

  @override
  void dispose() {
    _disposed = true;

    _timer?.cancel();

    _scanSub?.cancel();
    _scanningSub?.cancel();
    _connectionSub?.cancel();
    _heartRateSub?.cancel();
    _batterySub?.cancel();
    _spo2Sub?.cancel();
    _bloodPressureSub?.cancel();
    _activitySub?.cancel();
    _temperatureSub?.cancel();

    unawaited(
      _bleService.dispose().catchError((Object e) {
        debugPrint('BLE cleanup error: $e');
      }),
    );

    super.dispose();
  }
}
