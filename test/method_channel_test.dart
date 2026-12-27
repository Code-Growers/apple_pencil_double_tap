import 'package:apple_pencil_double_tap/apple_pencil_double_tap.dart';
import 'package:apple_pencil_double_tap/apple_pencil_double_tap_method_channel.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();
  const codec = StandardMethodCodec();

  final plugin = MethodChannelApplePencilDoubleTap();
  final legacyTaps = <PreferredAction>[];
  final taps = <TapAction>[];
  final squeezes = <SqueezeAction>[];
  final errors = <Object?>[];

  void listen() => plugin.listen(
    v1Callback: legacyTaps.add,
    onTapAction: taps.add,
    onSqueeze: squeezes.add,
    onError: errors.add,
  );

  /// Sends a message the way the engine does, buffering included.
  Future<void> send(String method, [Object? arguments]) async {
    binding.channelBuffers.push(
      plugin.methodChannel.name,
      codec.encodeMethodCall(MethodCall(method, arguments)),
      (_) {},
    );
    await pumpEventQueue();
  }

  tearDown(() {
    plugin.dispose();
    for (final received in [legacyTaps, taps, squeezes, errors]) {
      received.clear();
    }
  });

  test('uses the channel name of the native plugin', () {
    expect(
      plugin.methodChannel.name,
      'tech.codegrowers.applepencildoubletap/apple_pencil_double_tap_plugin',
    );
  });

  test('sorts events by kind', () async {
    listen();
    await pumpEventQueue();
    await send('onPencilDoubleTap', 'switchEraser');
    await send('onPencilDoubleTapV2', {
      'preferredAction': 'showColorPalette',
      'locationX': 1.5,
      'locationY': 2.5,
      'zOffset': 0.5,
    });
    await send('onPencilSqueeze', {
      'preferredAction': 'runSystemShortcut',
      'squeezePhase': 'changed',
      'locationX': null,
      'locationY': null,
      'zOffset': null,
    });

    expect(legacyTaps, [PreferredAction.switchEraser]);
    final tap = taps.single;
    expect(tap.preferredAction, PreferredAction.showColorPalette);
    expect((tap.locationX, tap.locationY, tap.zOffset), (1.5, 2.5, 0.5));
    final squeeze = squeezes.single;
    expect(squeeze.preferredAction, PreferredAction.runSystemShortcut);
    expect(squeeze.squeezePhase, SqueezePhase.changed);
    expect(squeeze.zOffset, isNull);
    expect(errors, isEmpty);
  });

  test('a legacy tap knows every action, and says so if it does not', () async {
    listen();
    await pumpEventQueue();
    for (final action in PreferredAction.values) {
      await send('onPencilDoubleTap', action.name);
    }
    await send('onPencilDoubleTap');
    await send('onPencilDoubleTap', 'from a later iOS');

    expect(legacyTaps, [
      ...PreferredAction.values,
      PreferredAction.unknown,
      PreferredAction.unknown,
    ]);
  });

  test('ignores unknown events and events without a callback', () async {
    plugin.listen(onError: errors.add);
    await pumpEventQueue();
    await send('onPencilDoubleTap', 'ignore');
    await send('onPencilDoubleTapV2', {'preferredAction': 'ignore'});
    await send('onPencilSqueeze', {'preferredAction': 'ignore'});
    await send('onSomethingNew', 1);
    expect(errors, isEmpty);
  });

  test('a gesture that nobody listened to is not delivered later', () async {
    await send('onPencilDoubleTap', 'ignore');
    listen();
    await pumpEventQueue();
    expect(legacyTaps, isEmpty, reason: 'made before the first listen()');

    plugin.dispose();
    await send('onPencilDoubleTap', 'ignore');
    listen();
    await pumpEventQueue();
    expect(legacyTaps, isEmpty, reason: 'made after dispose()');

    await send('onPencilDoubleTap', 'switchEraser');
    expect(legacyTaps, [PreferredAction.switchEraser]);
  });

  test('listening again replaces the callbacks', () async {
    final first = <PreferredAction>[];
    plugin.listen(v1Callback: first.add);
    listen();
    await pumpEventQueue();
    await send('onPencilDoubleTap', 'ignore');
    expect(first, isEmpty);
    expect(legacyTaps, hasLength(1));
  });

  group('errors', () {
    void throwing({Function(dynamic)? onError}) => plugin.listen(
      onTapAction: (_) => throw StateError('app'),
      onSqueeze: squeezes.add,
      onError: onError,
    );

    test('reach onError, and later events still arrive', () async {
      throwing(onError: errors.add);
      await pumpEventQueue();
      await send('onPencilDoubleTapV2', {'preferredAction': 'ignore'});
      await send('onPencilSqueeze', {'preferredAction': 'ignore'});
      expect(errors, [isStateError, isA<TypeError>()]);

      await send('onPencilSqueeze', {
        'preferredAction': 'ignore',
        'squeezePhase': 'ended',
      });
      expect(squeezes, hasLength(1));
    });

    test('are reported to Flutter without onError', () async {
      final reported = <FlutterErrorDetails>[];
      final original = FlutterError.onError;
      FlutterError.onError = reported.add;
      addTearDown(() => FlutterError.onError = original);

      throwing();
      await pumpEventQueue();
      await send('onPencilDoubleTapV2', {'preferredAction': 'ignore'});
      expect(reported.single.exception, isStateError);
      expect(reported.single.library, 'apple_pencil_double_tap');
    });
  });
}
