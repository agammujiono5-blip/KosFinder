import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'app_colors.dart';

export 'app_colors.dart';

/// Tema terpusat: satu sumber kebenaran untuk tampilan terang & gelap.
///
/// Semua warna berasal dari [AppColors]. Layar cukup memakai
/// `Theme.of(context)` atau `AppColors.*`; jangan menulis warna mentah.
class AppTheme {
  AppTheme._();

  /// Radius besar yang dipakai berulang (kartu, field, sheet).
  static const double radiusLarge = 24;
  static const double radiusMedium = 16;
  static const double radiusSmall = 12;

  /// Bayangan tipis agar kartu terlihat "melayang" tanpa berat.
  /// Warnanya indigo dengan opasitas rendah, bukan hitam pekat.
  static List<BoxShadow> get softShadow => [
    BoxShadow(
      color: AppColors.secondary.withValues(alpha: 0.10),
      blurRadius: 20,
      offset: const Offset(0, 10),
    ),
  ];

  /// Gradasi utama untuk tombol/ikon menonjol: navy → indigo.
  static const LinearGradient primaryGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: <Color>[AppColors.primary, AppColors.secondary],
  );

  /// Gradasi lembut untuk latar kartu: krem → putih.
  static const LinearGradient surfaceGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: <Color>[AppColors.background, AppColors.surface],
  );

  /// Tema terang (default).
  static ThemeData get light {
    final ColorScheme scheme =
        ColorScheme.fromSeed(
          seedColor: AppColors.primary,
          brightness: Brightness.light,
        ).copyWith(
          primary: AppColors.primary,
          onPrimary: AppColors.onPrimary,
          primaryContainer: AppColors.accentSoft,
          onPrimaryContainer: AppColors.primary,
          secondary: AppColors.secondary,
          onSecondary: AppColors.onPrimary,
          secondaryContainer: AppColors.accentSoft,
          onSecondaryContainer: AppColors.primary,
          tertiary: AppColors.accent,
          onTertiary: AppColors.primary,
          surface: AppColors.surface,
          onSurface: AppColors.textPrimary,
          surfaceContainerHighest: AppColors.surfaceAlt,
          onSurfaceVariant: AppColors.textSecondary,
          error: AppColors.error,
          onError: AppColors.onPrimary,
          outline: AppColors.border,
          outlineVariant: AppColors.accent,
        );

    return _base(
      scheme,
      scaffold: AppColors.background,
      surface: AppColors.surface,
      fieldFill: AppColors.surface,
      muted: AppColors.textSecondary,
    );
  }

  /// Tema gelap, dipilih pengguna dari halaman Profil.
  static ThemeData get dark {
    final ColorScheme scheme =
        ColorScheme.fromSeed(
          seedColor: AppColors.primary,
          brightness: Brightness.dark,
        ).copyWith(
          primary: AppColors.accent,
          onPrimary: AppColors.primary,
          primaryContainer: AppColors.darkSurfaceAlt,
          onPrimaryContainer: AppColors.darkText,
          secondary: AppColors.secondary,
          onSecondary: AppColors.onPrimary,
          secondaryContainer: AppColors.darkSurfaceAlt,
          onSecondaryContainer: AppColors.darkText,
          tertiary: AppColors.accent,
          onTertiary: AppColors.primary,
          surface: AppColors.darkSurface,
          onSurface: AppColors.darkText,
          surfaceContainerHighest: AppColors.darkSurfaceAlt,
          onSurfaceVariant: AppColors.darkTextSecondary,
          error: const Color(0xFFFFB4AB),
          onError: const Color(0xFF690005),
          outline: AppColors.darkBorder,
          outlineVariant: AppColors.darkSurfaceAlt,
        );

    return _base(
      scheme,
      scaffold: AppColors.darkBackground,
      surface: AppColors.darkSurface,
      fieldFill: AppColors.darkSurfaceAlt,
      muted: AppColors.darkTextSecondary,
    );
  }

  /// Bagian tema yang sama untuk terang & gelap.
  static ThemeData _base(
    ColorScheme scheme, {
    required Color scaffold,
    required Color surface,
    required Color fieldFill,
    required Color muted,
  }) {
    final bool isDark = scheme.brightness == Brightness.dark;
    final TextTheme textTheme = GoogleFonts.poppinsTextTheme().apply(
      bodyColor: scheme.onSurface,
      displayColor: scheme.onSurface,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: scaffold,
      canvasColor: scaffold,
      textTheme: textTheme,
      splashFactory: InkSparkle.splashFactory,
      appBarTheme: AppBarTheme(
        backgroundColor: scaffold,
        surfaceTintColor: Colors.transparent,
        foregroundColor: scheme.onSurface,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: textTheme.titleLarge?.copyWith(
          color: scheme.onSurface,
          fontWeight: FontWeight.w600,
        ),
        iconTheme: IconThemeData(color: scheme.onSurface),
      ),
      cardTheme: CardThemeData(
        color: surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusLarge),
          side: BorderSide(color: scheme.outline.withValues(alpha: 0.7)),
        ),
      ),
      dividerTheme: DividerThemeData(
        color: scheme.outline.withValues(alpha: 0.7),
        thickness: 1,
      ),
      // Tombol utama: gradasi navy → indigo, sudut membulat (bukan pill).
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: AppColors.onPrimary,
          disabledBackgroundColor: AppColors.primary.withValues(alpha: 0.38),
          disabledForegroundColor: AppColors.onPrimary.withValues(alpha: 0.8),
          elevation: 0,
          shadowColor: AppColors.secondary.withValues(alpha: 0.35),
          minimumSize: const Size.fromHeight(52),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radiusSmall),
          ),
          textStyle: textTheme.labelLarge?.copyWith(
            color: AppColors.onPrimary,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.primary,
          minimumSize: const Size.fromHeight(52),
          side: const BorderSide(color: AppColors.secondary, width: 1.4),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radiusSmall),
          ),
          textStyle: textTheme.labelLarge?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.secondary,
          textStyle: textTheme.labelLarge?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: isDark ? AppColors.darkSurfaceAlt : AppColors.surface,
        selectedColor: AppColors.primary,
        disabledColor: fieldFill,
        labelStyle: textTheme.labelMedium!.copyWith(color: scheme.onSurface),
        secondaryLabelStyle: textTheme.labelMedium!.copyWith(
          color: AppColors.onPrimary,
          fontWeight: FontWeight.w600,
        ),
        side: BorderSide(color: scheme.outline),
        shape: const StadiumBorder(),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      ),
      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith((Set<WidgetState> states) {
          if (states.contains(WidgetState.selected)) {
            return AppColors.secondary;
          }
          return Colors.transparent;
        }),
        checkColor: const WidgetStatePropertyAll(AppColors.onPrimary),
        side: BorderSide(color: scheme.outlineVariant, width: 1.5),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
      ),
      // Field: putih, radius 12, garis lavender saat diam, indigo saat fokus.
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: fieldFill,
        hintStyle: textTheme.bodyMedium?.copyWith(color: muted),
        labelStyle: textTheme.bodyMedium?.copyWith(color: muted),
        prefixIconColor: AppColors.secondary,
        suffixIconColor: muted,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 20,
          vertical: 18,
        ),
        border: _inputBorder(scheme.outline),
        enabledBorder: _inputBorder(scheme.outline),
        focusedBorder: _inputBorder(AppColors.secondary, width: 1.5),
        errorBorder: _inputBorder(scheme.error),
        focusedErrorBorder: _inputBorder(scheme.error, width: 1.5),
        disabledBorder: _inputBorder(scheme.outline.withValues(alpha: 0.5)),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.primary,
        contentTextStyle: textTheme.bodyMedium?.copyWith(
          color: AppColors.onPrimary,
        ),
        actionTextColor: AppColors.accent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusSmall),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(radiusLarge),
          ),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusLarge),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: AppColors.primary,
        indicatorColor: AppColors.accent.withValues(alpha: 0.28),
        labelTextStyle: WidgetStatePropertyAll(
          textTheme.labelSmall?.copyWith(color: AppColors.onPrimary),
        ),
        iconTheme: const WidgetStatePropertyAll(
          IconThemeData(color: AppColors.onPrimary),
        ),
      ),
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: AppColors.primary,
        selectedItemColor: AppColors.accent,
        unselectedItemColor: Color(0xFFB9BDD6),
        type: BottomNavigationBarType.fixed,
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: AppColors.secondary,
      ),
      sliderTheme: SliderThemeData(
        activeTrackColor: AppColors.secondary,
        thumbColor: AppColors.primary,
        inactiveTrackColor: AppColors.accentSoft,
        overlayColor: AppColors.secondary.withValues(alpha: 0.12),
        valueIndicatorColor: AppColors.primary,
        valueIndicatorTextStyle: textTheme.labelMedium?.copyWith(
          color: AppColors.onPrimary,
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: AppColors.secondary,
        foregroundColor: AppColors.onPrimary,
        elevation: 2,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusMedium),
        ),
      ),
      listTileTheme: ListTileThemeData(
        iconColor: AppColors.secondary,
        textColor: scheme.onSurface,
      ),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
          color: AppColors.primary,
          borderRadius: BorderRadius.circular(8),
        ),
        textStyle: textTheme.bodySmall?.copyWith(color: AppColors.onPrimary),
      ),
    );
  }

  static OutlineInputBorder _inputBorder(Color color, {double width = 1.2}) {
    return OutlineInputBorder(
      borderRadius: BorderRadius.circular(radiusSmall),
      borderSide: BorderSide(color: color, width: width),
    );
  }
}
