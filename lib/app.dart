import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'core/config/app_config.dart';
import 'core/theme/app_theme.dart';
import 'screens/main_shell.dart';
import 'screens/splash/splash_screen.dart';
import 'state/app_state.dart';

class TechTonicApp extends StatelessWidget {
  final StoreState storeState;
  final bool showSplash;

  const TechTonicApp({
    super.key,
    required this.storeState,
    this.showSplash = false,
  });

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<StoreState>.value(
      value: storeState,
      child: MaterialApp(
        title: AppConfig.appName,
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light(),
        home: showSplash ? const SplashScreen() : const MainShell(),
      ),
    );
  }
}
