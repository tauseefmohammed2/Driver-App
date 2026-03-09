import 'package:flutter/material.dart';

/// Parent theme: premium Uber-style (charcoal, teal accent, clean surfaces).
class AppColorsParent {
  AppColorsParent._();
  static const Color primary = Color(0xFF0D9488);
  static const Color primaryDark = Color(0xFF0A7A6F);
  static const Color accent = Color(0xFF10B981);
  static const Color surface = Color(0xFFFAFAFA);
  static const Color surfaceCard = Color(0xFFFFFFFF);
  static const Color onSurface = Color(0xFF18181B);
  static const Color onSurfaceVariant = Color(0xFF71717A);
  static const Color outline = Color(0xFFE4E4E7);
  static const Color success = Color(0xFF22C55E);
  static const Color error = Color(0xFFEF4444);
}

/// Driver theme: blue (professional, distinct from parent).
class AppColorsDriver {
  AppColorsDriver._();
  static const Color primary = Color(0xFF2563EB);
  static const Color primaryDark = Color(0xFF1D4ED8);
  static const Color accent = Color(0xFFF97316);
  static const Color surface = Color(0xFFF8FAFC);
  static const Color surfaceCard = Color(0xFFFFFFFF);
  static const Color onSurface = Color(0xFF0F172A);
  static const Color onSurfaceVariant = Color(0xFF64748B);
  static const Color outline = Color(0xFFE2E8F0);
  static const Color success = Color(0xFF059669);
  static const Color error = Color(0xFFDC2626);
}

/// Landing page: neutral slate so it doesn't match parent or driver.
class AppColorsLanding {
  AppColorsLanding._();
  static const Color primary = Color(0xFF475569);
  static const Color primaryDark = Color(0xFF334155);
  static const Color accent = Color(0xFF64748B);
  static const Color surface = Color(0xFFF8FAFC);
  static const Color surfaceCard = Color(0xFFFFFFFF);
  static const Color onSurface = Color(0xFF0F172A);
  static const Color onSurfaceVariant = Color(0xFF64748B);
  static const Color outline = Color(0xFFE2E8F0);
  static const Color success = Color(0xFF059669);
  static const Color error = Color(0xFFDC2626);
}
