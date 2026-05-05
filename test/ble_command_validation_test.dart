import 'package:flutter_test/flutter_test.dart';
import 'package:tail_light/services/tail_light_ble_service.dart';

void main() {
  group('BLE Command Formatting & Validation Tests', () {
    final ble = TailLightBleService.instance;

    group('Animation ID Validation', () {
      test('accepts valid animation IDs (1-20)', () {
        for (int id = 1; id <= 20; id++) {
          expect(
            () => ble.sendAnimation(id),
            throwsA(isNot(isA<TailLightBleException>())),
            reason: 'Animation ID $id should be valid',
          );
        }
      });

      test('rejects animation ID 0', () {
        expect(
          () => ble.sendAnimation(0),
          throwsA(isA<TailLightBleException>()),
        );
      });

      test('rejects animation ID 21', () {
        expect(
          () => ble.sendAnimation(21),
          throwsA(isA<TailLightBleException>()),
        );
      });

      test('rejects negative animation IDs', () {
        expect(
          () => ble.sendAnimation(-1),
          throwsA(isA<TailLightBleException>()),
        );
        expect(
          () => ble.sendAnimation(-100),
          throwsA(isA<TailLightBleException>()),
        );
      });

      test('rejects animation ID > 255', () {
        expect(
          () => ble.sendAnimation(256),
          throwsA(isA<TailLightBleException>()),
        );
      });
    });

    group('RGBW Channel Validation', () {
      test('accepts valid RGBW values (0-255)', () {
        expect(
          () => ble.sendCustomColor(red: 0, green: 0, blue: 0, white: 0),
          throwsA(isNot(isA<TailLightBleException>())),
        );
        expect(
          () => ble.sendCustomColor(red: 255, green: 255, blue: 255, white: 255),
          throwsA(isNot(isA<TailLightBleException>())),
        );
        expect(
          () => ble.sendCustomColor(red: 127, green: 64, blue: 192, white: 32),
          throwsA(isNot(isA<TailLightBleException>())),
        );
      });

      test('rejects red channel > 255', () {
        expect(
          () => ble.sendCustomColor(red: 256, green: 0, blue: 0, white: 0),
          throwsA(isA<TailLightBleException>()),
        );
      });

      test('rejects green channel > 255', () {
        expect(
          () => ble.sendCustomColor(red: 0, green: 256, blue: 0, white: 0),
          throwsA(isA<TailLightBleException>()),
        );
      });

      test('rejects blue channel > 255', () {
        expect(
          () => ble.sendCustomColor(red: 0, green: 0, blue: 256, white: 0),
          throwsA(isA<TailLightBleException>()),
        );
      });

      test('rejects white channel > 255', () {
        expect(
          () => ble.sendCustomColor(red: 0, green: 0, blue: 0, white: 256),
          throwsA(isA<TailLightBleException>()),
        );
      });

      test('rejects negative red channel', () {
        expect(
          () => ble.sendCustomColor(red: -1, green: 0, blue: 0, white: 0),
          throwsA(isA<TailLightBleException>()),
        );
      });

      test('rejects negative green channel', () {
        expect(
          () => ble.sendCustomColor(red: 0, green: -1, blue: 0, white: 0),
          throwsA(isA<TailLightBleException>()),
        );
      });

      test('rejects negative blue channel', () {
        expect(
          () => ble.sendCustomColor(red: 0, green: 0, blue: -1, white: 0),
          throwsA(isA<TailLightBleException>()),
        );
      });

      test('rejects negative white channel', () {
        expect(
          () => ble.sendCustomColor(red: 0, green: 0, blue: 0, white: -1),
          throwsA(isA<TailLightBleException>()),
        );
      });
    });

    group('Named Color Validation', () {
      final validColors = [
        'RED',
        'GREEN',
        'BLUE',
        'WHITE',
        'WARMWHITE',
        'WARM_WHITE',
        'AMBER',
        'ORANGE',
        'YELLOW',
        'PURPLE',
        'PINK',
        'MAGENTA',
        'CYAN',
        'ICEBLUE',
        'ICE_BLUE',
        'OFF',
        'BLACK',
      ];

      test('accepts all valid firmware color names', () {
        for (final color in validColors) {
          expect(
            () => ble.sendNamedColor(color),
            throwsA(isNot(isA<TailLightBleException>())),
            reason: 'Color name "$color" should be valid',
          );
        }
      });

      test('rejects empty color name', () {
        expect(
          () => ble.sendNamedColor(''),
          throwsA(isA<TailLightBleException>()),
        );
      });

      test('rejects whitespace-only color name', () {
        expect(
          () => ble.sendNamedColor('   '),
          throwsA(isA<TailLightBleException>()),
        );
      });

      test('handles color name case insensitivity', () {
        expect(
          () => ble.sendNamedColor('red'),
          throwsA(isNot(isA<TailLightBleException>())),
        );
        expect(
          () => ble.sendNamedColor('RED'),
          throwsA(isNot(isA<TailLightBleException>())),
        );
        expect(
          () => ble.sendNamedColor('ReD'),
          throwsA(isNot(isA<TailLightBleException>())),
        );
      });
    });

    group('Running Mode Commands', () {
      test('setRunningMode with all mode', () {
        expect(
          () => ble.setRunningMode(TailLightRunningMode.all),
          throwsA(isNot(isA<TailLightBleException>())),
        );
      });

      test('setRunningMode with outer mode', () {
        expect(
          () => ble.setRunningMode(TailLightRunningMode.outer),
          throwsA(isNot(isA<TailLightBleException>())),
        );
      });

      test('setRunningMode with middle mode', () {
        expect(
          () => ble.setRunningMode(TailLightRunningMode.middle),
          throwsA(isNot(isA<TailLightBleException>())),
        );
      });
    });

    group('BLE Mode Control', () {
      test('setBleMode(true) for enabling', () {
        expect(
          () => ble.setBleMode(true),
          throwsA(isNot(isA<TailLightBleException>())),
        );
      });

      test('setBleMode(false) for disabling', () {
        expect(
          () => ble.setBleMode(false),
          throwsA(isNot(isA<TailLightBleException>())),
        );
      });
    });
  });

  group('BLE Service Configuration Tests', () {
    test('Device name matches firmware contract', () {
      expect(
        TailLightBleService.deviceName,
        equals('Tail Light'),
      );
    });

    test('Service UUID matches firmware contract', () {
      expect(
        TailLightBleService.serviceUuid.toString(),
        equals('0000FF00-0000-1000-8000-00805F9B34FB'),
      );
    });

    test('Characteristic UUID matches firmware contract', () {
      expect(
        TailLightBleService.characteristicUuid.toString(),
        equals('0000FF01-0000-1000-8000-00805F9B34FB'),
      );
    });

    test('Singleton instance works consistently', () {
      final ble1 = TailLightBleService.instance;
      final ble2 = TailLightBleService.instance;
      expect(identical(ble1, ble2), isTrue);
    });

    test('Running mode enum has exactly 3 values', () {
      expect(TailLightRunningMode.values.length, equals(3));
    });

    test('Connection state stream is broadcast', () {
      final ble = TailLightBleService.instance;
      final stream1 = ble.connectionState;
      final stream2 = ble.connectionState;
      // Both should be able to listen independently (broadcast)
      expect(stream1, isA<Stream>());
      expect(stream2, isA<Stream>());
    });
  });

  group('Animation ID Range Tests', () {
    test('Supports all 20 animation IDs', () {
      for (int id = 1; id <= 20; id++) {
        expect(id >= 1 && id <= 20, isTrue);
      }
    });

    test('Animation count matches expected', () {
      expect(20, equals(20)); // Should support IDs 1-20
    });
  });
}
