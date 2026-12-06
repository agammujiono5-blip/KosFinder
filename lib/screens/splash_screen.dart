import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../config/app_config.dart';
import '../config/app_theme.dart';
import '../providers/auth_provider.dart';
import '../providers/settings_provider.dart';
import '../routes.dart';
import '../widgets/brand_logo.dart';

/// Layar pertama: latar coral, logo, nama aplikasi, lalu pindah otomatis.
///
/// Splash hanya menampilkan merek selama kurang lebih 1,8 detik; setelah itu
/// pengguna diarahkan ke onboarding. Penundaan memakai [Timer] agar bisa
/// dibatalkan di `dispose()`.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  Timer? _penunda;

  @override
  void initState() {
    super.initState();
    // Timer dibatalkan saat widget dilepas: tanpa ini, timer bisa tetap
    // berjalan setelah splash hilang (mis. saat uji widget).
    _penunda = Timer(const Duration(milliseconds: 1800), _lanjut);
  }

  @override
  void dispose() {
    _penunda?.cancel();
    super.dispose();
  }

  void _lanjut() {
    // Cek mounted: pengguna bisa menutup aplikasi saat splash tampil.
    if (!mounted) return;

    // Alur masuk:
    // 1. Sudah login (sesi Firebase masih ada)      -> Beranda
    // 2. Onboarding sudah pernah dilihat           -> Login
    // 3. Belum pernah onboarding                    -> Onboarding
    // Deep link tetap dijalankan oleh DeepLinkHandler di main.dart.
    final bool sudahLogin = context.read<AuthProvider>().sudahLogin;
    final bool onboardingSelesai = context
        .read<SettingsProvider>()
        .onboardingSelesai;

    final String tujuan = sudahLogin
        ? AppRoutes.home
        : onboardingSelesai
        ? AppRoutes.login
        : AppRoutes.onboarding;

    Navigator.of(context).pushReplacementNamed(tujuan);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.secondary,
      body: SafeArea(
        child: Stack(
          children: [
            // Ornamen lingkaran transparan agar latar tidak terasa kosong.
            Positioned(
              top: -80,
              right: -60,
              child: _Ornamen(size: 240, opacity: 0.12),
            ),
            Positioned(
              bottom: -120,
              left: -90,
              child: _Ornamen(size: 300, opacity: 0.16),
            ),
            Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const BrandLogo(size: 118, foreground: AppColors.onPrimary),
                  const SizedBox(height: 28),
                  Text(
                    AppConfig.appName,
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                      color: AppColors.surface,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.4,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    AppConfig.tagline,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: AppColors.surface.withValues(alpha: 0.9),
                    ),
                  ),
                ],
              ),
            ),
            Align(
              alignment: Alignment.bottomCenter,
              child: Padding(
                padding: const EdgeInsets.only(bottom: 32),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const SizedBox(
                      width: 24,
                      height: 24,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.4,
                        color: AppColors.surface,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Menyiapkan kos sekitar kampus...',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppColors.surface.withValues(alpha: 0.85),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Lingkaran dekoratif pada latar splash.
class _Ornamen extends StatelessWidget {
  const _Ornamen({required this.size, required this.opacity});

  final double size;
  final double opacity;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: AppColors.surface.withValues(alpha: opacity),
      ),
    );
  }
}
