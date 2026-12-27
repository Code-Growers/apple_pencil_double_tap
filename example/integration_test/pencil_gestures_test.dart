import 'package:apple_pencil_double_tap/apple_pencil_double_tap.dart';
import 'package:apple_pencil_double_tap_example/main.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

/// Makes gestures through UIKit's side of the plugin. See `ios/Runner/PencilGestureSimulator.swift`.
const pencil = MethodChannel(
  'apple_pencil_double_tap_example/pencil_simulator',
);

/// The order of UIKit's `UIPencilInteraction.PreferredAction`.
const actions = [
  PreferredAction.ignore,
  PreferredAction.switchEraser,
  PreferredAction.switchPrevious,
  PreferredAction.showColorPalette,
  PreferredAction.showInkAttributes,
  PreferredAction.showContextualPalette,
  PreferredAction.runSystemShortcut,
];

/// A value that a later iOS might add.
const futureValue = 99;

/// The order of UIKit's `UIPencilInteraction.Phase`.
const phases = [
  SqueezePhase.began,
  SqueezePhase.changed,
  SqueezePhase.ended,
  SqueezePhase.cancelled,
];

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  final plugin = ApplePencilDoubleTap();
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

  Future<void> make(String gesture, [Map<String, Object>? details]) async {
    await pencil.invokeMethod<void>(gesture, details);
    await pumpEventQueue();
  }

  setUp(() {
    for (final received in [legacyTaps, taps, squeezes, errors]) {
      received.clear();
    }
  });

  tearDown(() {
    plugin.dispose();
    expect(errors, isEmpty);
  });

  testWidgets('one interaction is attached to the app', (_) async {
    expect(await pencil.invokeMethod<int>('interactions'), 1);
  });

  testWidgets('a double tap arrives with its hover pose', (_) async {
    listen();
    await make('tap', {
      'action': 1,
      'pose': [120.5, 48.0, 0.25],
    });

    final tap = taps.single;
    expect(tap.preferredAction, PreferredAction.switchEraser);
    expect((tap.locationX, tap.locationY, tap.zOffset), (120.5, 48.0, 0.25));
    expect(squeezes, isEmpty);
    expect(legacyTaps, isEmpty);
  });

  testWidgets('a double tap arrives without a hover pose', (_) async {
    listen();
    await make('tap');

    final tap = taps.single;
    expect((tap.locationX, tap.locationY, tap.zOffset), (null, null, null));
  });

  testWidgets('a squeeze arrives phase by phase', (_) async {
    listen();
    for (var phase = 0; phase < phases.length; phase++) {
      await make('squeeze', {
        'action': 5,
        'phase': phase,
        'pose': [10.0 + phase, 20.0, 0.5],
      });
    }
    await make('squeeze', {'phase': futureValue});

    expect(squeezes.map((squeeze) => squeeze.squeezePhase), [
      ...phases,
      SqueezePhase.unknown,
    ]);
    expect(
      squeezes.first.preferredAction,
      PreferredAction.showContextualPalette,
    );
    expect(squeezes.map((squeeze) => squeeze.locationX), [
      10.0,
      11.0,
      12.0,
      13.0,
      null,
    ]);
    expect(taps, isEmpty);
  });

  testWidgets('every action from Settings is recognized', (_) async {
    listen();
    for (final action in [...actions.map(actions.indexOf), futureValue]) {
      await make('tap', {'action': action});
      await make('squeeze', {'action': action});
    }

    final expected = [...actions, PreferredAction.unknown];
    expect(taps.map((tap) => tap.preferredAction), expected);
    expect(squeezes.map((squeeze) => squeeze.preferredAction), expected);
  });

  testWidgets('a double tap before iPadOS 17.5 arrives', (_) async {
    listen();
    // The last two actions came with iPadOS 17.5.
    for (final action in [0, 1, 2, 3, 4, futureValue]) {
      await make('legacyTap', {'action': action});
    }

    expect(legacyTaps, [...actions.take(5), PreferredAction.unknown]);
    expect(taps, isEmpty);
  });

  testWidgets('a gesture that nobody listened to is not delivered later', (
    _,
  ) async {
    listen();
    plugin.dispose();
    await make('tap');
    await make('squeeze');
    listen();
    await pumpEventQueue();
    expect([...taps, ...squeezes], isEmpty);

    await make('tap');
    expect(taps, hasLength(1));
  });

  testWidgets('an error in a callback reaches onError', (_) async {
    final caught = <Object?>[];
    plugin.listen(
      onTapAction: (_) => throw StateError('app'),
      onError: caught.add,
    );
    await make('tap');
    expect(caught.single, isStateError);
  });

  testWidgets('the example shows the latest gesture', (tester) async {
    await tester.pumpWidget(const MyApp());
    expect(find.text('No gesture yet'), findsOneWidget);

    await make('tap', {'action': 1});
    await tester.pump();
    expect(find.textContaining('PreferredAction.switchEraser'), findsOneWidget);

    await make('squeeze', {'phase': 2});
    await tester.pump();
    expect(find.textContaining('SqueezePhase.ended'), findsOneWidget);
  });

  testWidgets('listening again replaces the callbacks', (_) async {
    final first = <TapAction>[];
    plugin.listen(onTapAction: first.add);
    listen();
    await make('tap');

    expect(first, isEmpty);
    expect(taps, hasLength(1));
  });
}
