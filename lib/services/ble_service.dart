import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:permission_handler/permission_handler.dart';

class BleService {
  // Standard BLE service UUIDs
  static final Guid heartRateService = Guid('180D');
  static final Guid batteryService = Guid('180F');

  // Standard BLE characteristic UUIDs
  static final Guid heartRateCharacteristic = Guid('2A37');
  static final Guid batteryCharacteristic = Guid('2A19');

  BluetoothDevice? _device;

  StreamSubscription<List<int>>? _heartRateSubscription;
  StreamSubscription<List<int>>? _heartRateSub;
  StreamSubscription<List<int>>? _batterySubscription;
  StreamSubscription<BluetoothConnectionState>?
  _connectionSubscription;

  final StreamController<int> _heartRateController =
  StreamController<int>.broadcast();

  final _batteryController =
  StreamController<int>.broadcast();

  final _connectionController =
  StreamController<bool>.broadcast();

  BluetoothCharacteristic? _batteryChar;

  bool _connected = false;

  // Getters
  BluetoothDevice? get device => _device;

  bool get isConnected => _connected;

  String get deviceName {
    final name = _device?.platformName ?? '';
    return name.isEmpty ? 'Unknown Device' : name;
  }

  // Streams
  Stream<int> get heartRateStream =>
      _heartRateController.stream;

  Stream<int> get batteryStream =>
      _batteryController.stream;

  Stream<bool> get connectionStream =>
      _connectionController.stream;

  Stream<List<ScanResult>> get scanResults =>
      FlutterBluePlus.scanResults;

  Stream<bool> get isScanning =>
      FlutterBluePlus.isScanning;

  Stream<BluetoothAdapterState> get adapterState =>
      FlutterBluePlus.adapterState;

  // Request Android Bluetooth permissions
  Future<void> requestPermissions() async {
    if (!Platform.isAndroid) return;

    final permissions = await [
      Permission.bluetoothScan,
      Permission.bluetoothConnect,
    ].request();

    final scanPermission =
    permissions[Permission.bluetoothScan];

    final connectPermission =
    permissions[Permission.bluetoothConnect];

    // Android 12 and above
    if (scanPermission == PermissionStatus.granted &&
        connectPermission == PermissionStatus.granted) {
      return;
    }

    // Older Android versions may require location.
    final location = await Permission.location.request();

    if (!location.isGranted) {
      throw Exception(
        'Required Bluetooth permissions were not granted.',
      );
    }
  }

  // Check Bluetooth availability
  Future<void> checkBluetooth() async {
    if (!await FlutterBluePlus.isSupported) {
      throw Exception(
        'Bluetooth LE is not supported on this device.',
      );
    }

    final state = await FlutterBluePlus.adapterState
        .where((state) =>
    state != BluetoothAdapterState.unknown)
        .first
        .timeout(const Duration(seconds: 10));

    if (state != BluetoothAdapterState.on) {
      throw Exception('Please enable Bluetooth.');
    }
  }

  // Scan nearby BLE devices
  Future<void> scan() async {
    await requestPermissions();
    await checkBluetooth();

    if (FlutterBluePlus.isScanningNow) {
      await FlutterBluePlus.stopScan();
    }

    await FlutterBluePlus.startScan(
      timeout: const Duration(seconds: 10),
    );
  }

  // Stop scanning
  Future<void> stopScan() async {
    await FlutterBluePlus.stopScan();
  }

  // Connect to a real BLE device
  Future<void> connect(BluetoothDevice device) async {
    await requestPermissions();
    await checkBluetooth();
    await stopScan();

    if (_device != null) {
      await disconnect();
    }

    _device = device;

    try {
      await device.connect(
        license: License.nonprofit,
        timeout: const Duration(seconds: 20),
      );

      _connected = true;
      _connectionController.add(true);

      // Listen for connection changes
      _connectionSubscription =
          device.connectionState.listen((state) {
            if (state ==
                BluetoothConnectionState.disconnected) {
              _connected = false;
              _connectionController.add(false);
              _clearCharacteristicSubscriptions();
            }
          });

      // Discover available BLE services
      await discoverServices();

    } catch (e) {
      await disconnect();
      rethrow;
    }
  }

  // Discover GATT services and characteristics
  Future<void> discoverServices() async {
    final device = _device;

    if (device == null || !_connected) {
      throw Exception('No BLE device connected.');
    }

    bool heartRateFound = false;
    bool batteryFound = false;

    final services = await device.discoverServices();

    debugPrint('Total services: ${services.length}');

    for (final service in services) {
      debugPrint('Service UUID: ${service.uuid}');

      for (final characteristic
      in service.characteristics) {
        debugPrint(
          'Characteristic UUID: ${characteristic.uuid}',
        );

        // Heart rate
        if (service.uuid == heartRateService &&
            characteristic.uuid ==
                heartRateCharacteristic) {
          heartRateFound = true;
          debugPrint('Heart Rate Characteristic FOUND');
          debugPrint('Notify supported: ${characteristic.properties.notify}');
          try {
            await _subscribeHeartRate(characteristic);

            debugPrint(
              'Heart Rate isNotifying: ${characteristic.isNotifying}',
            );
          } catch (e) {
            debugPrint('Heart Rate subscription failed: $e');
          }
        }

        // Battery
        if (service.uuid == batteryService &&
            characteristic.uuid ==
                batteryCharacteristic) {
          _batteryChar = characteristic;
          batteryFound = true;

          debugPrint('Battery Characteristic FOUND');

          try {
            await _subscribeBattery(characteristic);
          } catch (e) {
            debugPrint('Battery subscription failed: $e');
          }
        }
      }
    }
    debugPrint('Heart Rate Found: $heartRateFound');
    debugPrint('Battery Found: $batteryFound');
  }

  // Subscribe to real-time heart-rate data
  Future<void> _subscribeHeartRate(
      BluetoothCharacteristic characteristic,
      ) async {
    await _heartRateSub?.cancel();

    if (!characteristic.properties.notify &&
        !characteristic.properties.indicate) {
      debugPrint('Heart rate notifications not supported');
      return;
    }

    _heartRateSub = characteristic.onValueReceived.listen(
          (value) {
        debugPrint('Heart rate packet received');
        _parseHeartRate(value);
      },
      onError: (Object error) {
        debugPrint('Heart rate stream error: $error');
      },
    );

    try {
      await characteristic.setNotifyValue(true);

      debugPrint(
        'Heart rate notifications enabled: '
            '${characteristic.isNotifying}',
      );
    } catch (e) {
      await _heartRateSub?.cancel();
      _heartRateSub = null;
      debugPrint('Failed to enable heart rate notifications');
      rethrow;
    }
  }

  // Parse standard BLE Heart Rate Measurement
  void _parseHeartRate(List<int> value) {
    if (value.length < 2) return;

    final flags = value[0];
    final is16Bit = (flags & 0x01) != 0;

    final int bpm;

    if (is16Bit) {
      if (value.length < 3) return;

      bpm = value[1] | (value[2] << 8);
    } else {
      bpm = value[1];
    }

    final contactSupported = (flags & 0x04) != 0;
    final contactDetected = (flags & 0x02) != 0;

    if (contactSupported && !contactDetected) {
      debugPrint('Heart rate sensor contact not detected');
      return;
    }

    if (bpm <= 0 || _heartRateController.isClosed) {
      return;
    }

    _heartRateController.add(bpm);

    debugPrint('Real heart rate measurement received');
  }


  // Subscribe to battery level
  Future<void> _subscribeBattery(
      BluetoothCharacteristic characteristic,
      ) async {
    await _batterySubscription?.cancel();

    if (characteristic.properties.notify ||
        characteristic.properties.indicate) {
      _batterySubscription =
          characteristic.onValueReceived.listen(
            _parseBattery,
          );

      await characteristic.setNotifyValue(true);
    }

    if (characteristic.properties.read) {
      final value = await characteristic.read();
      _parseBattery(value);
    }
  }

  // Parse standard battery percentage
  void _parseBattery(List<int> value) {
    if (value.isEmpty) return;

    final battery = value[0];

    if (battery < 0 || battery > 100) return;

    _batteryController.add(battery);

    debugPrint('Real Battery Level: $battery%');
  }

  // Manually refresh battery information
  Future<void> syncData() async {
    if (!_connected) {
      throw Exception('No BLE device connected.');
    }

    final characteristic = _batteryChar;

    if (characteristic != null &&
        characteristic.properties.read) {
      final value = await characteristic.read();
      _parseBattery(value);
    }

    // Heart rate updates automatically through
    // BLE notifications.
  }

  // Clear BLE subscriptions
  Future<void> _clearCharacteristicSubscriptions() async {
    await _heartRateSubscription?.cancel();
    await _batterySubscription?.cancel();

    _heartRateSubscription = null;
    _batterySubscription = null;
    _batteryChar = null;
    _heartRateSub = null;
  }

  // Disconnect from BLE device
  Future<void> disconnect() async {
    await _connectionSubscription?.cancel();
    _connectionSubscription = null;

    await _clearCharacteristicSubscriptions();

    final device = _device;

    _device = null;
    _connected = false;

    try {
      if (device != null) {
        await device.disconnect();
      }
    } finally {
      _connectionController.add(false);
    }
  }

  // Release resources
  Future<void> dispose() async {
    try {
      await stopScan();
    } catch (e) {
      debugPrint('Stop scan error: $e');
    }

    try {
      await disconnect();
    } catch (e) {
      debugPrint('Disconnect error: $e');
    }

    await _heartRateSub?.cancel();
    _heartRateSub = null;

    if (!_heartRateController.isClosed) {
      await _heartRateController.close();
    }

    if (!_batteryController.isClosed) {
      await _batteryController.close();
    }

    if (!_connectionController.isClosed) {
      await _connectionController.close();
    }
  }
}