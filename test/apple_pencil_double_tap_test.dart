import 'package:apple_pencil_double_tap/apple_pencil_double_tap.dart';
import 'package:apple_pencil_double_tap/apple_pencil_double_tap_method_channel.dart';
import 'package:apple_pencil_double_tap/apple_pencil_double_tap_platform_interface.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';

class FakePlatform extends ApplePencilDoubleTapPlatform {
  final listened = <List<Function?>>[];
  var disposed = 0;

  @override
  void listen({
    Function(PreferredAction p1)? v1Callback,
    Function(TapAction p1)? onTapAction,
    Function(SqueezeAction p1)? onSqueeze,
    Function(dynamic e)? onError,
  }) => listened.add([v1Callback, onTapAction, onSqueeze, onError]);

  @override
  void dispose() => disposed++;
}

class IncompletePlatform extends ApplePencilDoubleTapPlatform {}

class UnverifiedPlatform implements ApplePencilDoubleTapPlatform {
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class MockPlatform extends UnverifiedPlatform with MockPlatformInterfaceMixin {}

void main() {
  final original = ApplePencilDoubleTapPlatform.instance;
  late FakePlatform platform;

  setUp(
    () => ApplePencilDoubleTapPlatform.instance = platform = FakePlatform(),
  );
  tearDown(() => ApplePencilDoubleTapPlatform.instance = original);

  void onTap(PreferredAction _) {}
  void onTapAction(TapAction _) {}
  void onSqueeze(SqueezeAction _) {}
  void onError(dynamic _) {}

  void listen() => ApplePencilDoubleTap().listen(
    v1Callback: onTap,
    onTapAction: onTapAction,
    onSqueeze: onSqueeze,
    onError: onError,
  );

  testWidgets('listens on iOS only, and never in a browser', (_) async {
    listen();
    final expected = defaultTargetPlatform == TargetPlatform.iOS && !kIsWeb
        ? [
            [onTap, onTapAction, onSqueeze, onError],
          ]
        : isEmpty;
    expect(platform.listened, expected);
  }, variant: TargetPlatformVariant.all());

  test('dispose reaches the platform', () {
    ApplePencilDoubleTap().dispose();
    expect(platform.disposed, 1);
  });

  group('platform interface', () {
    test('uses the method channel by default', () {
      expect(original, isA<MethodChannelApplePencilDoubleTap>());
    });

    test('accepts only implementations that extend it, and mocks', () {
      expect(
        () => ApplePencilDoubleTapPlatform.instance = UnverifiedPlatform(),
        throwsA(isA<AssertionError>()),
      );
      expect(ApplePencilDoubleTapPlatform.instance, same(platform));

      final mock = MockPlatform();
      ApplePencilDoubleTapPlatform.instance = mock;
      expect(ApplePencilDoubleTapPlatform.instance, same(mock));
    });

    test('an implementation has to provide both methods', () {
      expect(IncompletePlatform().listen, throwsUnimplementedError);
      expect(IncompletePlatform().dispose, throwsUnimplementedError);
    });
  });
}
