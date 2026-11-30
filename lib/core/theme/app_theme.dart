import 'package:flutter/material.dart';

class AppTheme {
  // Brand Colors - Dark
  static const Color darkBackground = Color(0xFF121212); // رمادي فحمي داكن
  static const Color darkSurface = Color(0xFF07261E); // أخضر داكن جداً للبطاقات
  static const Color darkSurfaceElevated = Color(0xFF0D382D);
  static const Color darkCardBorder = Color(0xFF2C4A40);
  static const Color darkTextPrimary = Color(0xFFF5EEDB);
  static const Color darkTextSecondary = Color(0xFF9EABA4);

  // Brand Colors - Light
  static const Color lightBackground = Color(0xFFFDFBF7); // لون كريمي دافئ يحاكي ورق المصحف
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightSurfaceElevated = Color(0xFFF5EFE3);
  static const Color lightCardBorder = Color(0xFFE4D7C2);
  static const Color lightTextPrimary = Color(0xFF1B2620);
  static const Color lightTextSecondary = Color(0xFF6B7870);

  // Islamic Gold Palette
  static const Color quranGold = Color(0xFFC9A24D); // ذهبي هادئ للتمييز والتظليل
  static const Color brightGold = Color(0xFFE0C070);
  static const Color deepGold = Color(0xFFA68032);
  static const Color darkGold = Color(0xFF8C6B28);

  // Primary Deep Emerald
  static const Color deepEmerald = Color(0xFF0D4A3A); // أخضر زمردي داكن للخلفيات والترويسات
  static const Color forestGreen = Color(0xFF0D4A3A);
  static const Color emerald = Color(0xFF135A47);
  static const Color surfaceGreen = Color(0xFF07261E);

  // Tajweed Colors
  static const Color tajweedMad = Color(0xFFE53935); // أحمر - المد
  static const Color tajweedGhunnah = Color(0xFF43A047); // أخضر - الغنة
  static const Color tajweedQalqalah = Color(0xFF1E88E5); // أزرق - القلقلة
  static const Color tajweedIkhfa = Color(0xFFFF9800); // برتقالي - الإخفاء

  // Fallback Fonts for Arabic
  static const List<String> arabicFontFallback = [
    'Amiri Quran',
    'Amiri',
    'Tajawal',
    'Cairo',
    'Scheherazade New',
    'Noto Naskh Arabic',
    'Traditional Arabic',
    'Arial',
  ];

  static const TextStyle quranTextStyle = TextStyle(
    color: brightGold,
    fontSize: 25,
    height: 2.2,
    fontWeight: FontWeight.w600,
    fontFamilyFallback: arabicFontFallback,
  );

  static const TextStyle quranLightTextStyle = TextStyle(
    color: Color(0xFF18221B),
    fontSize: 25,
    height: 2.2,
    fontWeight: FontWeight.w600,
    fontFamilyFallback: arabicFontFallback,
  );

  // Light Theme Configuration
  static ThemeData get lightTheme {
    final base = ThemeData.light(useMaterial3: true);
    return base.copyWith(
      brightness: Brightness.light,
      scaffoldBackgroundColor: lightBackground,
      colorScheme: const ColorScheme.light(
        primary: deepEmerald,
        onPrimary: Colors.white,
        secondary: quranGold,
        onSecondary: Colors.white,
        surface: lightSurface,
        onSurface: lightTextPrimary,
        error: Color(0xFFBA1A1A),
      ),
      appBarTheme: const AppBarTheme(
        centerTitle: true,
        elevation: 0,
        backgroundColor: lightBackground,
        foregroundColor: lightTextPrimary,
        titleTextStyle: TextStyle(
          color: deepEmerald,
          fontSize: 22,
          fontWeight: FontWeight.bold,
          fontFamilyFallback: arabicFontFallback,
        ),
        iconTheme: IconThemeData(color: deepEmerald),
      ),
      cardTheme: CardThemeData(
        color: lightSurface,
        elevation: 2,
        shadowColor: lightCardBorder.withOpacity(0.4),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: lightCardBorder, width: 1.2),
        ),
      ),
      dividerTheme: const DividerThemeData(color: lightCardBorder, thickness: 0.8),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: lightSurface,
        modalBackgroundColor: lightSurface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
      ),
      snackBarTheme: const SnackBarThemeData(
        backgroundColor: deepEmerald,
        contentTextStyle: TextStyle(
          color: Colors.white,
          fontFamilyFallback: arabicFontFallback,
        ),
      ),
    );
  }

  // Dark Theme Configuration
  static ThemeData get darkTheme {
    final base = ThemeData.dark(useMaterial3: true);
    return base.copyWith(
      brightness: Brightness.dark,
      scaffoldBackgroundColor: darkBackground,
      colorScheme: const ColorScheme.dark(
        primary: brightGold,
        onPrimary: deepEmerald,
        secondary: quranGold,
        onSecondary: deepEmerald,
        surface: darkSurface,
        onSurface: darkTextPrimary,
        error: Color(0xFFFFB4AB),
      ),
      appBarTheme: const AppBarTheme(
        centerTitle: true,
        elevation: 0,
        backgroundColor: darkBackground,
        foregroundColor: brightGold,
        titleTextStyle: TextStyle(
          color: brightGold,
          fontSize: 22,
          fontWeight: FontWeight.bold,
          fontFamilyFallback: arabicFontFallback,
        ),
        iconTheme: IconThemeData(color: brightGold),
      ),
      cardTheme: CardThemeData(
        color: darkSurface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: quranGold.withOpacity(0.5), width: 1.0),
        ),
      ),
      dividerTheme: DividerThemeData(color: quranGold.withOpacity(0.3), thickness: 0.8),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: darkSurface,
        modalBackgroundColor: darkSurface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
      ),
      snackBarTheme: const SnackBarThemeData(
        backgroundColor: darkSurfaceElevated,
        contentTextStyle: TextStyle(
          color: brightGold,
          fontFamilyFallback: arabicFontFallback,
        ),
      ),
    );
  }
}
