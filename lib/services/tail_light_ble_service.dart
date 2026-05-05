import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:permission_handler/permission_handler.dart';

import '../models/ble_device.dart';

enum TailLightRunningMode { all, outer, middle }

enum TailLightConnectionState { disconnected, connecting, connected }

class TailLightBleService {
  TailLightBleService._();

  static final TailLightBleService instance = TailLightBleService._();

  static const deviceName = 'Tail Light';
  static final serviceUuid = Guid('0000FF00-0000-1000-8000-00805F9B34FB');
  static final characteristicUuid = Guid(
    '0000FF01-0000-1000-8000-00805F9B34FB',
  );

  BluetoothDevice? _connectedDevice;
  BluetoothCharacteristic? _commandCharacteristic;
  StreamSubscription<BluetoothConnectionState>? _connectionStateSubscription;
  final _connectionStateController =
      StreamController<TailLightConnectionState>.broadcast();

  BluetoothDevice? get connectedDevice => _connectedDevice;
  BluetoothCharacteristic? get commandCharacteristic => _commandCharacteristic;

  Stream<TailLightConnectionState> get connectionState =>
      _connectionStateController.stream;

  Stream<bool> get isScanning => FlutterBluePlus.isScanning;
  Stream<BluetoothAdapterState> get adapterState =>
      FlutterBluePlus.adapterState;
  BluetoothAdapterState get adapterStateNow => FlutterBluePlus.adapterStateNow;

  Stream<List<BleDevice>> get scanResults {
    return FlutterBluePlus.scanResults.map((results) {
      final devices =
          results.where(_matchesTailLight).map(_toBleDevice).toList()
            ..sort((a, b) => b.rssi.compareTo(a.rssi));
      return devices;
    });
  }

  Future<bool> requestPermissions() async {
    final statuses = await [
      Permission.bluetoothScan,
      Permission.bluetoothConnect,
      Permission.locationWhenInUse,
    ].request();

    final scanOk = statuses[Permission.bluetoothScan]?.isGranted ?? true;
    final connectOk = statuses[Permission.bluetoothConnect]?.isGranted ?? true;
    final locationStatus = statuses[Permission.locationWhenInUse];
    final locationOk =
        locationStatus == null ||
        locationStatus.isGranted ||
        locationStatus.isLimited;

    return scanOk && connectOk && locationOk;
  }

  Future<void> startScan() async {
    await stopScan();
    await FlutterBluePlus.startScan(
      timeout: const Duration(seconds: 10),
      androidUsesFineLocation: true,
      continuousUpdates: true,
    );
  }

  Future<void> stopScan() async {
    if (FlutterBluePlus.isScanningNow) {
      await FlutterBluePlus.stopScan();
    }
  }

  bool get canRequestBluetoothEnable => !kIsWeb && Platform.isAndroid;

  Future<void> requestBluetoothEnable() async {
    if (!canRequestBluetoothEnable) {
      throw const TailLightBleException(
        'Bluetooth needs to be turned on from your device settings.',
      );
    }
    await FlutterBluePlus.turnOn();
  }

  Future<TailLightConnection> connect(
    BleDevice device, {
    ValueChanged<TailLightConnectionPhase>? onPhase,
  }) async {
    final bluetoothDevice = device.bluetoothDevice;
    if (bluetoothDevice == null) {
      throw TailLightBleException('No BLE device handle available.');
    }

    await stopScan();
    onPhase?.call(TailLightConnectionPhase.connecting);
    _connectionStateController.add(TailLightConnectionState.connecting);
    
    await bluetoothDevice.connect(
      license: License.free,
      timeout: const Duration(seconds: 15),
    );

    onPhase?.call(TailLightConnectionPhase.discoveringServices);
    final services = await bluetoothDevice.discoverServices();
    BluetoothService? tailLightService;
    for (final service in services) {
      if (service.uuid == serviceUuid) {
        tailLightService = service;
        break;
      }
    }

    if (tailLightService == null) {
      await bluetoothDevice.disconnect();
      throw TailLightBleException('Tail Light service was not found.');
    }

    BluetoothCharacteristic? characteristic;
    for (final item in tailLightService.characteristics) {
      if (item.uuid == characteristicUuid) {
        characteristic = item;
        break;
      }
    }

    if (characteristic == null) {
      await bluetoothDevice.disconnect();
      throw TailLightBleException(
        'Tail Light command characteristic was not found.',
      );
    }

    if (!characteristic.properties.write &&
        !characteristic.properties.writeWithoutResponse) {
      await bluetoothDevice.disconnect();
      throw TailLightBleException('Tail Light characteristic is not writable.');
    }

    _connectedDevice = bluetoothDevice;
    _commandCharacteristic = characteristic;
    onPhase?.call(TailLightConnectionPhase.ready);
    _connectionStateController.add(TailLightConnectionState.connected);

    // Monitor for disconnection
    _connectionStateSubscription?.cancel();
    _connectionStateSubscription =
        bluetoothDevice.connectionState.listen((state) {
      if (state == BluetoothConnectionState.disconnected) {
        _handleDisconnect();
      }
    });

    return TailLightConnection(
      device: bluetoothDevice,
      commandCharacteristic: characteristic,
    );
  }

  Future<void> sendCommand(String command) async {
    final characteristic = _commandCharacteristic;
    if (characteristic == null) {
      throw const TailLightBleException(
        'Tail Light is not ready for BLE commands yet.',
      );
    }

    final trimmed = command.trim();
    if (trimmed.isEmpty) {
      throw const TailLightBleException('Command cannot be empty.');
    }

    final supportsWriteWithoutResponse =
        characteristic.properties.writeWithoutResponse;

    await characteristic.write(
      utf8.encode(trimmed),
      withoutResponse: supportsWriteWithoutResponse,
    );
  }

  Future<void> setBleMode(bool enabled) {
    return sendCommand(enabled ? 'ON' : 'OFF');
  }

  Future<void> setRunningMode(TailLightRunningMode mode) {
    switch (mode) {
      case TailLightRunningMode.all:
        return sendCommand('RUN,ALL');
      case TailLightRunningMode.outer:
        return sendCommand('RUN,OUTER');
      case TailLightRunningMode.middle:
        return sendCommand('RUN,MIDDLE');
    }
  }

  Future<void> sendNamedColor(String colorName) {
    final trimmed = colorName.trim().toUpperCase();
    if (trimmed.isEmpty) {
      throw const TailLightBleException('Color name cannot be empty.');
    }
    return sendCommand('COLOR,$trimmed');
  }

  Future<void> sendCustomColor({
    required int red,
    required int green,
    required int blue,
    required int white,
  }) {
    _validateChannel('Red', red);
    _validateChannel('Green', green);
    _validateChannel('Blue', blue);
    _validateChannel('White', white);

    return sendCommand('COLOR,CUSTOM,$red,$green,$blue,$white');
  }

  Future<void> sendAnimation(int animationId) {
    if (animationId < 1 || animationId > 20) {
      throw TailLightBleException(
        'Animation $animationId is outside the supported 1-20 range.',
      );
    }
    return sendCommand('ANIM,$animationId');
  }

  Future<void> disconnect() async {
    final device = _connectedDevice;
    _handleDisconnect();

    if (device != null) {
      await device.disconnect();
    }
  }

  void _handleDisconnect() {
    _connectionStateSubscription?.cancel();
    _connectionStateSubscription = null;
    _connectedDevice = null;
    _commandCharacteristic = null;
    _connectionStateController.add(TailLightConnectionState.disconnected);
  }

  BleDevice _toBleDevice(ScanResult result) {
    final advertisedName = result.advertisementData.advName;
    final platformName = result.device.platformName;
    final name = advertisedName.isNotEmpty
        ? advertisedName
        : platformName.isNotEmpty
        ? platformName
        : deviceName;

    return BleDevice(
      name: name,
      address: result.device.remoteId.toString(),
      rssi: result.rssi,
      isKnown: _advertisesTailLightService(result),
      bluetoothDevice: result.device,
    );
  }

  bool _matchesTailLight(ScanResult result) {
    final advertisedName = result.advertisementData.advName;
    final platformName = result.device.platformName;
    return _isTailLightName(advertisedName) ||
        _isTailLightName(platformName) ||
        _advertisesTailLightService(result);
  }

  bool _advertisesTailLightService(ScanResult result) {
    return result.advertisementData.serviceUuids.contains(serviceUuid);
  }

  bool _isTailLightName(String value) {
    final normalized = value.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');
    return normalized == 'taillight' || normalized.contains('taillight');
  }

  void _validateChannel(String label, int value) {
    if (value < 0 || value > 255) {
      throw TailLightBleException(
        '$label channel $value is outside the supported 0-255 range.',
      );
    }
  }
}

enum TailLightConnectionPhase { connecting, discoveringServices, ready }

class TailLightConnection {
  final BluetoothDevice device;
  final BluetoothCharacteristic commandCharacteristic;

  const TailLightConnection({
    required this.device,
    required this.commandCharacteristic,
  });
}

class TailLightBleException implements Exception {
  final String message;

  const TailLightBleException(this.message);

  @override
  String toString() => message;
}
