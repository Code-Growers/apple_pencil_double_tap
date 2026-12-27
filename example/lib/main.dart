import 'package:apple_pencil_double_tap/apple_pencil_double_tap.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  final _applePencilDoubleTapPlugin = ApplePencilDoubleTap();
  var _latest = 'No gesture yet';

  @override
  void initState() {
    super.initState();
    initApplePencilListener();
  }

  void _show(String gesture) {
    debugPrint(gesture);
    setState(() => _latest = gesture);
  }

  void initApplePencilListener() {
    _applePencilDoubleTapPlugin.listen(
      v1Callback: (PreferredAction preferredAction) {
        _show('Double tap detected. Preferred user action: $preferredAction');
      },
      onTapAction: (TapAction action) {
        _show('TapAction: $action');
      },
      onSqueeze: (SqueezeAction action) {
        _show('SqueezeAction: $action');
      },
      onError: (e) {
        _show('Error: $e');
      },
    );
  }

  @override
  void dispose() {
    _applePencilDoubleTapPlugin.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home: Scaffold(
        appBar: AppBar(
          title: const Text('Apple pencil double tap plugin example app'),
        ),
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(_latest),
              const TextField(
                decoration: InputDecoration(
                  hintText: 'Write with Apple Pencil. On a supported iPad, double-tap or squeeze.',
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
