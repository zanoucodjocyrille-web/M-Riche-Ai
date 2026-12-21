// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import 'core/network/backend_api.dart';
import 'core/theme/app_theme.dart';
import 'features/account/presentation/account_screens.dart';
import 'features/home/presentation/home_screen.dart';
import 'features/model_manager/presentation/model_manager_screen.dart';
import 'features/tools/presentation/tool_screens.dart';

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
      initialRoute: '/',
      routes: {
        '/': (_) => HomeScreen(backendApi: backendApi ?? RenderBackendApi()),
        '/models': (_) => const ModelManagerScreen(),
        '/history': (_) => const HistoryScreen(),
        '/profile': (_) => const ProfileScreen(),
        for (final entry in toolPages.entries)
          entry.key: (_) => ToolScreen(config: entry.value),
      },
    );
  }
}
