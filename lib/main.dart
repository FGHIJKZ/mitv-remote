import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'state/remote_controller_v3.dart';
import 'theme/app_theme_v2.dart';
import 'ui/remote_screen_v3.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  runApp(const MiTvRemoteAppV3());
}

class MiTvRemoteAppV3 extends StatefulWidget {
  const MiTvRemoteAppV3({super.key});

  @override
  State<MiTvRemoteAppV3> createState() => _MiTvRemoteAppV3State();
}

class _MiTvRemoteAppV3State extends State<MiTvRemoteAppV3> {
  late final RemoteControllerV3 _controller;

  @override
  void initState() {
    super.initState();
    _controller = RemoteControllerV3()..init();
  }

  @override
  void dispose() {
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
      home: RemoteScreenV3(controller: _controller),
    );
  }
}
