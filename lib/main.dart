import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'state/remote_controller_v8.dart';
import 'theme/app_theme_v2.dart';
import 'ui/remote_screen_v8.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  runApp(const MiTvRemoteAppV8());
}

class MiTvRemoteAppV8 extends StatefulWidget {
  const MiTvRemoteAppV8({super.key});

  @override
  State<MiTvRemoteAppV8> createState() => _MiTvRemoteAppV8State();
}

class _MiTvRemoteAppV8State extends State<MiTvRemoteAppV8> with WidgetsBindingObserver {
  late final RemoteControllerV8 _controller;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _controller = RemoteControllerV8()..init();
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
      home: RemoteScreenV8(controller: _controller),
    );
  }
}
