import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../config/app_config.dart';
import '../config/app_theme.dart';
import '../providers/settings_provider.dart';
import '../routes.dart';
import '../widgets/brand_logo.dart';

/// Satu halaman onboarding: ikon besar, judul, dan penjelasan singkat.
class OnboardingItem {
  const OnboardingItem({
    required this.icon,
    required this.title,
    required this.description,
    required this.warna,
  });

  final IconData icon;
  final String title;
  final String description;
  final Color warna;
}

/// Onboarding tiga halaman dengan tombol Lewati dan Mulai.
///
/// Memakai PageView + indikator titik. Ilustrasi berasal dari ikon Material
/// (bukan aset merek pihak lain).
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _pageController = PageController();
  int _index = 0;

  static const List<OnboardingItem> _items = [
    OnboardingItem(
      icon: Icons.travel_explore_rounded,
      title: 'Temukan kos dekat kampus dengan mudah',
      description: 'Lihat daftar kos di sekitar UNY lengkap dengan harga dan fasilitasnya.',
      warna: AppColors.secondary,
    ),
    OnboardingItem(
      icon: Icons.tune_rounded,
      title: 'Saring sesuai budget dan fasilitas',
      description: 'Atur rentang harga, pilih WiFi, AC, kamar mandi dalam, parkir, atau dapur.',
      warna: AppColors.primary,
    ),
    OnboardingItem(
      icon: Icons.favorite_rounded,
      title: 'Simpan favorit dan buka lokasinya',
      description: 'Tandai kos pilihanmu, lalu buka peta atau bagikan ke teman dengan satu ketukan.',
      warna: AppColors.primary,
    ),
  ];

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _selesai() {
    // Tandai onboarding selesai di SharedPreferences (Job 10).
    context.read<SettingsProvider>().tandaiOnboardingSelesai();

    // pushReplacement: onboarding tidak perlu dibuka lagi lewat tombol back.
    Navigator.of(context).pushReplacementNamed(AppRoutes.login);
  }

  void _berikutnya() {
    if (_index == _items.length - 1) {
      _selesai();
      return;
    }
    _pageController.nextPage(
      duration: const Duration(milliseconds: 320),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool diHalamanTerakhir = _index == _items.length - 1;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            // Bar atas: logo kecil + tombol Lewati.
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 12, 16, 0),
              child: Row(
                children: [
                  const BrandLogo(size: 40),
                  const SizedBox(width: 10),
                  Text(
                    AppConfig.appName,
                    style: Theme.of(context).textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  const Spacer(),
                  TextButton(onPressed: _selesai, child: const Text('Lewati')),
                ],
              ),
            ),

            // Expanded memberi PageView ruang sisa tanpa overflow.
            Expanded(
              child: PageView.builder(
                controller: _pageController,
                itemCount: _items.length,
                onPageChanged: (int index) => setState(() => _index = index),
                itemBuilder: (context, index) {
                  final OnboardingItem item = _items[index];
                  return _OnboardingSlide(item: item);
                },
              ),
            ),

            Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
              child: Column(
                children: [
                  // Indikator titik halaman aktif.
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List<Widget>.generate(_items.length, (int i) {
                      final bool aktif = i == _index;
                      return AnimatedContainer(
                        duration: const Duration(milliseconds: 220),
                        margin: const EdgeInsets.symmetric(horizontal: 4),
                        width: aktif ? 26 : 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: aktif ? AppColors.secondary : AppColors.accent,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      );
                    }),
                  ),
                  const SizedBox(height: 20),
                  ElevatedButton(
                    onPressed: _berikutnya,
                    child: Text(diHalamanTerakhir ? 'Mulai' : 'Lanjut'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Isi satu slide onboarding.
class _OnboardingSlide extends StatelessWidget {
  const _OnboardingSlide({required this.item});

  final OnboardingItem item;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      child: Column(
        children: [
          const SizedBox(height: 24),

          // Lingkaran besar sebagai "ilustrasi" onboarding.
          Container(
            width: 240,
            height: 240,
            decoration: BoxDecoration(
              color: item.warna.withValues(alpha: 0.10),
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Container(
                width: 150,
                height: 150,
                decoration: BoxDecoration(
                  color: item.warna,
                  shape: BoxShape.circle,
                  boxShadow: AppTheme.softShadow,
                ),
                child: Icon(item.icon, size: 72, color: AppColors.surface),
              ),
            ),
          ),
          const SizedBox(height: 32),
          Text(
            item.title,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.headlineSmall
                ?.copyWith(fontWeight: FontWeight.w700, height: 1.25),
          ),
          const SizedBox(height: 12),
          Text(
            item.description,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium
                ?.copyWith(color: AppColors.textSecondary, height: 1.5),
          ),
        ],
      ),
    );
  }
}
