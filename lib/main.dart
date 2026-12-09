import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'state/remote_controller_v10.dart';
import 'theme/app_theme_v2.dart';
import 'ui/remote_screen_v10.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  runApp(const MiTvRemoteAppV10());
}

class MiTvRemoteAppV10 extends StatefulWidget {
  const MiTvRemoteAppV10({super.key});

  @override
  State<MiTvRemoteAppV10> createState() => _MiTvRemoteAppV10State();
}

class _MiTvRemoteAppV10State extends State<MiTvRemoteAppV10> with WidgetsBindingObserver {
  late final RemoteControllerV10 _controller;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _controller = RemoteControllerV10()..init();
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
      home: RemoteScreenV10(controller: _controller),
    );
  }
}
