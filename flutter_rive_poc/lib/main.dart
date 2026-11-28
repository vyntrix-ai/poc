import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:rive/rive.dart' as rive;

import 'launch_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // The Rafi Tone app is landscape-only.
  await SystemChrome.setPreferredOrientations(const [
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ]);
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);

  // Start the Rive runtime (rive 0.14.x returns true when it is ready).
  // The Rive Renderer is needed for feathered (soft) shadows; fall back to
  // Flutter's renderer if it is not supported on this device.
  final ready = await rive.RiveNative.init();
  final riveFactory = ready && rive.Factory.rive.isSupported ? rive.Factory.rive : rive.Factory.flutter;
  if (!ready) debugPrint('Rive native runtime failed to start.');

  runApp(RafiGameApp(riveFactory: riveFactory));
}

class RafiGameApp extends StatelessWidget {
  const RafiGameApp({super.key, required this.riveFactory});

  final rive.Factory riveFactory;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Rafi Tone - Rive POC',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(colorSchemeSeed: const Color(0xFFE53935), useMaterial3: true),
      home: LaunchScreen(riveFactory: riveFactory),
    );
  }
}
