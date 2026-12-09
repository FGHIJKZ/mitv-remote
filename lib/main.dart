import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'state/remote_controller_v7.dart';
import 'theme/app_theme_v2.dart';
import 'ui/remote_screen_v7.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  runApp(const MiTvRemoteAppV7());
}

class MiTvRemoteAppV7 extends StatefulWidget {
  const MiTvRemoteAppV7({super.key});

  @override
  State<MiTvRemoteAppV7> createState() => _MiTvRemoteAppV7State();
}

class _MiTvRemoteAppV7State extends State<MiTvRemoteAppV7> with WidgetsBindingObserver {
  late final RemoteControllerV7 _controller;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _controller = RemoteControllerV7()..init();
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
      home: RemoteScreenV7(controller: _controller),
    );
  }
}
