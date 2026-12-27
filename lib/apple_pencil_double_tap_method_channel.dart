/// Method-channel implementation of the Apple Pencil platform interface.
library;

import 'package:apple_pencil_double_tap/apple_pencil_double_tap_platform_interface.dart';
import 'package:apple_pencil_double_tap/entities/preferred_action.dart';
import 'package:apple_pencil_double_tap/entities/squeeze_action.dart';
import 'package:apple_pencil_double_tap/entities/tap_action.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Decodes Apple Pencil gesture messages sent by the native iOS plugin.
class MethodChannelApplePencilDoubleTap extends ApplePencilDoubleTapPlatform {
  /// Creates the default iOS method-channel implementation.
  MethodChannelApplePencilDoubleTap();

  /// Channel shared with the native plugin, exposed for testing.
  @visibleForTesting
  final methodChannel = const MethodChannel(
    'tech.codegrowers.applepencildoubletap/apple_pencil_double_tap_plugin',
  );

  @override
  void listen({
    Function(PreferredAction p1)? v1Callback,
    Function(TapAction p1)? onTapAction,
    Function(SqueezeAction p1)? onSqueeze,
    Function(dynamic e)? onError,
  }) {
    // A channel keeps the last message that nobody received and hands it to the
    // next listener, where an old gesture would act on a new screen.
    ServicesBinding.instance.channelBuffers
      ..allowOverflow(methodChannel.name, true)
      ..resize(methodChannel.name, 0);
    methodChannel.setMethodCallHandler((call) async {
      try {
        switch (call.method) {
          case 'onPencilDoubleTap':
            v1Callback?.call(PreferredAction.fromString('${call.arguments}'));
          case 'onPencilDoubleTapV2':
            onTapAction?.call(TapAction.fromJson(call.arguments));
          case 'onPencilSqueeze':
            onSqueeze?.call(SqueezeAction.fromJson(call.arguments));
        }
      } catch (error, stack) {
        if (onError != null) {
          onError(error);
        } else {
          // Rethrowing would only answer the native side, which ignores it.
          FlutterError.reportError(
            FlutterErrorDetails(
              exception: error,
              stack: stack,
              library: 'apple_pencil_double_tap',
              context: ErrorDescription('while handling a Pencil gesture'),
            ),
          );
        }
      }
    });
  }

  @override
  void dispose() {
    methodChannel.setMethodCallHandler(null);
  }
}
