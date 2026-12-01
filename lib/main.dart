import 'package:flutter/material.dart';

import 'core/theme/app_theme.dart';
import 'ui/navigation_screen.dart';

void main() {
  runApp(const FacultyNavigationApp());
}

class FacultyNavigationApp extends StatelessWidget {
  const FacultyNavigationApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Elektrik-Elektronik Fakültesi Navigasyon',
      debugShowCheckedModeBanner: false,
      themeMode: ThemeMode.light,
      theme: AppTheme.lightTheme,
      home: const NavigationScreen(),
    );
  }
}
