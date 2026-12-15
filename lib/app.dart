import 'package:flutter/material.dart';
import 'screens/home_screen.dart';
import 'screens/splash_screen.dart';
import 'services/offline_service.dart';

class DynVinylApp extends StatefulWidget {
  const DynVinylApp({super.key});

  @override
  State<DynVinylApp> createState() => _DynVinylAppState();
}

class _DynVinylAppState extends State<DynVinylApp> {
  @override
  void dispose() {
    OfflineService().dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'DYN Vinyl',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF08090D),
        colorScheme: const ColorScheme.dark(
          primary: Color(0xFFC8102E),
          surface: Color(0xFF17191F),
        ),
        useMaterial3: true,
      ),
      home: const SplashScreen(next: HomeScreen()),
    );
  }
}
