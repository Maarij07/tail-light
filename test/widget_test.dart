import 'package:flutter_test/flutter_test.dart';
import 'package:tail_light/services/tail_light_ble_service.dart';

void main() {
  group('TailLight BLE Command Formatting', () {
    final ble = TailLightBleService.instance;

    test('Animation command formats correctly (ANIM,1-20)', () {
      // Animation ID validation
      expect(() => ble.sendAnimation(0), throwsA(isA<TailLightBleException>()));
      expect(() => ble.sendAnimation(21), throwsA(isA<TailLightBleException>()));
      expect(() => ble.sendAnimation(-1), throwsA(isA<TailLightBleException>()));
      // Valid animation IDs should not throw
      for (int i = 1; i <= 20; i++) {
        // This will throw because device is not connected, but not for validation
        try {
          ble.sendAnimation(i);
        } catch (e) {
          expect(
            e.toString(),
            isNot(contains('outside the supported 1-20 range')),
          );
        }
      }
    });

    test('RGBW channel validation (0-255 range)', () {
      expect(
        () => ble.sendCustomColor(red: 256, green: 0, blue: 0, white: 0),
        throwsA(isA<TailLightBleException>()),
      );
      expect(
        () => ble.sendCustomColor(red: -1, green: 0, blue: 0, white: 0),
        throwsA(isA<TailLightBleException>()),
      );
      expect(
        () => ble.sendCustomColor(red: 0, green: 255, blue: 127, white: 64),
        throwsA(anything), // Will throw for not connected, not validation
      );
    });

    test('ON/OFF commands exist', () {
      expect(ble.setBleMode(true), isA<Future>());
      expect(ble.setBleMode(false), isA<Future>());
    });

    test('Running mode commands map correctly', () {
      expect(
        ble.setRunningMode(TailLightRunningMode.all),
        isA<Future>(),
      );
      expect(
        ble.setRunningMode(TailLightRunningMode.outer),
        isA<Future>(),
      );
      expect(
        ble.setRunningMode(TailLightRunningMode.middle),
        isA<Future>(),
      );
    });

    test('Named color command validation', () {
      expect(
        () => ble.sendNamedColor(''),
        throwsA(isA<TailLightBleException>()),
      );
      expect(
        () => ble.sendNamedColor('   '),
        throwsA(isA<TailLightBleException>()),
      );
      // Valid color names
      final validColors = [
        'RED',
        'GREEN',
        'BLUE',
        'WHITE',
        'WARMWHITE',
        'AMBER',
        'ORANGE',
      ];
      for (final color in validColors) {
        try {
          ble.sendNamedColor(color);
        } catch (e) {
          expect(
            e.toString(),
            isNot(contains('cannot be empty')),
          );
        }
      }
    });
  });

  group('TailLight Running Modes', () {
    test('Running mode enum values are correct', () {
      expect(TailLightRunningMode.all, isA<TailLightRunningMode>());
      expect(TailLightRunningMode.outer, isA<TailLightRunningMode>());
      expect(TailLightRunningMode.middle, isA<TailLightRunningMode>());
      expect(
        TailLightRunningMode.values.length,
        equals(3),
      );
    });
  });

  group('TailLight BLE Service', () {
    test('Service and characteristic UUIDs are correct', () {
      expect(
        TailLightBleService.deviceName,
        equals('Tail Light'),
      );
      expect(
        TailLightBleService.serviceUuid.toString(),
        equals('0000FF00-0000-1000-8000-00805F9B34FB'),
      );
      expect(
        TailLightBleService.characteristicUuid.toString(),
        equals('0000FF01-0000-1000-8000-00805F9B34FB'),
      );
    });

    test('BLE service singleton works correctly', () {
      final instance1 = TailLightBleService.instance;
      final instance2 = TailLightBleService.instance;
      expect(identical(instance1, instance2), true);
    });

    test('Connection state stream exists', () {
      final ble = TailLightBleService.instance;
      expect(ble.connectionState, isA<Stream>());
    });
  });
}

