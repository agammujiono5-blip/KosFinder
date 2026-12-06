import 'package:flutter/material.dart';

import '../config/app_config.dart';
import '../config/app_theme.dart';

/// Dua gaya latar halaman autentikasi.
enum AuthScaffoldStyle {
  /// Gaya lama: latar coral penuh + kartu putih (dipakai Registrasi).
  kartu,

  /// Gaya minimalis: latar bersih, tanpa kartu/logo besar; judul & form
  /// langsung di atas latar (dipakai Login).
  minimalis,
}

/// Latar halaman autentikasi (login, registrasi).
///
/// [AuthScaffoldStyle.kartu] menampilkan logo dan nama aplikasi di latar
/// coral, lalu kartu putih membulat berisi form. [AuthScaffoldStyle.minimalis]
/// hanya menyediakan latar bergradasi lembut tanpa judul bawaan, sehingga
/// layar bebas menyusun judulnya sendiri.
///
/// Keduanya dibungkus SafeArea + SingleChildScrollView agar aman saat
/// keyboard muncul di layar kecil.
class AuthScaffold extends StatelessWidget {
  const AuthScaffold({
    super.key,
    required this.title,
    required this.subtitle,
    required this.child,
    this.showBackButton = false,
    this.style = AuthScaffoldStyle.kartu,
    this.backgroundColor,
    this.backgroundColorTop,
    this.backgroundColorBottom,
    this.foregroundColor,
  });

  final String title;
  final String subtitle;
  final Widget child;
  final bool showBackButton;
  final AuthScaffoldStyle style;

  /// Warna latar gaya minimalis (mengalahkan gradasi bila diisi).
  final Color? backgroundColor;

  /// Gradasi lembut dari [backgroundColorTop] ke [backgroundColorBottom].
  final Color? backgroundColorTop;
  final Color? backgroundColorBottom;

  /// Warna tombol kembali & teks bawaan pada gaya minimalis.
  final Color? foregroundColor;

  @override
  Widget build(BuildContext context) {
    if (style == AuthScaffoldStyle.minimalis) {
      return _minimalis(context);
    }
    return _kartu(context);
  }

  // ------------------------------------------------------------------
  // Gaya minimalis (Login)
  // ------------------------------------------------------------------
  Widget _minimalis(BuildContext context) {
    final Color gelap = foregroundColor ?? AppColors.textPrimary;
    final Color atas =
        backgroundColor ?? backgroundColorTop ?? AppColors.surface;
    final Color bawah = backgroundColorBottom ?? atas;

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: <Color>[atas, bawah],
          ),
        ),
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              // Lebar form dibatasi di tablet/landscape agar tidak melebar.
              final double lebar = constraints.maxWidth > 520
                  ? 400
                  : constraints.maxWidth;
              return SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 8, 24, 28),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    minHeight: constraints.maxHeight - 36,
                  ),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: BoxConstraints(maxWidth: lebar),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (showBackButton)
                            Align(
                              alignment: Alignment.centerLeft,
                              child: IconButton(
                                tooltip: 'Kembali',
                                padding: EdgeInsets.zero,
                                alignment: Alignment.centerLeft,
                                iconSize: 22,
                                color: gelap.withValues(alpha: 0.75),
                                onPressed: () =>
                                    Navigator.of(context).maybePop(),
                                icon: const Icon(Icons.arrow_back_rounded),
                              ),
                            ),
                          child,
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  // ------------------------------------------------------------------
  // Gaya kartu coral (Registrasi)
  // ------------------------------------------------------------------
  Widget _kartu(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.secondary,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
              child: ConstrainedBox(
                // Minimal setinggi layar agar kartu tetap di tengah.
                constraints: BoxConstraints(
                  minHeight: constraints.maxHeight - 32,
                ),
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (showBackButton)
                        Align(
                          alignment: Alignment.centerLeft,
                          child: IconButton.filledTonal(
                            tooltip: 'Kembali',
                            onPressed: () => Navigator.of(context).maybePop(),
                            icon: const Icon(Icons.arrow_back_rounded),
                          ),
                        )
                      else
                        const SizedBox(height: 8),
                      const SizedBox(height: 12),
                      // Kepala halaman di atas kartu putih.
                      Center(
                        child: Container(
                          padding: const EdgeInsets.all(14),
                          decoration: const BoxDecoration(
                            color: AppColors.surface,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.home_rounded,
                            color: AppColors.secondary,
                            size: 30,
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        AppConfig.appName,
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.headlineSmall
                            ?.copyWith(
                              color: AppColors.surface,
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        AppConfig.tagline,
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: AppColors.surface.withValues(alpha: 0.85),
                        ),
                      ),
                      const SizedBox(height: 20),

                      // Kartu putih berisi form. Padding menyusut di layar
                      // sempit (320 px) agar isi tetap muat.
                      Container(
                        padding: EdgeInsets.all(
                          constraints.maxWidth < 360 ? 16 : 24,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(
                            AppTheme.radiusLarge,
                          ),
                          boxShadow: AppTheme.softShadow,
                        ),
                        child: DefaultTextStyle.merge(
                          // Kartu selalu putih, jadi teks wajib gelap
                          // meskipun aplikasi sedang memakai tema gelap.
                          style: const TextStyle(color: AppColors.textPrimary),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text(
                                title,
                                style: Theme.of(context).textTheme.titleLarge
                                    ?.copyWith(
                                      color: AppColors.textPrimary,
                                      fontWeight: FontWeight.w700,
                                    ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                subtitle,
                                style: Theme.of(context).textTheme.bodySmall
                                    ?.copyWith(color: AppColors.textSecondary),
                              ),
                              const SizedBox(height: 20),
                              child,
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
