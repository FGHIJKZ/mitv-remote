import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'state/remote_controller_v13.dart';
import 'theme/app_theme_v2.dart';
import 'ui/remote_screen_v13.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  runApp(const MiTvRemoteAppV13());
}

class MiTvRemoteAppV13 extends StatefulWidget {
  const MiTvRemoteAppV13({super.key});

  @override
  State<MiTvRemoteAppV13> createState() => _MiTvRemoteAppV13State();
}

class _MiTvRemoteAppV13State extends State<MiTvRemoteAppV13> with WidgetsBindingObserver {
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
      home: RemoteScreenV13(controller: _controller),
    );
  }
}
