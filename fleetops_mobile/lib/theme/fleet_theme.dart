import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../utils/fleet_motion.dart';

/// Web mobile ride portal tokens (`--ride-*` / auth / ops-card).
class FleetTheme {
  static const Color background = Color(0xFFF6F6F6);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color foreground = Color(0xFF1A1C1C);
  static const Color muted = Color(0xFFEEEEEE);
  static const Color mutedFg = Color(0xFF545454);
  static const Color faint = Color(0xFF8A8A8A);
  static const Color border = Color(0xFFEEEEEE);
  static const Color searchFill = Color(0xFFF3F3F3);
  static const Color elevated = Color(0xFFF0F0F0);
  static const Color primary = Color(0xFF171717);
  static const Color primaryFg = Color(0xFFFAFAFA);
  static const Color destructive = Color(0xFFDC2626);
  static const Color success = Color(0xFF15803D);
  static const Color warning = Color(0xFFCA8A04);
  static const Color warningFg = Color(0xFF854D0E);
  static const Color info = Color(0xFF2563EB);
  static const Color startRide = Color(0xFF0A7A3E);
  static const Color hero = Color(0xFF1A1A1A);

  static List<BoxShadow> get cardShadow => [
        BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 2, offset: const Offset(0, 1)),
        BoxShadow(color: Colors.black.withValues(alpha: 0.06), blurRadius: 14, offset: const Offset(0, 4), spreadRadius: -4),
      ];

  static ThemeData light() {
    final base = ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: ColorScheme.light(
        primary: primary,
        onPrimary: primaryFg,
        surface: surface,
        onSurface: foreground,
        error: destructive,
        onError: primaryFg,
        secondary: muted,
        onSecondary: foreground,
        outline: border,
      ),
      scaffoldBackgroundColor: background,
    );
    return base.copyWith(
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: FleetPageTransitionsBuilder(),
          TargetPlatform.iOS: FleetPageTransitionsBuilder(),
          TargetPlatform.linux: FleetPageTransitionsBuilder(),
          TargetPlatform.macOS: FleetPageTransitionsBuilder(),
          TargetPlatform.windows: FleetPageTransitionsBuilder(),
          TargetPlatform.fuchsia: FleetPageTransitionsBuilder(),
        },
      ),
      textTheme: GoogleFonts.plusJakartaSansTextTheme(base.textTheme).apply(
        bodyColor: foreground,
        displayColor: foreground,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: surface,
        foregroundColor: foreground,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: GoogleFonts.plusJakartaSans(
          fontWeight: FontWeight.w800,
          fontSize: 17,
          color: foreground,
        ),
      ),
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: surface,
        selectedItemColor: primary,
        unselectedItemColor: mutedFg,
        type: BottomNavigationBarType.fixed,
        elevation: 0,
        selectedLabelStyle: TextStyle(fontSize: 10, fontWeight: FontWeight.w800),
        unselectedLabelStyle: TextStyle(fontSize: 10, fontWeight: FontWeight.w600),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: primaryFg,
          minimumSize: const Size.fromHeight(48),
          textStyle: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w800),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surface,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: primary, width: 1.5),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      ),
    );
  }
}
