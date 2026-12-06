import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../config/app_theme.dart';
import '../providers/auth_provider.dart';
import '../providers/favorite_provider.dart';
import '../providers/settings_provider.dart';
import '../routes.dart';
import '../widgets/app_drawer.dart';
import '../widgets/user_avatar.dart';

/// Profil & Pengaturan (/profile) - Job 9, 10, 12.
///
/// Isi: kartu profil coral, ringkasan statistik, menu (Kelola Akun,
/// Kos yang Saya Simpan, Booking Kos, Tema Terang/Gelap, Keluar).
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  Future<void> _kelolaAkun(BuildContext context) async {
    final AuthProvider auth = context.read<AuthProvider>();
    final bool? tersimpan = await Navigator.of(context)
        .pushNamed<bool>(AppRoutes.editProfile, arguments: auth.profil);
    if (tersimpan == true && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Profil berhasil diperbarui')),
      );
    }
  }

  Future<void> _keluar(BuildContext context) async {
    final bool? yakin = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) => AlertDialog(
        title: const Text('Keluar dari akun?'),
        content: const Text(
          'Kamu perlu masuk kembali untuk melihat favorit dan mengelola kos.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Keluar'),
          ),
        ],
      ),
    );

    if (yakin != true || !context.mounted) return;

    await context.read<AuthProvider>().logout();
    if (!context.mounted) return;

    Navigator.of(
      context,
    ).pushNamedAndRemoveUntil(AppRoutes.login, (Route<dynamic> route) => false);
  }

  @override
  Widget build(BuildContext context) {
    final AuthProvider auth = context.watch<AuthProvider>();
    final SettingsProvider settings = context.watch<SettingsProvider>();
    final int jumlahSimpanan = context.watch<FavoriteProvider>().jumlah;

    return Scaffold(
      drawer: const AppDrawer(),
      appBar: AppBar(title: const Text('Profil & Pengaturan')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
          children: [
            // Kartu profil coral.
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppColors.secondary,
                borderRadius: BorderRadius.circular(AppTheme.radiusLarge),
                boxShadow: AppTheme.softShadow,
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      const UserAvatar(size: 64),
                      const SizedBox(width: 14),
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
                              style: Theme.of(context).textTheme.titleMedium
                                  ?.copyWith(
                                    color: AppColors.onPrimary,
                                    fontWeight: FontWeight.w700,
                                  ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              auth.profil?.email ?? '-',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.bodySmall
                                  ?.copyWith(color: AppColors.accent),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      _Statistik(
                        label: 'Kos disimpan',
                        nilai: '$jumlahSimpanan',
                      ),
                      const SizedBox(width: 10),
                      _Statistik(
                        label: 'Kampus',
                        nilai: auth.profil?.kampus.isNotEmpty == true
                            ? 'Aktif'
                            : '-',
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            const _JudulMenu('Akun'),
            _MenuTile(
              icon: Icons.manage_accounts_rounded,
              label: 'Kelola Akun',
              subtitle: 'Ubah nama dan kampus',
              onTap: () => _kelolaAkun(context),
            ),
            const _JudulMenu('Aktivitas'),
            _MenuTile(
              icon: Icons.bookmark_rounded,
              label: 'Kos yang Saya Simpan',
              subtitle: 'Lihat dan kelola kos yang kamu simpan',
              onTap: () => Navigator.of(context).pushNamed(AppRoutes.favorites),
            ),
            _MenuTile(
              icon: Icons.event_available_rounded,
              label: 'Booking Kos',
              subtitle: 'Kelola pemesanan kosmu (tambah, ubah, hapus)',
              onTap: () => Navigator.of(context).pushNamed(AppRoutes.booking),
            ),

            const _JudulMenu('Pengaturan'),
            // Job 10: tema disimpan di SharedPreferences.
            _MenuTile(
              icon: settings.temaGelap
                  ? Icons.dark_mode_rounded
                  : Icons.light_mode_rounded,
              label: settings.temaGelap ? 'Tema Gelap' : 'Tema Terang',
              subtitle: 'Ketuk untuk berganti tema',
              trailing: Switch(
                value: settings.temaGelap,
                activeThumbColor: AppColors.secondary,
                onChanged: (bool nilai) => settings.ubahTema(nilai),
              ),
              onTap: settings.toggleTema,
            ),
            // Ganti lokasi patokan (disimpan di SharedPreferences).
            _MenuTile(
              icon: Icons.edit_location_alt_rounded,
              label: 'Ganti Lokasi',
              subtitle: settings.lokasiKampus.nama,
              onTap: () async {
                final bool? berubah = await Navigator.of(context)
                    .pushNamed<bool>(AppRoutes.gantiLokasi);
                if (berubah == true && context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Lokasi beranda diperbarui')),
                  );
                }
              },
            ),
            _MenuTile(
              icon: Icons.info_outline_rounded,
              label: 'Tentang Aplikasi',
              subtitle: 'KosFinder 1.0 • Proyek Akhir TIN6145',
              onTap: () => _tentang(context),
            ),

            const SizedBox(height: 16),
            _MenuTile(
              icon: Icons.logout_rounded,
              label: 'Keluar',
              subtitle: 'Logout dari akun ini',
              warna: AppColors.error,
              onTap: () => _keluar(context),
            ),
          ],
        ),
      ),
    );
  }

  void _tentang(BuildContext context) {
    showAboutDialog(
      context: context,
      applicationName: 'KosFinder',
      applicationVersion: '1.0.0',
      applicationIcon: const Icon(
        Icons.home_rounded,
        color: AppColors.secondary,
      ),
      children: const [
        Text(
          'Aplikasi pencarian kos sekitar kampus. Data kos disimpan di '
          'Cloud Firestore, pencarian alamat memakai Nominatim (OpenStreetMap).',
        ),
      ],
    );
  }
}

/// Kotak statistik putih transparan di dalam kartu profil.
class _Statistik extends StatelessWidget {
  const _Statistik({required this.label, required this.nilai});

  final String label;
  final String nilai;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: AppColors.onPrimary.withValues(alpha: 0.18),
          borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              nilai,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                color: AppColors.onPrimary,
                fontWeight: FontWeight.w700,
              ),
            ),
            Text(
              label,
              style: Theme.of(context).textTheme.labelSmall
                  ?.copyWith(color: AppColors.accent),
            ),
          ],
        ),
      ),
    );
  }
}

class _JudulMenu extends StatelessWidget {
  const _JudulMenu(this.teks);

  final String teks;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 8, 4, 8),
      child: Text(
        teks,
        style: Theme.of(context).textTheme.labelMedium?.copyWith(
          color: AppColors.textSecondary,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _MenuTile extends StatelessWidget {
  const _MenuTile({
    required this.icon,
    required this.label,
    required this.onTap,
    this.subtitle,
    this.trailing,
    this.warna,
  });

  final IconData icon;
  final String label;
  final String? subtitle;
  final VoidCallback onTap;
  final Widget? trailing;
  final Color? warna;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTheme.radiusLarge),
        ),
        leading: Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: (warna ?? AppColors.secondary).withValues(alpha: 0.12),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: warna ?? AppColors.secondary, size: 21),
        ),
        title: Text(
          label,
          style: Theme.of(context).textTheme.titleSmall
              ?.copyWith(color: warna, fontWeight: FontWeight.w600),
        ),
        subtitle: subtitle == null
            ? null
            : Text(
                subtitle!,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodySmall
                    ?.copyWith(color: AppColors.textSecondary),
              ),
        trailing:
            trailing ??
            const Icon(
              Icons.chevron_right_rounded,
              color: AppColors.textSecondary,
            ),
        onTap: onTap,
      ),
    );
  }
}
