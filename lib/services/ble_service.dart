import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:permission_handler/permission_handler.dart';

enum BleSensor {
  heartRate,
  battery,
  spo2,
  bloodPressure,
  temperature,
  activity,
}

enum BleSensorCapability {
  unavailable,
  detected, // Characteristic found; setup not confirmed.
  ready, // Standard BLE read/notification setup succeeded.
  detectionOnly, // Standard characteristic found; decoder not implemented.
  experimental, // Recognized vendor data path configured; not validated.
}

class BleService {
  static final Guid heartRateService = Guid('180D');
  static final Guid batteryService = Guid('180F');
  static final Guid heartRateCharacteristic = Guid('2A37');
  static final Guid batteryCharacteristic = Guid('2A19');

  static final Guid deviceInformationService = Guid('180A');
  static final Guid manufacturerCharacteristic = Guid('2A29');
  static final Guid moyoungService = Guid('FEEA');
  static final Guid moyoungActivity = Guid('FEE1');
  static final Guid thermometerService = Guid('1809');
  static final Guid temperatureMeasurement = Guid('2A1C');
  static final Guid bloodPressureService = Guid('1810');
  static final Guid bloodPressureMeasurement = Guid('2A35');
  static final Guid pulseOximeterService = Guid('1822');
  static final Guid plxSpotCheckMeasurement = Guid('2A5E');
  static final Guid plxContinuousMeasurement = Guid('2A5F');
  static final Guid moyoungWrite = Guid('FEE2');
  static final Guid moyoungNotify = Guid('FEE3');
  static const scanTimeout = Duration(seconds: 10);
  static const moyoungFragmentTimeout = Duration(seconds: 5);

  int _scanGeneration = 0;
  Future<void>? _scanStartTask;

  Timer? _moyoungFragmentTimer;

  BluetoothDevice? _device;
  BluetoothCharacteristic? _batteryChar;
  BluetoothCharacteristic? _moyoungWriteChar;
  BluetoothCharacteristic? _activityChar;

  StreamSubscription<List<int>>? _heartRateSub;
  StreamSubscription<List<int>>? _batterySubscription;
  StreamSubscription<List<int>>? _moyoungSub;
  StreamSubscription<List<int>>? _activitySub;
  StreamSubscription<List<int>>? _temperatureSub;
  StreamSubscription<BluetoothConnectionState>? _connectionSubscription;

  final _heartRateController = StreamController<int>.broadcast();
  final _batteryController = StreamController<int>.broadcast();
  final _spo2Controller = StreamController<double>.broadcast();
  final _bpController =
      StreamController<({int systolic, int diastolic})>.broadcast();
  final _activityController =
      StreamController<
        ({int steps, double distanceKm, double calories})
      >.broadcast();
  final _temperatureController = StreamController<double>.broadcast();
  final _connectionController = StreamController<bool>.broadcast();

  bool _connected = false;
  bool _connecting = false;
  bool _disposed = false;
  bool _moyoungV2 = false;
  int _session = 0;
  Future<void>? _disconnectTask;
  Future<void>? _disposeTask;

  final List<int> _moyoungBuffer = [];

  final Set<BleSensor> _detectedStandardSensors = {};
  final Set<BleSensor> _readyStandardSensors = {};
  final Set<BleSensor> _detectedVendorSensors = {};
  final Set<BleSensor> _readyVendorSensors = {};

  /// Each call returns a snapshot for the current BLE connection.
  Map<BleSensor, BleSensorCapability> get sensorCapabilities =>
      Map<BleSensor, BleSensorCapability>.unmodifiable({
        for (final sensor in BleSensor.values) sensor: capabilityOf(sensor),
      });

  BleSensorCapability capabilityOf(BleSensor sensor) {
    if (!isConnected) return BleSensorCapability.unavailable;

    if (_readyStandardSensors.contains(sensor)) {
      return BleSensorCapability.ready;
    }

    if (_readyVendorSensors.contains(sensor)) {
      return BleSensorCapability.experimental;
    }

    if (_detectedStandardSensors.contains(sensor)) {
      if (sensor == BleSensor.spo2 || sensor == BleSensor.bloodPressure) {
        return BleSensorCapability.detectionOnly;
      }

      return BleSensorCapability.detected;
    }

    if (_detectedVendorSensors.contains(sensor)) {
      return BleSensorCapability.detected;
    }

    return BleSensorCapability.unavailable;
  }

  void _detectSensor(BluetoothService service, BluetoothCharacteristic c) {
    if (service.uuid == heartRateService && c.uuid == heartRateCharacteristic) {
      _detectedStandardSensors.add(BleSensor.heartRate);
    } else if (service.uuid == batteryService &&
        c.uuid == batteryCharacteristic) {
      _detectedStandardSensors.add(BleSensor.battery);
    } else if (service.uuid == thermometerService &&
        c.uuid == temperatureMeasurement) {
      _detectedStandardSensors.add(BleSensor.temperature);
    } else if (service.uuid == bloodPressureService &&
        c.uuid == bloodPressureMeasurement) {
      _detectedStandardSensors.add(BleSensor.bloodPressure);
    } else if (service.uuid == pulseOximeterService &&
        (c.uuid == plxSpotCheckMeasurement ||
            c.uuid == plxContinuousMeasurement)) {
      _detectedStandardSensors.add(BleSensor.spo2);
    }
  }

  BluetoothDevice? get device => _device;
  bool get isConnected => _connected && !_disposed;
  bool get supportsMoyoungV2 => isConnected && _moyoungV2;
  bool get canRequestMoyoungMeasurement =>
      supportsMoyoungV2 && _moyoungWriteChar != null && _moyoungSub != null;

  String get deviceName {
    final d = _device;
    if (d == null) return 'Unknown Device';
    return d.platformName.isEmpty ? d.remoteId.str : d.platformName;
  }

  Stream<int> get heartRateStream => _heartRateController.stream;
  Stream<int> get batteryStream => _batteryController.stream;
  Stream<double> get spo2Stream => _spo2Controller.stream;
  Stream<({int systolic, int diastolic})> get bloodPressureStream =>
      _bpController.stream;
  Stream<({int steps, double distanceKm, double calories})>
  get activityStream => _activityController.stream;
  Stream<double> get temperatureStream => _temperatureController.stream;
  Stream<bool> get connectionStream => _connectionController.stream;
  Stream<List<ScanResult>> get scanResults => FlutterBluePlus.scanResults;
  Stream<bool> get isScanning => FlutterBluePlus.isScanning;
  Stream<BluetoothAdapterState> get adapterState =>
      FlutterBluePlus.adapterState;

  void _log(String message) {
    if (kDebugMode) debugPrint('[BleService] $message');
  }

  void _checkNotDisposed() {
    if (_disposed) throw StateError('BLE service has been disposed.');
  }

  bool _isSessionActive(int session) =>
      !_disposed && _connected && _session == session;

  void _requireActiveSession(int session) {
    if (!_isSessionActive(session)) {
      throw StateError('BLE device is no longer connected.');
    }
  }

  Future<void> requestPermissions() async {
    _checkNotDisposed();

    if (kIsWeb || !Platform.isAndroid) return;

    final androidInfo = await DeviceInfoPlugin().androidInfo;

    final sdkInt = androidInfo.version.sdkInt;

    if (sdkInt >= 31) {
      // Android 12 and above.
      final permissions = await [
        Permission.bluetoothScan,
        Permission.bluetoothConnect,
      ].request();

      final scan = permissions[Permission.bluetoothScan];
      final connect = permissions[Permission.bluetoothConnect];

      if (scan?.isPermanentlyDenied == true ||
          connect?.isPermanentlyDenied == true) {
        throw StateError(
          'Bluetooth permissions are permanently denied. '
          'Enable them in application settings.',
        );
      }

      if (scan?.isGranted != true || connect?.isGranted != true) {
        throw StateError('Bluetooth permissions are required.');
      }
    } else {
      // Android 11 and below.
      final location = await Permission.locationWhenInUse.request();

      if (location.isPermanentlyDenied) {
        throw StateError('Enable location permission in application settings.');
      }

      if (!location.isGranted) {
        throw StateError('Location permission is required for BLE scanning.');
      }
    }
  }

  Future<void> checkBluetooth() async {
    _checkNotDisposed();

    if (!await FlutterBluePlus.isSupported) {
      throw StateError('Bluetooth LE is not supported on this device.');
    }

    final state = await FlutterBluePlus.adapterState
        .where((value) => value != BluetoothAdapterState.unknown)
        .first
        .timeout(const Duration(seconds: 10));

    if (state != BluetoothAdapterState.on) {
      throw StateError('Please enable Bluetooth.');
    }
  }

  Future<void> scan() async {
    _checkNotDisposed();

    if (_connecting || isConnected) return;

    final pending = _scanStartTask;

    if (pending != null) {
      await pending;
      return;
    }

    final generation = ++_scanGeneration;

    final task = _startScanInternal(generation);

    _scanStartTask = task;

    try {
      await task;
    } finally {
      if (identical(_scanStartTask, task)) {
        _scanStartTask = null;
      }
    }
  }

  Future<void> stopScan() async {
    // Invalidate pending scan requests.
    ++_scanGeneration;

    final pending = _scanStartTask;

    if (pending != null) {
      try {
        await pending;
      } catch (error) {
        _log('Pending scan ended: $error');
      }
    }

    if (FlutterBluePlus.isScanningNow) {
      await FlutterBluePlus.stopScan();
    }

    _log('BLE scan stopped.');
  }

  Future<void> connect(BluetoothDevice device) async {
    _checkNotDisposed();
    if (_connecting) throw StateError('A connection is already in progress.');

    _connecting = true;
    int? session;

    try {
      await requestPermissions();
      await checkBluetooth();
      await stopScan();
      await disconnect();
      _checkNotDisposed();

      session = ++_session;
      final activeSession = session;
      _device = device;

      await device.connect(
        license: License.nonprofit,
        timeout: const Duration(seconds: 20),
      );

      if (_disposed || _session != activeSession) {
        await device.disconnect();
        throw StateError('BLE connection cancelled.');
      }

      _connected = true;
      _connectionSubscription = device.connectionState.listen((state) {
        if (state == BluetoothConnectionState.disconnected &&
            _isSessionActive(activeSession)) {
          _handleRemoteDisconnect();
        }
      });

      await discoverServices();

      _requireActiveSession(activeSession);

      if (!_connectionController.isClosed) {
        _connectionController.add(true);
      }

      _log('Device connected and services discovered.');
    } catch (_) {
      if (session != null && _session == session) {
        try {
          await disconnect();
        } catch (error) {
          _log('Connection cleanup failed: $error');
        }
      }
      rethrow;
    } finally {
      _connecting = false;
    }
  }

  Future<void> discoverServices() async {
    final session = _session;
    _requireActiveSession(session);

    final d = _device!;
    final services = await d.discoverServices();
    _requireActiveSession(session);

    await _clearCharacteristicSubscriptions();
    _requireActiveSession(session);

    BluetoothCharacteristic? hr;
    BluetoothCharacteristic? battery;
    BluetoothCharacteristic? manufacturer;
    BluetoothCharacteristic? vendorWrite;
    BluetoothCharacteristic? vendorNotify;
    BluetoothCharacteristic? vendorActivity;
    BluetoothCharacteristic? thermometer;

    for (final service in services) {
      _log('Service UUID: ${service.uuid}');

      for (final c in service.characteristics) {
        _log('Characteristic UUID: ${c.uuid}');
        _detectSensor(service, c);

        if (service.uuid == heartRateService &&
            c.uuid == heartRateCharacteristic) {
          hr = c;
        } else if (service.uuid == batteryService &&
            c.uuid == batteryCharacteristic) {
          battery = c;
        } else if (service.uuid == deviceInformationService &&
            c.uuid == manufacturerCharacteristic &&
            c.properties.read) {
          manufacturer = c;
        } else if (service.uuid == thermometerService &&
            c.uuid == temperatureMeasurement) {
          thermometer = c;
        } else if (service.uuid == moyoungService) {
          if (c.uuid == moyoungWrite && c.properties.writeWithoutResponse) {
            vendorWrite = c;
          } else if (c.uuid == moyoungNotify) {
            vendorNotify = c;
          } else if (c.uuid == moyoungActivity) {
            vendorActivity = c;
          }
        }
      }
    }

    if (hr != null) {
      try {
        await _subscribeHeartRate(hr, session);
      } catch (error) {
        _log('Heart-rate subscription failed: $error');
      }
    }
    _requireActiveSession(session);

    if (battery != null) {
      _batteryChar = battery;
      try {
        await _subscribeBattery(battery, session);
      } catch (error) {
        _log('Battery setup failed: $error');
      }
    }
    _requireActiveSession(session);

    if ((vendorNotify != null || vendorActivity != null) &&
        manufacturer != null) {
      try {
        final value = await manufacturer.read();
        _requireActiveSession(session);

        final name = String.fromCharCodes(value)
            .replaceAll('\u0000', '')
            .trim()
            .toUpperCase();

        _moyoungV2 = name == 'MOYOUNG-V2';
        _log('Moyoung V2 recognized: $_moyoungV2');
      } catch (error) {
        _log('Could not identify the Moyoung protocol: $error');
      }
    }

    _requireActiveSession(session);

    if (_moyoungV2 && vendorActivity != null) {
      _detectedVendorSensors.add(BleSensor.activity);
      _activityChar = vendorActivity;
      try {
        await _subscribeActivity(vendorActivity, session);
      } catch (error) {
        _log('Activity setup failed: $error');
      }
    }
    _requireActiveSession(session);

    if (thermometer != null) {
      try {
        await _subscribeTemperature(thermometer, session);
      } catch (error) {
        _log('Temperature subscription failed: $error');
      }
    }
    _requireActiveSession(session);

    if (_moyoungV2 && vendorNotify != null) {
      // FEE3 is a shared vendor channel; individual sensors may not respond.
      _detectedVendorSensors.addAll({
        BleSensor.heartRate,
        BleSensor.spo2,
        BleSensor.bloodPressure,
      });
      try {
        await _subscribeMoyoung(vendorNotify, session);
        _requireActiveSession(session);
        _moyoungWriteChar = vendorWrite;
      } catch (error) {
        _log('Moyoung subscription failed: $error');
      }
    } else if (vendorNotify != null) {
      _log('Moyoung notifications skipped: protocol version unverified.');
    }

    _requireActiveSession(session);

    for (final entry in sensorCapabilities.entries) {
      _log('Capability ${entry.key.name}: ${entry.value.name}');
    }
  }

  Future<void> _subscribeHeartRate(
    BluetoothCharacteristic c,
    int session,
  ) async {
    if (!c.properties.notify && !c.properties.indicate) return;
    _requireActiveSession(session);

    final sub = c.onValueReceived.listen(
      (value) {
        if (_isSessionActive(session)) _parseHeartRate(value);
      },
      onError: (Object error) {
        _log('Heart-rate stream error: $error');
      },
    );

    _heartRateSub = sub;

    try {
      await c.setNotifyValue(true);
      _requireActiveSession(session);
      if (c.isNotifying) {
        _readyStandardSensors.add(BleSensor.heartRate);
      }
      _log('Heart rate notifications enabled: ${c.isNotifying}');
    } catch (_) {
      if (identical(_heartRateSub, sub)) _heartRateSub = null;
      await sub.cancel();
      rethrow;
    }
  }

  void _parseHeartRate(List<int> value) {
    if (!isConnected || !_isValidPacket(value, minLength: 2)) {
      return;
    }

    final flags = value[0];
    final is16Bit = (flags & 0x01) != 0;
    final contactSupported = (flags & 0x04) != 0;
    final contactDetected = (flags & 0x02) != 0;
    final energyPresent = (flags & 0x08) != 0;
    final rrPresent = (flags & 0x10) != 0;

    // Ignore readings when sensor contact is not detected.
    if (contactSupported && !contactDetected) {
      return;
    }

    int offset = is16Bit ? 3 : 2;

    if (value.length < offset) return;

    final bpm = is16Bit ? value[1] | (value[2] << 8) : value[1];

    // Validate optional Energy Expended field.
    if (energyPresent) {
      offset += 2;

      if (value.length < offset) return;
    }

    // Validate optional RR-Interval fields.
    final remaining = value.length - offset;

    if (rrPresent) {
      if (remaining < 2 || remaining % 2 != 0) {
        return;
      }
    } else if (remaining != 0) {
      return;
    }

    if (bpm <= 0) return;

    _publishHeartRate(bpm);
  }

  void _publishHeartRate(int bpm) {
    if (isConnected && bpm > 0 && !_heartRateController.isClosed) {
      _heartRateController.add(bpm);
      _log('Heart rate measurement received.');
    }
  }

  Future<void> _subscribeBattery(BluetoothCharacteristic c, int session) async {
    _requireActiveSession(session);

    if (c.properties.notify || c.properties.indicate) {
      final sub = c.onValueReceived.listen(
        (value) {
          if (_isSessionActive(session)) _parseBattery(value);
        },
        onError: (Object error) {
          _log('Battery stream error: $error');
        },
      );

      _batterySubscription = sub;

      try {
        await c.setNotifyValue(true);
        _requireActiveSession(session);
        if (c.isNotifying) {
          _readyStandardSensors.add(BleSensor.battery);
        }
      } catch (error) {
        if (identical(_batterySubscription, sub)) {
          _batterySubscription = null;
        }
        await sub.cancel();
        _log('Battery notifications unavailable: $error');
      }
    }

    _requireActiveSession(session);
    if (c.properties.read) await _readBattery(c, session);
  }

  Future<void> _readBattery(BluetoothCharacteristic c, int session) async {
    final value = await c.read();
    _requireActiveSession(session);

    _readyStandardSensors.add(BleSensor.battery);

    // onValueReceived also emits successful characteristic reads.
    if (_batterySubscription == null) _parseBattery(value);
  }

  void _parseBattery(List<int> value) {
    if (!isConnected ||
        !_isValidPacket(value, exactLength: 1) ||
        _batteryController.isClosed) {
      return;
    }

    final level = value[0];
    if (level > 100) return;

    _batteryController.add(level);
    _log('Battery measurement received.');
  }

  Future<void> _subscribeActivity(
    BluetoothCharacteristic c,
    int session,
  ) async {
    _requireActiveSession(session);

    if (c.properties.notify || c.properties.indicate) {
      final sub = c.onValueReceived.listen(
        (value) {
          if (!_isSessionActive(session)) return;

          _debugActivityPacket(value);
          _parseActivity(value);
        },
        onError: (Object error) {
          _log('Activity stream error: $error');
        },
      );

      _activitySub = sub;

      try {
        await c.setNotifyValue(true);
        _requireActiveSession(session);
        if (c.isNotifying) {
          _readyVendorSensors.add(BleSensor.activity);
        }
        _log('FEE1 activity notifications enabled: ${c.isNotifying}');
      } catch (error) {
        if (identical(_activitySub, sub)) {
          _activitySub = null;
        }

        await sub.cancel();
        _log('Activity notifications unavailable: $error');
      }
    }
    _requireActiveSession(session);
    if (c.properties.read) await _readActivity(c, session);
  }

  Future<void> _readActivity(BluetoothCharacteristic c, int session) async {
    final value = await c.read();
    _requireActiveSession(session);

    _readyVendorSensors.add(BleSensor.activity);

    // Successful reads also emit through onValueReceived.
    if (_activitySub == null) _parseActivity(value);
  }

  void _parseActivity(List<int> value) {
    if (!supportsMoyoungV2 ||
        !_isValidPacket(value, exactLength: 9) ||
        _activityController.isClosed) {
      return;
    }

    int u24(int offset) =>
        value[offset] | (value[offset + 1] << 8) | (value[offset + 2] << 16);

    final steps = u24(0);
    final distanceMeters = u24(3);
    final calories = u24(6);

    // Ignore all-ones sentinel values; zero is a valid daily total.
    if (steps == 0xFFFFFF ||
        distanceMeters == 0xFFFFFF ||
        calories == 0xFFFFFF) {
      return;
    }

    _activityController.add((
      steps: steps,
      distanceKm: distanceMeters / 1000.0,
      calories: calories.toDouble(),
    ));
    _log('FEE1 activity snapshot received.');
  }

  Future<void> _subscribeTemperature(
    BluetoothCharacteristic c,
    int session,
  ) async {
    if (!c.properties.indicate && !c.properties.notify) return;
    _requireActiveSession(session);

    final sub = c.onValueReceived.listen(
      (value) {
        if (_isSessionActive(session)) _parseTemperature(value);
      },
      onError: (Object error) {
        _log('Temperature stream error: $error');
      },
    );
    _temperatureSub = sub;

    try {
      await c.setNotifyValue(true);
      _requireActiveSession(session);
      if (c.isNotifying) {
        _readyStandardSensors.add(BleSensor.temperature);
      }
      _log('Temperature measurement subscription enabled.');
    } catch (_) {
      if (identical(_temperatureSub, sub)) _temperatureSub = null;
      await sub.cancel();
      rethrow;
    }
  }

  void _parseTemperature(List<int> value) {
    if (!isConnected ||
        !_isValidPacket(value, minLength: 5) ||
        _temperatureController.isClosed) {
      return;
    }

    final flags = value[0];
    if ((flags & 0xF8) != 0) return;
    final expectedLength =
        5 + ((flags & 0x02) != 0 ? 7 : 0) + ((flags & 0x04) != 0 ? 1 : 0);
    if (value.length != expectedLength) return;

    final rawMantissa = value[1] | (value[2] << 8) | (value[3] << 16);
    final rawExponent = value[4];

    // IEEE 11073 FLOAT special values.
    if (rawExponent == 0 &&
        (rawMantissa == 0x7FFFFE ||
            rawMantissa == 0x7FFFFF ||
            rawMantissa == 0x800000 ||
            rawMantissa == 0x800001 ||
            rawMantissa == 0x800002)) {
      return;
    }

    final mantissa = rawMantissa >= 0x800000
        ? rawMantissa - 0x1000000
        : rawMantissa;
    final exponent = rawExponent >= 128 ? rawExponent - 256 : rawExponent;
    final measurement = (mantissa * math.pow(10, exponent)).toDouble();
    final celsius = (flags & 0x01) != 0
        ? (measurement - 32) * 5 / 9
        : measurement;

    if (!celsius.isFinite || celsius <= 0) return;

    _temperatureController.add(celsius);
    _log('Temperature measurement received.');
  }

  Future<void> _subscribeMoyoung(BluetoothCharacteristic c, int session) async {
    if (!c.properties.notify && !c.properties.indicate) {
      throw StateError('FEE3 does not support notifications.');
    }

    _requireActiveSession(session);

    final sub = c.onValueReceived.listen(
      (value) {
        if (_isSessionActive(session)) _receiveMoyoungFragment(value);
      },
      onError: (Object error) {
        if (!_isSessionActive(session)) return;
        _resetMoyoungBuffer();
        _log('Moyoung stream error: $error');
      },
    );

    _moyoungSub = sub;

    try {
      await c.setNotifyValue(true);
      _requireActiveSession(session);
      if (c.isNotifying) {
        _readyVendorSensors.addAll({
          BleSensor.heartRate,
          BleSensor.spo2,
          BleSensor.bloodPressure,
        });
      } else {
        throw StateError('FEE3 notifications were not enabled.');
      }
      _log('Moyoung notifications enabled: ${c.isNotifying}');
    } catch (_) {
      if (identical(_moyoungSub, sub)) _moyoungSub = null;
      await sub.cancel();
      if (_isSessionActive(session)) _resetMoyoungBuffer();
      rethrow;
    }
  }

  void _receiveMoyoungFragment(List<int> fragment) {
    if (!supportsMoyoungV2) return;

    if (fragment.isEmpty) return;

    if (!_isValidPacket(fragment)) {
      _resetMoyoungBuffer();
      return;
    }

    _moyoungFragmentTimer?.cancel();

    _moyoungFragmentTimer = Timer(moyoungFragmentTimeout, () {
      if (_moyoungBuffer.isNotEmpty) {
        _log('Incomplete Moyoung packet discarded.');
      }

      _resetMoyoungBuffer();
    });

    _moyoungBuffer.addAll(fragment);

    while (_moyoungBuffer.length >= 2) {
      if (_moyoungBuffer[0] != 0xFE || _moyoungBuffer[1] != 0xEA) {
        _moyoungBuffer.removeAt(0);
        continue;
      }

      if (_moyoungBuffer.length < 5) return;

      if ((_moyoungBuffer[2] & 0xE0) != 0x20) {
        _moyoungBuffer.removeAt(0);
        continue;
      }

      final length = ((_moyoungBuffer[2] & 0x1F) << 8) | _moyoungBuffer[3];

      if (length < 5) {
        _moyoungBuffer.removeAt(0);
        continue;
      }

      if (_moyoungBuffer.length < length) return;

      final packet = _moyoungBuffer.sublist(0, length);
      _moyoungBuffer.removeRange(0, length);
      _parseMoyoungData(packet);
    }

    if (_moyoungBuffer.isNotEmpty && _moyoungBuffer.first != 0xFE) {
      _resetMoyoungBuffer();
    } else if (_moyoungBuffer.isEmpty) {
      _resetMoyoungBuffer();
    }
  }

  void _parseMoyoungData(List<int> data) {
    if (!supportsMoyoungV2 || !_isValidPacket(data, minLength: 5)) {
      return;
    }

    if (data[0] != 0xFE || data[1] != 0xEA) {
      return;
    }

    if ((data[2] & 0xE0) != 0x20) return;

    final declaredLength = ((data[2] & 0x1F) << 8) | data[3];

    if (declaredLength != data.length) return;

    switch (data[4]) {
      case 0x6B:
        if (data.length != 6) return;

        final spo2 = data[5];
        if (spo2 > 0 && spo2 <= 100 && !_spo2Controller.isClosed) {
          _spo2Controller.add(spo2.toDouble());
          _log('SpO2 measurement received.');
        }
        break;

      case 0x69:
        if (data.length != 8 || data[5] != 0) return;

        final systolic = data[6];
        final diastolic = data[7];

        if (systolic > diastolic &&
            systolic < 255 &&
            diastolic > 0 &&
            !_bpController.isClosed) {
          _bpController.add((systolic: systolic, diastolic: diastolic));
          _log('Blood pressure packet received.');
        }
        break;

      case 0x6D:
        if (data.length != 6) return;

        final bpm = data[5];
        if (bpm > 0 && bpm < 255) _publishHeartRate(bpm);
        break;
    }
  }

  // Experimental remote control: use only after testing the specific
  // start/stop command on your hardware. Never sent automatically.
  Future<void> startSpO2Measurement() => _writeMoyoungMeasurement(0x6B, true);
  Future<void> stopSpO2Measurement() => _writeMoyoungMeasurement(0x6B, false);
  Future<void> startHeartRateMeasurement() =>
      _writeMoyoungMeasurement(0x6D, true);
  Future<void> stopHeartRateMeasurement() =>
      _writeMoyoungMeasurement(0x6D, false);

  Future<void> _writeMoyoungMeasurement(int command, bool start) async {
    final session = _session;
    _requireActiveSession(session);

    if (!canRequestMoyoungMeasurement) {
      throw StateError('Moyoung V2 command channel is not ready.');
    }

    final c = _moyoungWriteChar!;
    await c.write([
      0xFE,
      0xEA,
      0x20,
      0x06,
      command,
      start ? 0x00 : 0xFF,
    ], withoutResponse: true);

    _requireActiveSession(session);
    _log('Moyoung measurement command sent.');
  }

  Future<void> syncData() async {
    final session = _session;
    _requireActiveSession(session);

    final battery = _batteryChar;
    final activity = _activityChar;
    final failures = <String>[];

    if (battery != null && battery.properties.read) {
      try {
        await _readBattery(battery, session);
      } catch (error) {
        failures.add('Battery: $error');
      }
    }
    _requireActiveSession(session);

    if (activity != null && activity.properties.read) {
      try {
        await _readActivity(activity, session);
      } catch (error) {
        failures.add('Activity: $error');
      }
    }
    _requireActiveSession(session);

    if (failures.isNotEmpty) {
      throw StateError(failures.join('; '));
    }
  }

  Future<void> _clearCharacteristicSubscriptions() async {
    final hr = _heartRateSub;
    final battery = _batterySubscription;
    final moyoung = _moyoungSub;
    final activity = _activitySub;
    final temperature = _temperatureSub;

    _heartRateSub = null;
    _batterySubscription = null;
    _moyoungSub = null;
    _activitySub = null;
    _temperatureSub = null;
    _activityChar = null;
    _batteryChar = null;
    _moyoungWriteChar = null;
    _moyoungV2 = false;
    _detectedStandardSensors.clear();
    _readyStandardSensors.clear();
    _detectedVendorSensors.clear();
    _readyVendorSensors.clear();
    _resetMoyoungBuffer();

    await Future.wait<void>([
      if (hr != null) hr.cancel(),
      if (battery != null) battery.cancel(),
      if (moyoung != null) moyoung.cancel(),
      if (activity != null) activity.cancel(),
      if (temperature != null) temperature.cancel(),
    ]);
  }

  void _handleRemoteDisconnect() {
    unawaited(
      disconnect().catchError((Object error) {
        _log('Remote disconnection cleanup failed: $error');
      }),
    );
  }

  Future<void> disconnect() {
    final pending = _disconnectTask;
    if (pending != null) return pending;

    final task = _disconnectInternal();
    _disconnectTask = task;
    return task.whenComplete(() {
      if (identical(_disconnectTask, task)) _disconnectTask = null;
    });
  }

  Future<void> _disconnectInternal() async {
    final d = _device;
    final connectionSub = _connectionSubscription;

    ++_session;
    _device = null;
    _connected = false;
    _connectionSubscription = null;

    try {
      await connectionSub?.cancel();
      await _clearCharacteristicSubscriptions();
    } finally {
      try {
        if (d != null) await d.disconnect();
      } finally {
        if (d != null && !_connectionController.isClosed) {
          _connectionController.add(false);
        }
      }
    }
  }

  Future<void> _startScanInternal(int generation) async {
    await requestPermissions();

    if (!_isScanActive(generation)) return;

    await checkBluetooth();

    if (!_isScanActive(generation)) return;

    if (FlutterBluePlus.isScanningNow) {
      await FlutterBluePlus.stopScan();
    }

    if (!_isScanActive(generation)) return;

    await FlutterBluePlus.startScan(timeout: scanTimeout);

    _log('BLE scan started.');
  }

  bool _isScanActive(int generation) {
    return !_disposed && !_connecting && generation == _scanGeneration;
  }

  bool _isValidPacket(List<int> data, {int minLength = 1, int? exactLength}) {
    if (data.length < minLength) return false;

    if (exactLength != null && data.length != exactLength) {
      return false;
    }

    return data.every((byte) => byte >= 0 && byte <= 255);
  }

  void _resetMoyoungBuffer() {
    _moyoungFragmentTimer?.cancel();
    _moyoungFragmentTimer = null;

    _moyoungBuffer.clear();
  }

  Future<void> dispose() {
    if (_disposeTask != null) return _disposeTask!;

    _disposed = true;
    return _disposeTask = _disposeInternal();
  }

  Future<void> _disposeInternal() async {
    try {
      await stopScan();
    } catch (error) {
      _log('Stop scan error: $error');
    }

    try {
      await disconnect();
    } catch (error) {
      _log('Disconnect error: $error');
    }

    await Future.wait<void>([
      _heartRateController.close(),
      _batteryController.close(),
      _spo2Controller.close(),
      _bpController.close(),
      _activityController.close(),
      _temperatureController.close(),
      _connectionController.close(),
    ]);
  }

  void _debugActivityPacket(List<int> value) {
    if (!kDebugMode || value.isEmpty) return;

    final hex = value
        .map((b) => b.toRadixString(16).padLeft(2, '0'))
        .join(' ')
        .toUpperCase();

    _log('FEE1 Length: ${value.length}');
    _log('FEE1 RAW: $value');
    _log('FEE1 HEX: $hex');
  }
}
