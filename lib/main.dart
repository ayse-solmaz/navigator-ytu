import 'package:flutter/material.dart';

import 'ui/navigation_screen.dart';

void main() {
  runApp(const FacultyNavigationApp());
}

class FacultyNavigationApp extends StatelessWidget {
  const FacultyNavigationApp({super.key});

  @override
  Widget build(BuildContext context) {
    const surfaceDark = Color(0xFF0B1120);
    const cardDark = Color(0xFF111A2E);
    const accentCyan = Color(0xFF38BDF8);

    final colorScheme = ColorScheme.fromSeed(
      seedColor: accentCyan,
      brightness: Brightness.dark,
      surface: surfaceDark,
    );

    return MaterialApp(
      title: 'Fakülte İç Mekan Navigasyon',
      debugShowCheckedModeBanner: false,
      themeMode: ThemeMode.dark,
      darkTheme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        colorScheme: colorScheme,
        scaffoldBackgroundColor: surfaceDark,
        appBarTheme: const AppBarTheme(
          backgroundColor: cardDark,
          foregroundColor: Color(0xFFF8FAFC),
          elevation: 0,
          scrolledUnderElevation: 0,
        ),
        chipTheme: ChipThemeData(
          backgroundColor: const Color(0xFF1A253D),
          selectedColor: const Color(0xFF0284C7),
          disabledColor: const Color(0xFF131B2E),
          labelStyle: const TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w500,
            color: Color(0xFFE2E8F0),
          ),
          secondaryLabelStyle: const TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            color: Colors.white,
          ),
          side: const BorderSide(color: Color(0xFF2B3B58)),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      ),
      home: const NavigationScreen(),
    );
  }
}
