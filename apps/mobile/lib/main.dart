// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import 'core/network/backend_api.dart';
import 'core/theme/app_theme.dart';
import 'features/home/presentation/home_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MRicheAiApp());
}

class MRicheAiApp extends StatelessWidget {
  const MRicheAiApp({super.key, this.backendApi});

  final BackendApi? backendApi;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: "M'RICHE AI",
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: ThemeMode.system,
      home: HomeScreen(backendApi: backendApi ?? RenderBackendApi()),
    );
  }
}
