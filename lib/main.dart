import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'state/remote_controller_v6.dart';
import 'theme/app_theme_v2.dart';
import 'ui/remote_screen_v6.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  runApp(const MiTvRemoteAppV6());
}

class MiTvRemoteAppV6 extends StatefulWidget {
  const MiTvRemoteAppV6({super.key});

  @override
  State<MiTvRemoteAppV6> createState() => _MiTvRemoteAppV6State();
}

class _MiTvRemoteAppV6State extends State<MiTvRemoteAppV6> {
  late final RemoteControllerV6 _controller;

  @override
  void initState() {
    super.initState();
    _controller = RemoteControllerV6()..init();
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
      home: RemoteScreenV6(controller: _controller),
    );
  }
}
