import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../config/app_theme.dart';
import '../providers/auth_provider.dart';
import '../providers/booking_provider.dart';
import '../providers/favorite_provider.dart';
import '../routes.dart';
import '../screens/home_screen.dart' show HomeScreenArgs;
import '../widgets/brand_logo.dart';
import '../widgets/user_avatar.dart';

/// Drawer navigasi cepat ke halaman utama (Job 8).
///
/// Isi: profil singkat + pintasan Beranda, Kos yang Saya Simpan, Booking Kos,
/// Profil. Gunakan `Navigator.pushReplacementNamed` untuk halaman
/// yang sudah terbuka agar tumpukan halaman tidak menumpuk.
class AppDrawer extends StatelessWidget {
  const AppDrawer({super.key});

  @override
  Widget build(BuildContext context) {
    final AuthProvider auth = context.watch<AuthProvider>();
    final int jumlahFavorit = context.watch<FavoriteProvider>().jumlah;
    final int jumlahBooking = context.watch<BookingProvider>().jumlah;

    return Drawer(
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Kepala drawer coral dengan profil.
            Container(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
              decoration: const BoxDecoration(
                color: AppColors.secondary,
                borderRadius: BorderRadius.vertical(
                  bottom: Radius.circular(AppTheme.radiusLarge),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const BrandLogo(size: 44),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      const UserAvatar(size: 48),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              auth.profil?.nama.isNotEmpty == true
                                  ? auth.profil!.nama
                                  : 'Pengguna KosFinder',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.titleSmall
                                  ?.copyWith(
                                    color: AppColors.onPrimary,
                                    fontWeight: FontWeight.w600,
                                  ),
                            ),
                            Text(
                              auth.profil?.email ?? '',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.bodySmall
                                  ?.copyWith(
                                    color: AppColors.onPrimary.withValues(
                                      alpha: 0.85,
                                    ),
                                  ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(vertical: 12),
                children: [
                  _DrawerItem(
                    icon: Icons.home_rounded,
                    label: 'Beranda',
                    onTap: () => _ke(context, AppRoutes.home),
                  ),
                  _DrawerItem(
                    icon: Icons.bookmark_rounded,
                    label: 'Kos yang Saya Simpan',
                    badge: jumlahFavorit,
                    onTap: () => _ke(context, AppRoutes.favorites),
                  ),
                  _DrawerItem(
                    icon: Icons.event_available_rounded,
                    label: 'Booking Kos',
                    badge: jumlahBooking,
                    onTap: () => _ke(context, AppRoutes.booking),
                  ),
                  _DrawerItem(
                    icon: Icons.person_rounded,
                    label: 'Profil & Pengaturan',
                    onTap: () => _ke(context, AppRoutes.profile),
                  ),
                  const Divider(indent: 20, endIndent: 20),
                  // "Cari Kos": buka Beranda dalam mode pencarian — kolom cari
                  // langsung fokus dan chip kategori (Putra/Putri/Campur)
                  // tersedia di bawahnya.
                  _DrawerItem(
                    icon: Icons.search_rounded,
                    label: 'Cari Kos',
                    onTap: () {
                      Navigator.of(context).pop();
                      Navigator.of(context).pushNamed(
                        AppRoutes.home,
                        arguments: const HomeScreenArgs(mulaiCari: true),
                      );
                    },
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(20),
              child: Text(
                'KosFinder 1.0 • Proyek Akhir TIN6145',
                style: Theme.of(context).textTheme.labelSmall
                    ?.copyWith(color: AppColors.textSecondary),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Tutup drawer dulu, lalu pindah halaman.
  void _ke(BuildContext context, String route) {
    Navigator.of(context).pop();
    final String? sekarang = ModalRoute.of(context)?.settings.name;
    if (sekarang == route) return;

    if (route == AppRoutes.home) {
      Navigator.of(context).pushNamedAndRemoveUntil(route, (_) => false);
    } else {
      Navigator.of(context).pushNamed(route);
    }
  }
}

/// Baris menu di dalam drawer.
class _DrawerItem extends StatelessWidget {
  const _DrawerItem({
    required this.icon,
    required this.label,
    required this.onTap,
    this.badge = 0,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final int badge;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon, color: AppColors.secondary),
      title: Text(label),
      trailing: badge > 0
          ? Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: AppColors.accentSoft,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                '$badge',
                style: Theme.of(context).textTheme.labelSmall
                    ?.copyWith(color: AppColors.primary),
              ),
            )
          : null,
      onTap: onTap,
    );
  }
}
