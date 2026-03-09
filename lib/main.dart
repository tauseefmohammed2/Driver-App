import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import 'core/notification_service.dart';
import 'core/theme_colors.dart';
import 'features/auth/domain/app_user.dart';
import 'features/auth/presentation/driver_auth_screen.dart';
import 'features/auth/presentation/driver_signup_flow_screen.dart';
import 'features/auth/presentation/landing_screen.dart';
import 'features/auth/presentation/parent_auth_screen.dart';
import 'features/auth/presentation/parent_signup_flow_screen.dart';
import 'features/auth/presentation/verify_otp_screen.dart';
import 'features/driver/presentation/driver_home_screen.dart';
import 'features/parent/presentation/parent_home_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await NotificationService.init();
  runApp(const ProviderScope(child: TrackingApp()));
}

ThemeData _buildThemeForColors({
  required Color primary,
  required Color primaryDark,
  required Color accent,
  required Color surface,
  required Color onSurface,
  required Color onSurfaceVariant,
  required Color outline,
  required Color error,
  required Color surfaceCard,
}) {
  final colorScheme = ColorScheme.light(
    primary: primary,
    onPrimary: Colors.white,
    primaryContainer: primary.withOpacity(0.12),
    onPrimaryContainer: primaryDark,
    secondary: accent,
    onSecondary: Colors.white,
    surface: surface,
    onSurface: onSurface,
    onSurfaceVariant: onSurfaceVariant,
    surfaceContainer: surfaceCard,
    outline: outline,
    error: error,
    onError: Colors.white,
  );
  return ThemeData(
    colorScheme: colorScheme,
    useMaterial3: true,
    scaffoldBackgroundColor: surface,
    fontFamily: GoogleFonts.plusJakartaSans().fontFamily,
    textTheme: GoogleFonts.plusJakartaSansTextTheme().copyWith(
      headlineLarge: GoogleFonts.plusJakartaSans(
        fontSize: 28,
        fontWeight: FontWeight.w800,
        letterSpacing: -0.5,
        color: onSurface,
      ),
      headlineMedium: GoogleFonts.plusJakartaSans(
        fontSize: 24,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.3,
        color: onSurface,
      ),
      titleLarge: GoogleFonts.plusJakartaSans(
        fontSize: 20,
        fontWeight: FontWeight.w700,
        color: onSurface,
      ),
      titleMedium: GoogleFonts.plusJakartaSans(
        fontSize: 16,
        fontWeight: FontWeight.w600,
        color: onSurface,
      ),
      bodyLarge: GoogleFonts.plusJakartaSans(
        fontSize: 16,
        fontWeight: FontWeight.w500,
        color: onSurface,
      ),
      bodyMedium: GoogleFonts.plusJakartaSans(
        fontSize: 14,
        fontWeight: FontWeight.w500,
        color: onSurfaceVariant,
      ),
      bodySmall: GoogleFonts.plusJakartaSans(
        fontSize: 12,
        fontWeight: FontWeight.w500,
        color: onSurfaceVariant,
      ),
      labelLarge: GoogleFonts.plusJakartaSans(
        fontSize: 14,
        fontWeight: FontWeight.w600,
      ),
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: Colors.white,
      foregroundColor: onSurface,
      elevation: 0,
      scrolledUnderElevation: 1,
      centerTitle: true,
      titleTextStyle: GoogleFonts.plusJakartaSans(
        fontSize: 18,
        fontWeight: FontWeight.w700,
        color: onSurface,
      ),
      iconTheme: IconThemeData(color: onSurface, size: 24),
    ),
    cardTheme: CardThemeData(
      color: surfaceCard,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
      ),
      clipBehavior: Clip.antiAlias,
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: primary,
        foregroundColor: Colors.white,
        minimumSize: const Size.fromHeight(56),
        elevation: 0,
        shadowColor: primary.withOpacity(0.35),
        textStyle: GoogleFonts.plusJakartaSans(
          fontSize: 16,
          fontWeight: FontWeight.w700,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: primary,
        foregroundColor: Colors.white,
        minimumSize: const Size.fromHeight(56),
        elevation: 0,
        textStyle: GoogleFonts.plusJakartaSans(
          fontSize: 16,
          fontWeight: FontWeight.w700,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: primary,
        minimumSize: const Size.fromHeight(56),
        textStyle: GoogleFonts.plusJakartaSans(
          fontSize: 16,
          fontWeight: FontWeight.w700,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        side: BorderSide(color: primary, width: 2),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: outline),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: outline),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: primary, width: 2),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: error),
      ),
      labelStyle: GoogleFonts.plusJakartaSans(
        fontSize: 14,
        fontWeight: FontWeight.w500,
        color: onSurfaceVariant,
      ),
      hintStyle: GoogleFonts.plusJakartaSans(
        fontSize: 14,
        color: onSurfaceVariant.withOpacity(0.8),
      ),
    ),
    tabBarTheme: TabBarThemeData(
      labelColor: primary,
      unselectedLabelColor: onSurfaceVariant,
      indicatorColor: primary,
      labelStyle: GoogleFonts.plusJakartaSans(
        fontSize: 14,
        fontWeight: FontWeight.w700,
      ),
      unselectedLabelStyle: GoogleFonts.plusJakartaSans(
        fontSize: 14,
        fontWeight: FontWeight.w500,
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      backgroundColor: onSurface,
      contentTextStyle: GoogleFonts.plusJakartaSans(color: Colors.white),
    ),
  );
}

ThemeData get _parentTheme => _buildThemeForColors(
      primary: AppColorsParent.primary,
      primaryDark: AppColorsParent.primaryDark,
      accent: AppColorsParent.accent,
      surface: AppColorsParent.surface,
      onSurface: AppColorsParent.onSurface,
      onSurfaceVariant: AppColorsParent.onSurfaceVariant,
      outline: AppColorsParent.outline,
      error: AppColorsParent.error,
      surfaceCard: AppColorsParent.surfaceCard,
    );

ThemeData get _driverTheme => _buildThemeForColors(
      primary: AppColorsDriver.primary,
      primaryDark: AppColorsDriver.primaryDark,
      accent: AppColorsDriver.accent,
      surface: AppColorsDriver.surface,
      onSurface: AppColorsDriver.onSurface,
      onSurfaceVariant: AppColorsDriver.onSurfaceVariant,
      outline: AppColorsDriver.outline,
      error: AppColorsDriver.error,
      surfaceCard: AppColorsDriver.surfaceCard,
    );

ThemeData get _landingTheme => _buildThemeForColors(
      primary: AppColorsLanding.primary,
      primaryDark: AppColorsLanding.primaryDark,
      accent: AppColorsLanding.accent,
      surface: AppColorsLanding.surface,
      onSurface: AppColorsLanding.onSurface,
      onSurfaceVariant: AppColorsLanding.onSurfaceVariant,
      outline: AppColorsLanding.outline,
      error: AppColorsLanding.error,
      surfaceCard: AppColorsLanding.surfaceCard,
    );

class TrackingApp extends StatelessWidget {
  const TrackingApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'School Bus Tracker',
      debugShowCheckedModeBanner: false,
      theme: _parentTheme,
      routerConfig: _router,
    );
  }
}

final _router = GoRouter(
  routes: [
    ShellRoute(
      builder: (context, state, child) {
        final path = state.uri.path;
        final role = state.uri.queryParameters['role'];
        final ThemeData theme;
        if (path == '/' || path.isEmpty) {
          theme = _landingTheme;
        } else if (path.startsWith('/driver') ||
            (path == '/verify-otp' && role == 'driver')) {
          theme = _driverTheme;
        } else {
          theme = _parentTheme;
        }
        return Theme(
          data: theme,
          child: child,
        );
      },
      routes: [
        GoRoute(
          path: '/',
          name: LandingScreen.routeName,
          builder: (context, state) => const LandingScreen(),
        ),
        GoRoute(
          path: '/parent/auth',
          name: ParentAuthScreen.routeName,
          builder: (context, state) => const ParentAuthScreen(),
        ),
        GoRoute(
          path: '/parent/signup',
          name: ParentSignupFlowScreen.routeName,
          builder: (context, state) => const ParentSignupFlowScreen(),
        ),
        GoRoute(
          path: '/driver/auth',
          name: DriverAuthScreen.routeName,
          builder: (context, state) => const DriverAuthScreen(),
        ),
        GoRoute(
          path: '/driver/signup',
          name: DriverSignupFlowScreen.routeName,
          builder: (context, state) => const DriverSignupFlowScreen(),
        ),
        GoRoute(
          path: '/verify-otp',
          name: VerifyOtpScreen.routeName,
          builder: (context, state) {
            final phone = state.uri.queryParameters['phone'] ?? '';
            final role = state.uri.queryParameters['role'] == 'driver'
                ? UserRole.driver
                : UserRole.parent;
            return VerifyOtpScreen(phone: phone, role: role);
          },
        ),
        GoRoute(
          path: '/parent',
          name: ParentHomeScreen.routeName,
          builder: (context, state) => const ParentHomeScreen(),
        ),
        GoRoute(
          path: '/driver',
          name: DriverHomeScreen.routeName,
          builder: (context, state) => const DriverHomeScreen(),
        ),
      ],
    ),
  ],
);
