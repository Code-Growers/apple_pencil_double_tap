# Apple Pencil gesture example

Requires Dart 3.14+, Flutter 3.50+, and iOS/iPadOS 15+.

Run `flutter pub get`, then `flutter run` on a supported device. The example shows and logs double-tap events and Apple Pencil Pro squeeze phases. Apple Pencil (2nd generation) supports double-tap; Apple Pencil Pro supports both gestures, with squeeze requiring iPadOS 17.5+.

The app can also be included on iPhone Duo, but its announced Apple Pencil (USB-C) support provides neither double-tap nor squeeze. No gesture events are expected there. A simulator has no Pencil, so the tests in `integration_test` hand the plugin its gestures through UIKit's side of the plugin. Run them with `flutter test integration_test -d <simulator>`.

The listener is registered in `initState` and removed in `dispose`. See the [package README](../README.md) for device compatibility and the full API.
