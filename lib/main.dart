import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'state/remote_controller_v5.dart';
import 'theme/app_theme_v2.dart';
import 'ui/remote_screen_v5.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  runApp(const MiTvRemoteAppV5());
}

class MiTvRemoteAppV5 extends StatefulWidget {
  const MiTvRemoteAppV5({super.key});

  @override
  State<MiTvRemoteAppV5> createState() => _MiTvRemoteAppV5State();
}

class _MiTvRemoteAppV5State extends State<MiTvRemoteAppV5> {
  late final RemoteControllerV5 _controller;

  @override
  void initState() {
    super.initState();
    _controller = RemoteControllerV5()..init();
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
      home: RemoteScreenV5(controller: _controller),
    );
  }
}
