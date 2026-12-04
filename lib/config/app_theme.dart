import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Palet warna KosFinder. Semua warna diambil dari sini agar konsisten.
class AppColors {
  AppColors._();

  static const Color coral = Color(0xFFF4585A);
  static const Color coralDark = Color(0xFFD94345);
  static const Color maroon = Color(0xFF9E1B1B);
  static const Color pinkSoft = Color(0xFFFFD3D3);
  static const Color pinkLighter = Color(0xFFFFECEC);
  static const Color white = Color(0xFFFFFFFF);
  static const Color textDark = Color(0xFF231F20);
  static const Color textMuted = Color(0xFF8A7F80);
  static const Color navDark = Color(0xFF221D1D);
  static const Color success = Color(0xFF2E7D5B);
  static const Color danger = Color(0xFFB3261E);

  // Warna untuk mode gelap.
  static const Color darkBackground = Color(0xFF171314);
  static const Color darkSurface = Color(0xFF221D1E);
  static const Color darkSurfaceAlt = Color(0xFF2E2627);
  static const Color darkText = Color(0xFFF6EFEF);
  static const Color darkTextMuted = Color(0xFFC9BBBC);

  // Warna merek untuk tombol login sosial.
  static const Color facebook = Color(0xFF1877F2);
  static const Color xBlack = Color(0xFF111111);
}

/// Tema terpusat: satu sumber kebenaran untuk tampilan terang & gelap.
class AppTheme {
  AppTheme._();

  /// Radius besar yang dipakai berulang (kartu, field, sheet).
  static const double radiusLarge = 24;
  static const double radiusMedium = 16;

  /// Bayangan tipis agar kartu terlihat "melayang" tanpa berat.
  static List<BoxShadow> get softShadow => const [
    BoxShadow(color: Color(0x14000000), blurRadius: 18, offset: Offset(0, 8)),
  ];

  /// Tema terang (default).
  static ThemeData get light {
    final ColorScheme scheme =
        ColorScheme.fromSeed(
          seedColor: AppColors.coral,
          brightness: Brightness.light,
        ).copyWith(
          primary: AppColors.coral,
          onPrimary: AppColors.white,
          secondary: AppColors.maroon,
          onSecondary: AppColors.white,
          surface: AppColors.white,
          onSurface: AppColors.textDark,
          error: AppColors.danger,
          outline: AppColors.pinkSoft,
        );

    return _base(scheme, scaffold: AppColors.white);
  }

  /// Tema gelap, dipilih pengguna dari halaman Profil.
  static ThemeData get dark {
    final ColorScheme scheme =
        ColorScheme.fromSeed(
          seedColor: AppColors.coral,
          brightness: Brightness.dark,
        ).copyWith(
          primary: AppColors.coral,
          onPrimary: AppColors.white,
          secondary: AppColors.pinkSoft,
          onSecondary: AppColors.maroon,
          surface: AppColors.darkSurface,
          onSurface: AppColors.darkText,
          error: const Color(0xFFFFB4AB),
          outline: const Color(0xFF4A3F40),
        );

    return _base(scheme, scaffold: AppColors.darkBackground);
  }

  /// Bagian tema yang sama untuk terang & gelap.
  static ThemeData _base(ColorScheme scheme, {required Color scaffold}) {
    final bool isDark = scheme.brightness == Brightness.dark;
    final TextTheme textTheme = GoogleFonts.poppinsTextTheme().apply(
      bodyColor: scheme.onSurface,
      displayColor: scheme.onSurface,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: scaffold,
      textTheme: textTheme,
      appBarTheme: AppBarTheme(
        backgroundColor: scaffold,
        foregroundColor: scheme.onSurface,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: textTheme.titleLarge?.copyWith(
          fontWeight: FontWeight.w600,
        ),
      ),
      cardTheme: CardThemeData(
        color: isDark ? AppColors.darkSurface : AppColors.white,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusLarge),
        ),
      ),
      dividerTheme: DividerThemeData(
        color: scheme.outline.withValues(alpha: 0.5),
        thickness: 1,
      ),
      // Tombol utama berbentuk pill (sudut penuh).
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.coral,
          foregroundColor: AppColors.white,
          disabledBackgroundColor: AppColors.coral.withValues(alpha: 0.4),
          elevation: 0,
          minimumSize: const Size.fromHeight(52),
          shape: const StadiumBorder(),
          textStyle: textTheme.labelLarge?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.coral,
          minimumSize: const Size.fromHeight(52),
          side: const BorderSide(color: AppColors.coral, width: 1.4),
          shape: const StadiumBorder(),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(foregroundColor: AppColors.coral),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: isDark
            ? AppColors.darkSurfaceAlt
            : AppColors.pinkLighter,
        selectedColor: AppColors.coral,
        labelStyle: textTheme.labelMedium!,
        secondaryLabelStyle: textTheme.labelMedium!.copyWith(
          color: AppColors.white,
          fontWeight: FontWeight.w600,
        ),
        shape: const StadiumBorder(),
        side: BorderSide.none,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      ),
      // Field input pink lembut dengan ikon.
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: isDark ? AppColors.darkSurfaceAlt : AppColors.pinkLighter,
        hintStyle: textTheme.bodyMedium?.copyWith(color: AppColors.textMuted),
        labelStyle: textTheme.bodyMedium?.copyWith(color: AppColors.textMuted),
        prefixIconColor: AppColors.coral,
        suffixIconColor: AppColors.textMuted,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 20,
          vertical: 18,
        ),
        border: _inputBorder(Colors.transparent),
        enabledBorder: _inputBorder(Colors.transparent),
        focusedBorder: _inputBorder(AppColors.coral),
        errorBorder: _inputBorder(AppColors.danger),
        focusedErrorBorder: _inputBorder(AppColors.danger),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.navDark,
        contentTextStyle: textTheme.bodyMedium?.copyWith(color: Colors.white),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusMedium),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: isDark ? AppColors.darkSurface : AppColors.white,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(radiusLarge),
          ),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: isDark ? AppColors.darkSurface : AppColors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusLarge),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: AppColors.navDark,
        indicatorColor: AppColors.coral.withValues(alpha: 0.22),
        labelTextStyle: WidgetStatePropertyAll(
          textTheme.labelSmall?.copyWith(color: Colors.white70),
        ),
        iconTheme: const WidgetStatePropertyAll(
          IconThemeData(color: Colors.white70),
        ),
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: AppColors.coral,
      ),
      sliderTheme: SliderThemeData(
        activeTrackColor: AppColors.coral,
        thumbColor: AppColors.coral,
        inactiveTrackColor: AppColors.pinkSoft,
        overlayColor: AppColors.coral.withValues(alpha: 0.12),
      ),
    );
  }

  static OutlineInputBorder _inputBorder(Color color) {
    return OutlineInputBorder(
      borderRadius: BorderRadius.circular(radiusMedium),
      borderSide: color == Colors.transparent
          ? BorderSide.none
          : BorderSide(color: color, width: 1.6),
    );
  }
}
