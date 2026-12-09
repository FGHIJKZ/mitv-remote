import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'state/remote_controller_v4.dart';
import 'theme/app_theme_v2.dart';
import 'ui/remote_screen_v4.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  runApp(const MiTvRemoteAppV4());
}

class MiTvRemoteAppV4 extends StatefulWidget {
  const MiTvRemoteAppV4({super.key});

  @override
  State<MiTvRemoteAppV4> createState() => _MiTvRemoteAppV4State();
}

class _MiTvRemoteAppV4State extends State<MiTvRemoteAppV4> {
  late final RemoteControllerV4 _controller;

  @override
  void initState() {
    super.initState();
    _controller = RemoteControllerV4()..init();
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
      home: RemoteScreenV4(controller: _controller),
    );
  }
}
