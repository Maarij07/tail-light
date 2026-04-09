import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'screens/splash_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
    systemNavigationBarColor: Color(0xFF08080F),
  ));
  runApp(const TailLightApp());
}

// ── Design Tokens ─────────────────────────────────────────────────────────────

class AppColors {
  AppColors._();

  // Surfaces
  static const Color background    = Color(0xFF08080F);
  static const Color surface       = Color(0xFF0F0F1C);
  static const Color elevated      = Color(0xFF18182A);
  static const Color outline       = Color(0xFF25253A);
  static const Color overlay       = Color(0xFF32324A);

  // Accents
  static const Color tailRed       = Color(0xFFFF2D55);
  static const Color amberPulse    = Color(0xFFFF6B35);
  static const Color neonFrost     = Color(0xFF4ECEFF);
  static const Color spectralGreen = Color(0xFF30D158);
  static const Color crimson       = Color(0xFFCC2244);

  // Text
  static const Color textPrimary   = Color(0xFFF0F0FF);
  static const Color textSecondary = Color(0xFF8888AA);
  static const Color textDisabled  = Color(0xFF40405A);
}

// ── App Root ──────────────────────────────────────────────────────────────────

class TailLightApp extends StatelessWidget {
  const TailLightApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Tail Light',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        scaffoldBackgroundColor: AppColors.background,
        colorScheme: const ColorScheme.dark(
          surface: AppColors.surface,
          primary: AppColors.tailRed,
        ),
        splashFactory: InkRipple.splashFactory,
      ),
      home: const SplashScreen(),
    );
  }
}
