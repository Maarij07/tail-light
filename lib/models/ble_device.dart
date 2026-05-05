import 'package:flutter_blue_plus/flutter_blue_plus.dart';

class BleDevice {
  final String name;
  final String address;
  final int rssi;
  final bool isKnown;
  final BluetoothDevice? bluetoothDevice;

  const BleDevice({
    required this.name,
    required this.address,
    required this.rssi,
    required this.isKnown,
    this.bluetoothDevice,
  });
}

const List<BleDevice> mockDevices = [
  BleDevice(
    name: 'Tail-L Pro',
    address: 'AA:BB:CC:DD:EE:FF',
    rssi: -62,
    isKnown: true,
  ),
  BleDevice(
    name: 'TL-Mini v2',
    address: 'FF:EE:DD:CC:BB:AA',
    rssi: -74,
    isKnown: false,
  ),
  BleDevice(
    name: 'Unknown Device',
    address: '11:22:33:44:55:66',
    rssi: -83,
    isKnown: false,
  ),
];
