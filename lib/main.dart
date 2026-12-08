import 'package:flutter/material.dart';

import 'data/app_state.dart';
import 'routes/app_routes.dart';
import 'theme/app_theme.dart';

void main() {
  runApp(const FiS7etkApp());
}

class FiS7etkApp extends StatelessWidget {
  const FiS7etkApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: AppState.instance,
      builder: (context, _) => MaterialApp(
        title: 'FiS7etk',
        debugShowCheckedModeBanner: false,
        theme: appTheme(),
        darkTheme: appDarkTheme(),
        themeMode: AppState.instance.themeMode,
        initialRoute: '/',
        routes: buildAppRoutes(),
      ),
    );
  }
}
