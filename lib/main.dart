import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'state/remote_controller_v12.dart';
import 'theme/app_theme_v2.dart';
import 'ui/remote_screen_v12.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  runApp(const MiTvRemoteAppV12());
}

class MiTvRemoteAppV12 extends StatefulWidget {
  const MiTvRemoteAppV12({super.key});

  @override
  State<MiTvRemoteAppV12> createState() => _MiTvRemoteAppV12State();
}

class _MiTvRemoteAppV12State extends State<MiTvRemoteAppV12> with WidgetsBindingObserver {
  late final RemoteControllerV12 _controller;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _controller = RemoteControllerV12()..init();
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
    return MaterialApp(
      title: 'รีโมททีวี',
      debugShowCheckedModeBanner: false,
      theme: AppThemeV2.dark,
      darkTheme: AppThemeV2.dark,
      themeMode: ThemeMode.dark,
      home: RemoteScreenV12(controller: _controller),
    );
  }
}
