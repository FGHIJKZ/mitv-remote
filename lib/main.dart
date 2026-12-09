import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'state/remote_controller_v9.dart';
import 'theme/app_theme_v2.dart';
import 'ui/remote_screen_v9.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  runApp(const MiTvRemoteAppV9());
}

class MiTvRemoteAppV9 extends StatefulWidget {
  const MiTvRemoteAppV9({super.key});

  @override
  State<MiTvRemoteAppV9> createState() => _MiTvRemoteAppV9State();
}

class _MiTvRemoteAppV9State extends State<MiTvRemoteAppV9> with WidgetsBindingObserver {
  late final RemoteControllerV9 _controller;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _controller = RemoteControllerV9()..init();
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
      home: RemoteScreenV9(controller: _controller),
    );
  }
}
