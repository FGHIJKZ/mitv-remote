import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'state/remote_controller_v13.dart';
import 'theme/app_theme_v2.dart';
import 'ui/remote_screen_v20.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  runApp(const MiTvRemoteAppV20());
}

class MiTvRemoteAppV20 extends StatefulWidget {
  const MiTvRemoteAppV20({super.key});

  @override
  State<MiTvRemoteAppV20> createState() => _MiTvRemoteAppV20State();
}

class _MiTvRemoteAppV20State extends State<MiTvRemoteAppV20> with WidgetsBindingObserver {
  late final RemoteControllerV13 _controller;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _controller = RemoteControllerV13()..init();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _controller.onAppResumed();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final activeTheme = AppThemeV2.forPreset(_controller.themePreset);
        return MaterialApp(
          title: 'รีโมททีวี',
          debugShowCheckedModeBanner: false,
          theme: activeTheme,
          darkTheme: activeTheme,
          themeMode: _controller.themePreset == AppThemePresetV23.graphite
              ? ThemeMode.light
              : ThemeMode.dark,
          home: RemoteScreenV20(controller: _controller),
        );
      },
    );
  }
}
