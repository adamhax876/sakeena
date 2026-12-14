import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

// Theme IDs
enum AppThemeType {
  classic,    // الكلاسيكي - أخضر
  ocean,      // المحيط - أزرق فيروزي
  sunset,     // الغروب - برتقالي/وردي
  nature,     // الطبيعة - أخضر فاتح
  night,      // الليل - أزرق داكن
  royal,      // الملكي - بنفسجي
  ramadan,    // رمضان - بنفسجي ذهبي
}

class ThemeInfo {
  final AppThemeType type;
  final String nameAr;
  final String nameEn;
  final Color primaryColor;
  final Color secondaryColor;
  final IconData icon;

  const ThemeInfo({
    required this.type,
    required this.nameAr,
    required this.nameEn,
    required this.primaryColor,
    required this.secondaryColor,
    required this.icon,
  });
}

class AppColors {
  // Classic Theme - Islamic Green
  static const Color primary = Color(0xFF1B5E20);
  static const Color primaryLight = Color(0xFF4C8C4A);
  static const Color primaryDark = Color(0xFF003300);
  
  // Secondary Colors - Gold Accents
  static const Color secondary = Color(0xFFD4AF37);
  static const Color secondaryLight = Color(0xFFFFE168);
  static const Color secondaryDark = Color(0xFF9F8000);
  
  // Background Colors
  static const Color background = Color(0xFFF5F5F5);
  static const Color backgroundDark = Color(0xFF121212);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceDark = Color(0xFF1E1E1E);
  
  // Text Colors
  static const Color textPrimary = Color(0xFF212121);
  /// #6B6B6B instead of #757575: 4.23:1 on the classic page was just under
  /// WCAG AA for small text, this clears it at 4.89:1 and still reads as the
  /// quieter grey next to #212121 body text.
  static const Color textSecondary = Color(0xFF6B6B6B);
  static const Color textPrimaryDark = Color(0xFFE0E0E0);
  static const Color textSecondaryDark = Color(0xFF9E9E9E);
  
  // Prayer Time Colors
  static const Color fajr = Color(0xFF4A148C);
  static const Color sunrise = Color(0xFFFF6F00);
  static const Color dhuhr = Color(0xFFC97B3D);
  static const Color asr = Color(0xFFFF8F00);
  static const Color maghrib = Color(0xFFE65100);
  static const Color isha = Color(0xFF1A237E);
  
  // Ramadan Special Colors - Warm Lantern Theme
  static const Color ramadanPrimary = Color(0xFF1A237E);      // Deep twilight blue
  static const Color ramadanSecondary = Color(0xFFFFB74D);    // Warm lantern gold
  static const Color ramadanBackground = Color(0xFF0D1B2A);   // Night sky
  static const Color ramadanAccent = Color(0xFFE65100);       // Lantern orange glow
  static const Color ramadanLantern = Color(0xFFFFB300);      // Golden lantern
  static const Color ramadanMosque = Color(0xFF1A2B4A);       // Mosque silhouette
  
  // Ocean Theme Colors
  static const Color oceanPrimary = Color(0xFF006064);
  static const Color oceanSecondary = Color(0xFF00BCD4);
  static const Color oceanBackground = Color(0xFF001F24);
  
  // Sunset Theme Colors
  static const Color sunsetPrimary = Color(0xFFE65100);
  static const Color sunsetSecondary = Color(0xFFFFAB91);
  static const Color sunsetBackground = Color(0xFF1A0A00);
  
  // Nature Theme Colors
  static const Color naturePrimary = Color(0xFF2E7D32);
  static const Color natureSecondary = Color(0xFFA5D6A7);
  static const Color natureBackground = Color(0xFF0A1A0A);
  
  // Night Theme Colors
  static const Color nightPrimary = Color(0xFF1A237E);
  static const Color nightSecondary = Color(0xFF7986CB);
  static const Color nightBackground = Color(0xFF0A0A1A);
  
  // Royal Theme Colors - Royal Blue & Gold
  static const Color royalPrimary = Color(0xFF1565C0);
  static const Color royalSecondary = Color(0xFFFFD700);
  static const Color royalBackground = Color(0xFF0A1929);
}

class AppTheme {
  static const List<ThemeInfo> availableThemes = [
    ThemeInfo(
      type: AppThemeType.classic,
      nameAr: 'الكلاسيكي',
      nameEn: 'Classic',
      primaryColor: AppColors.primary,
      secondaryColor: AppColors.secondary,
      icon: Icons.mosque,
    ),
    ThemeInfo(
      type: AppThemeType.ocean,
      nameAr: 'المحيط',
      nameEn: 'Ocean',
      primaryColor: AppColors.oceanPrimary,
      secondaryColor: AppColors.oceanSecondary,
      icon: Icons.water,
    ),
    ThemeInfo(
      type: AppThemeType.sunset,
      nameAr: 'الغروب',
      nameEn: 'Sunset',
      primaryColor: AppColors.sunsetPrimary,
      secondaryColor: AppColors.sunsetSecondary,
      icon: Icons.wb_twilight,
    ),
    ThemeInfo(
      type: AppThemeType.nature,
      nameAr: 'الطبيعة',
      nameEn: 'Nature',
      primaryColor: AppColors.naturePrimary,
      secondaryColor: AppColors.natureSecondary,
      icon: Icons.park,
    ),
    ThemeInfo(
      type: AppThemeType.night,
      nameAr: 'الليل',
      nameEn: 'Night',
      primaryColor: AppColors.nightPrimary,
      secondaryColor: AppColors.nightSecondary,
      icon: Icons.nights_stay,
    ),
    ThemeInfo(
      type: AppThemeType.royal,
      nameAr: 'الملكي',
      nameEn: 'Royal',
      primaryColor: AppColors.royalPrimary,
      secondaryColor: AppColors.royalSecondary,
      icon: Icons.auto_awesome,
    ),
    ThemeInfo(
      type: AppThemeType.ramadan,
      nameAr: 'رمضان 🌙',
      nameEn: 'Ramadan',
      primaryColor: AppColors.ramadanPrimary,
      secondaryColor: AppColors.ramadanSecondary,
      icon: Icons.nightlight_round,
    ),
  ];

  // Get header gradient colors based on theme type
  static List<Color> getHeaderGradient(AppThemeType type) {
    switch (type) {
      case AppThemeType.classic:
        return [AppColors.primaryDark, AppColors.primary, AppColors.primaryLight];
      case AppThemeType.ocean:
        return [const Color(0xFF004D40), AppColors.oceanPrimary, AppColors.oceanSecondary];
      case AppThemeType.sunset:
        return [const Color(0xFFBF360C), AppColors.sunsetPrimary, AppColors.sunsetSecondary];
      case AppThemeType.nature:
        return [const Color(0xFF1B5E20), AppColors.naturePrimary, AppColors.natureSecondary];
      case AppThemeType.night:
        return [const Color(0xFF0D1421), AppColors.nightPrimary, AppColors.nightSecondary];
      case AppThemeType.royal:
        return [const Color(0xFF0D47A1), AppColors.royalPrimary, AppColors.royalSecondary];
      case AppThemeType.ramadan:
        // Warm lantern theme - twilight to gold gradient
        return [AppColors.ramadanMosque, AppColors.ramadanPrimary, AppColors.ramadanAccent];
    }
  }

  // Get title color based on theme type
  static Color getHeaderTitleColor(AppThemeType type) {
    switch (type) {
      case AppThemeType.classic:
        return Colors.white;
      case AppThemeType.ramadan:
        return AppColors.ramadanSecondary;
      case AppThemeType.royal:
        return AppColors.royalSecondary;
      default:
        return Colors.white;
    }
  }

  static ThemeData getTheme(AppThemeType type, {bool isDark = false}) {
    switch (type) {
      case AppThemeType.classic:
        return isDark ? darkTheme : lightTheme;
      case AppThemeType.ocean:
        return _buildTheme(
          AppColors.oceanPrimary,
          AppColors.oceanSecondary,
          AppColors.oceanBackground,
          isDark: true,
        );
      case AppThemeType.sunset:
        return _buildTheme(
          AppColors.sunsetPrimary,
          AppColors.sunsetSecondary,
          AppColors.sunsetBackground,
          isDark: true,
        );
      case AppThemeType.nature:
        return _buildTheme(
          AppColors.naturePrimary,
          AppColors.natureSecondary,
          AppColors.natureBackground,
          isDark: true,
        );
      case AppThemeType.night:
        return _buildTheme(
          AppColors.nightPrimary,
          AppColors.nightSecondary,
          AppColors.nightBackground,
          isDark: true,
        );
      case AppThemeType.royal:
        return _buildTheme(
          AppColors.royalPrimary,
          AppColors.royalSecondary,
          AppColors.royalBackground,
          isDark: true,
        );
      case AppThemeType.ramadan:
        return ramadanTheme;
    }
  }

  /// Ink for text sitting on [background]: white or near-black, whichever
  /// reads better. Sunset's orange only clears 4.5:1 with dark ink (5.54:1);
  /// every other theme's primary is dark enough for white.
  static Color onColor(Color background) {
    final l = background.computeLuminance();
    final onWhite = 1.05 / (l + 0.05);
    final onBlack = (l + 0.05) / 0.05;
    return onWhite >= onBlack ? Colors.white : Colors.black;
  }

  static ThemeData _buildTheme(
    Color primary,
    Color secondary,
    Color background, {
    required bool isDark,
  }) {
    final surface = isDark ? Color.lerp(background, Colors.white, 0.08)! : Colors.white;
    final textPrimary = isDark ? AppColors.textPrimaryDark : AppColors.textPrimary;
    final textSecondary = isDark ? AppColors.textSecondaryDark : AppColors.textSecondary;

    return ThemeData(
      useMaterial3: true,
      brightness: isDark ? Brightness.dark : Brightness.light,
      colorScheme: isDark
          ? ColorScheme.dark(
              primary: primary,
              secondary: secondary,
              surface: surface,
              background: background,
            )
          : ColorScheme.light(
              primary: primary,
              secondary: secondary,
              surface: surface,
              background: background,
            ),
      scaffoldBackgroundColor: background,
      appBarTheme: AppBarTheme(
        backgroundColor: surface,
        foregroundColor: isDark ? Colors.white : Colors.black,
        elevation: 0,
        centerTitle: true,
        titleTextStyle: GoogleFonts.amiri(
          fontSize: 24,
          fontWeight: FontWeight.bold,
          color: isDark ? secondary : primary,
        ),
      ),
      textTheme: TextTheme(
        displayLarge: GoogleFonts.amiri(
          fontSize: 32,
          fontWeight: FontWeight.bold,
          color: textPrimary,
        ),
        displayMedium: GoogleFonts.amiri(
          fontSize: 28,
          fontWeight: FontWeight.bold,
          color: textPrimary,
        ),
        headlineLarge: GoogleFonts.amiri(
          fontSize: 24,
          fontWeight: FontWeight.w600,
          color: textPrimary,
        ),
        headlineMedium: GoogleFonts.amiri(
          fontSize: 20,
          fontWeight: FontWeight.w600,
          color: textPrimary,
        ),
        bodyLarge: GoogleFonts.cairo(
          fontSize: 16,
          color: textPrimary,
        ),
        bodyMedium: GoogleFonts.cairo(
          fontSize: 14,
          color: textSecondary,
        ),
        labelLarge: GoogleFonts.cairo(
          fontSize: 14,
          fontWeight: FontWeight.w600,
          color: Colors.white,
        ),
      ),
      cardTheme: CardTheme(
        elevation: 4,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        color: surface,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: onColor(primary),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: secondary,
        foregroundColor: Colors.black,
      ),
      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        backgroundColor: surface,
        selectedItemColor: primary,
        unselectedItemColor: textSecondary,
        type: BottomNavigationBarType.fixed,
        elevation: 8,
      ),
    );
  }

  static ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: ColorScheme.light(
        primary: AppColors.primary,
        secondary: AppColors.secondary,
        surface: AppColors.surface,
        background: AppColors.background,
      ),
      scaffoldBackgroundColor: AppColors.background,
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        titleTextStyle: GoogleFonts.amiri(
          fontSize: 24,
          fontWeight: FontWeight.bold,
          color: Colors.white,
        ),
      ),
      textTheme: TextTheme(
        displayLarge: GoogleFonts.amiri(
          fontSize: 32,
          fontWeight: FontWeight.bold,
          color: AppColors.textPrimary,
        ),
        displayMedium: GoogleFonts.amiri(
          fontSize: 28,
          fontWeight: FontWeight.bold,
          color: AppColors.textPrimary,
        ),
        headlineLarge: GoogleFonts.amiri(
          fontSize: 24,
          fontWeight: FontWeight.w600,
          color: AppColors.textPrimary,
        ),
        headlineMedium: GoogleFonts.amiri(
          fontSize: 20,
          fontWeight: FontWeight.w600,
          color: AppColors.textPrimary,
        ),
        bodyLarge: GoogleFonts.cairo(
          fontSize: 16,
          color: AppColors.textPrimary,
        ),
        bodyMedium: GoogleFonts.cairo(
          fontSize: 14,
          color: AppColors.textSecondary,
        ),
        labelLarge: GoogleFonts.cairo(
          fontSize: 14,
          fontWeight: FontWeight.w600,
          color: Colors.white,
        ),
      ),
      cardTheme: CardTheme(
        elevation: 4,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        color: AppColors.surface,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: AppColors.secondary,
        foregroundColor: Colors.black,
      ),
      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        backgroundColor: AppColors.surface,
        selectedItemColor: AppColors.primary,
        unselectedItemColor: AppColors.textSecondary,
        type: BottomNavigationBarType.fixed,
        elevation: 8,
      ),
    );
  }

  static ThemeData get darkTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: ColorScheme.dark(
        primary: AppColors.primaryLight,
        secondary: AppColors.secondaryLight,
        surface: AppColors.surfaceDark,
        background: AppColors.backgroundDark,
      ),
      scaffoldBackgroundColor: AppColors.backgroundDark,
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.surfaceDark,
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        titleTextStyle: GoogleFonts.amiri(
          fontSize: 24,
          fontWeight: FontWeight.bold,
          color: Colors.white,
        ),
      ),
      textTheme: TextTheme(
        displayLarge: GoogleFonts.amiri(
          fontSize: 32,
          fontWeight: FontWeight.bold,
          color: AppColors.textPrimaryDark,
        ),
        displayMedium: GoogleFonts.amiri(
          fontSize: 28,
          fontWeight: FontWeight.bold,
          color: AppColors.textPrimaryDark,
        ),
        headlineLarge: GoogleFonts.amiri(
          fontSize: 24,
          fontWeight: FontWeight.w600,
          color: AppColors.textPrimaryDark,
        ),
        headlineMedium: GoogleFonts.amiri(
          fontSize: 20,
          fontWeight: FontWeight.w600,
          color: AppColors.textPrimaryDark,
        ),
        bodyLarge: GoogleFonts.cairo(
          fontSize: 16,
          color: AppColors.textPrimaryDark,
        ),
        bodyMedium: GoogleFonts.cairo(
          fontSize: 14,
          color: AppColors.textSecondaryDark,
        ),
        labelLarge: GoogleFonts.cairo(
          fontSize: 14,
          fontWeight: FontWeight.w600,
          color: Colors.white,
        ),
      ),
      cardTheme: CardTheme(
        elevation: 4,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        color: AppColors.surfaceDark,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primaryLight,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: AppColors.secondaryLight,
        foregroundColor: Colors.black,
      ),
      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        backgroundColor: AppColors.surfaceDark,
        selectedItemColor: AppColors.primaryLight,
        unselectedItemColor: AppColors.textSecondaryDark,
        type: BottomNavigationBarType.fixed,
        elevation: 8,
      ),
    );
  }

  // Ramadan Theme
  static ThemeData get ramadanTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: ColorScheme.dark(
        primary: AppColors.ramadanPrimary,
        secondary: AppColors.ramadanSecondary,
        surface: const Color(0xFF2D1F3D),
        background: AppColors.ramadanBackground,
      ),
      scaffoldBackgroundColor: AppColors.ramadanBackground,
      appBarTheme: AppBarTheme(
        backgroundColor: const Color(0xFF2D1F3D),
        foregroundColor: AppColors.ramadanSecondary,
        elevation: 0,
        centerTitle: true,
        titleTextStyle: GoogleFonts.amiri(
          fontSize: 24,
          fontWeight: FontWeight.bold,
          color: AppColors.ramadanSecondary,
        ),
      ),
      textTheme: TextTheme(
        displayLarge: GoogleFonts.amiri(
          fontSize: 32,
          fontWeight: FontWeight.bold,
          color: AppColors.ramadanSecondary,
        ),
        displayMedium: GoogleFonts.amiri(
          fontSize: 28,
          fontWeight: FontWeight.bold,
          color: Colors.white,
        ),
        headlineLarge: GoogleFonts.amiri(
          fontSize: 24,
          fontWeight: FontWeight.w600,
          color: Colors.white,
        ),
        headlineMedium: GoogleFonts.amiri(
          fontSize: 20,
          fontWeight: FontWeight.w600,
          color: Colors.white,
        ),
        bodyLarge: GoogleFonts.cairo(
          fontSize: 16,
          color: Colors.white,
        ),
        bodyMedium: GoogleFonts.cairo(
          fontSize: 14,
          color: Colors.white70,
        ),
        labelLarge: GoogleFonts.cairo(
          fontSize: 14,
          fontWeight: FontWeight.w600,
          color: Colors.black,
        ),
      ),
      cardTheme: CardTheme(
        elevation: 8,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        color: const Color(0xFF1A3A54), // Darker twilight blue
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.ramadanLantern,
          foregroundColor: Colors.black,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: AppColors.ramadanLantern,
        foregroundColor: Colors.black,
      ),
      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        backgroundColor: const Color(0xFF0D1B2A),
        selectedItemColor: AppColors.ramadanLantern,
        unselectedItemColor: Colors.white54,
        type: BottomNavigationBarType.fixed,
        elevation: 8,
      ),
    );
  }
}
