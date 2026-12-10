import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'state/remote_controller_v13.dart';
import 'theme/app_theme_v2.dart';
import 'ui/remote_screen_v15.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  runApp(const MiTvRemoteAppV15());
}

class MiTvRemoteAppV15 extends StatefulWidget {
  const MiTvRemoteAppV15({super.key});

  @override
  State<MiTvRemoteAppV15> createState() => _MiTvRemoteAppV15State();
}

class _MiTvRemoteAppV15State extends State<MiTvRemoteAppV15> with WidgetsBindingObserver {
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
    return MaterialApp(
      title: 'รีโมททีวี',
      debugShowCheckedModeBanner: false,
      theme: AppThemeV2.dark,
      darkTheme: AppThemeV2.dark,
      themeMode: ThemeMode.dark,
      home: RemoteScreenV15(controller: _controller),
    );
  }
}
