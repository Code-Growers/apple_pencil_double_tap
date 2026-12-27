import 'package:apple_pencil_double_tap/apple_pencil_double_tap.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('every preferred action is read from its native name', () {
    for (final action in PreferredAction.values) {
      expect(PreferredAction.fromString(action.name), action);
    }
    expect(PreferredAction.fromString(''), PreferredAction.unknown);
    expect(PreferredAction.fromString('Ignore'), PreferredAction.unknown);
  });

  test('every squeeze phase is read from its native name', () {
    for (final phase in SqueezePhase.values) {
      expect(SqueezePhase.fromString(phase.name), phase);
    }
    expect(SqueezePhase.fromString(''), SqueezePhase.unknown);
    expect(SqueezePhase.fromString('Began'), SqueezePhase.unknown);
  });

  const pose = {'zOffset': 0.5, 'locationX': 100.0, 'locationY': 200.0};

  group('TapAction', () {
    test('keeps what the native side sent', () {
      final tap = TapAction.fromJson({
        'preferredAction': 'switchEraser',
        ...pose,
      });
      expect(tap.toJson(), {
        'preferredAction': PreferredAction.switchEraser,
        ...pose,
      });
      expect(tap.toString(), tap.toJson().toString());
    });

    test('has no hover pose if there was none', () {
      final tap = TapAction.fromJson({'preferredAction': 'ignore'});
      expect((tap.zOffset, tap.locationX, tap.locationY), (null, null, null));
    });

    test('needs a preferred action', () {
      expect(() => TapAction.fromJson({...pose}), throwsA(isA<TypeError>()));
    });
  });

  group('SqueezeAction', () {
    test('keeps what the native side sent', () {
      final squeeze = SqueezeAction.fromJson({
        'preferredAction': 'showContextualPalette',
        'squeezePhase': 'ended',
        ...pose,
      });
      expect(squeeze, isA<TapAction>());
      expect(squeeze.toJson(), {
        'preferredAction': PreferredAction.showContextualPalette,
        'squeezePhase': SqueezePhase.ended,
        ...pose,
      });
      expect(squeeze.toString(), squeeze.toJson().toString());
    });

    test('has no hover pose if there was none', () {
      final squeeze = SqueezeAction.fromJson({
        'preferredAction': 'ignore',
        'squeezePhase': 'cancelled',
      });
      expect(
        (squeeze.zOffset, squeeze.locationX, squeeze.locationY),
        (null, null, null),
      );
    });

    test('needs a preferred action and a phase', () {
      for (final missing in ['preferredAction', 'squeezePhase']) {
        final event = {'preferredAction': 'ignore', 'squeezePhase': 'began'}
          ..remove(missing);
        expect(
          () => SqueezeAction.fromJson(event),
          throwsA(isA<TypeError>()),
          reason: missing,
        );
      }
    });
  });
}
