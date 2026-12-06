import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../config/app_theme.dart';
import '../models/kos.dart';
import '../providers/booking_provider.dart';
import '../providers/favorite_provider.dart';
import '../routes.dart';
import '../services/intent_service.dart';
import '../services/intent_result.dart';
import '../utils/formatters.dart';
import '../widgets/facility_chip.dart';
import '../widgets/kos_card.dart';

/// Detail Kos (/detail) - menerima objek [Kos] lewat route arguments.
///
/// Menampilkan foto besar (Stack: gambar + badge harga + tombol favorit),
/// informasi kos, fasilitas, nomor pemilik, dan tombol Job 7:
/// Telepon, WhatsApp, Buka di Maps, Bagikan.
class DetailScreen extends StatelessWidget {
  const DetailScreen({super.key, required this.kos, this.dariLink = false});

  final Kos kos;

  /// True bila dibuka dari deep link: AppBar tetap ada sebagai halaman
  /// pertama, tetapi diberi label berbeda.
  final bool dariLink;

  /// Tombol intent: jalankan lalu tampilkan SnackBar bila gagal.
  Future<void> _jalankanIntent(
    BuildContext context,
    Future<IntentResult> Function() aksi,
  ) async {
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    final IntentResult hasil = await aksi();

    if (!hasil.berhasil) {
      messenger.showSnackBar(
        SnackBar(content: Text(hasil.pesan), backgroundColor: AppColors.error),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final IntentService intent = IntentService();
    final FavoriteProvider favorit = context.watch<FavoriteProvider>();
    final bool isFavorit = favorit.isFavorit(kos.id);

    return Scaffold(
      appBar: AppBar(
        title: Text(dariLink ? 'Detail dari Link' : 'Detail Kos'),
        actions: [
          // Simpan ke "Kos yang Saya Simpan" (ikon bookmark).
          IconButton(
            tooltip: isFavorit
                ? 'Hapus dari Kos yang Saya Simpan'
                : 'Simpan kos ini',
            onPressed: () => _ubahFavorit(context),
            icon: Icon(
              isFavorit
                  ? Icons.bookmark_rounded
                  : Icons.bookmark_border_rounded,
              color: AppColors.secondary,
            ),
          ),
          if (isFavorit)
            IconButton(
              tooltip: 'Lihat Kos yang Saya Simpan',
              onPressed: () =>
                  Navigator.of(context).pushNamed(AppRoutes.favorites),
              icon: const Icon(Icons.arrow_forward_rounded),
            ),
        ],
      ),
      body: SafeArea(
        // SingleChildScrollView: konten panjang tidak overflow.
        child: SingleChildScrollView(
          padding: const EdgeInsets.only(bottom: 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Job 5: Stack + Padding + Container dalam satu area.
              _FotoHeader(kos: kos),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      kos.nama,
                      style: Theme.of(context).textTheme.headlineSmall
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.accentSoft,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            'Kos ${kos.kategori}',
                            style: Theme.of(context).textTheme.labelSmall
                                ?.copyWith(color: AppColors.primary),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Diperbarui ${Formatters.tanggalRelatif(kos.createdAt)}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.labelSmall
                                ?.copyWith(color: AppColors.textSecondary),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // Harga utama.
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Expanded(
                          child: Text(
                            Formatters.rupiah(kos.harga),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.headlineSmall
                                ?.copyWith(
                                  color: AppColors.secondary,
                                  fontWeight: FontWeight.w700,
                                ),
                          ),
                        ),
                        Text(
                          '/ bulan',
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(color: AppColors.textSecondary),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // Alamat & koordinat.
                    _BarisInfo(
                      icon: Icons.location_on_rounded,
                      judul: 'Alamat',
                      isi: kos.alamat.isEmpty ? '-' : kos.alamat,
                    ),
                    const SizedBox(height: 12),
                    _BarisInfo(
                      icon: Icons.phone_rounded,
                      judul: 'Nomor HP pemilik',
                      isi: kos.telepon.trim().isEmpty
                          ? 'Belum tersedia'
                          : kos.telepon,
                    ),
                    const SizedBox(height: 12),
                    _BarisInfo(
                      icon: Icons.my_location_rounded,
                      judul: 'Koordinat (geocoding)',
                      isi:
                          '${kos.lat.toStringAsFixed(6)}, ${kos.lng.toStringAsFixed(6)}',
                    ),
                    const SizedBox(height: 20),

                    if (kos.fasilitas.isNotEmpty) ...[
                      Text(
                        'Fasilitas',
                        style: Theme.of(context).textTheme.titleSmall
                            ?.copyWith(fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 10),
                      // Wrap: chip fasilitas bebas overflow.
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: kos.fasilitas
                            .map(
                              (String f) =>
                                  FacilityChip(label: f, compact: true),
                            )
                            .toList(),
                      ),
                      const SizedBox(height: 24),
                    ],

                    // Booking kos langsung dari halaman detail.
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.secondary,
                          foregroundColor: AppColors.onPrimary,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                        ),
                        onPressed: () => _bookingKos(context),
                        icon: const Icon(Icons.event_available_rounded),
                        label: const Text('Booking Kos Ini'),
                      ),
                    ),
                    const SizedBox(height: 24),

                    // Job 7: tiga tombol intent keluar.
                    Text(
                      'Buka & Bagikan',
                      style: Theme.of(context).textTheme.titleSmall
                          ?.copyWith(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 10),
                    _TombolIntent(
                      icon: Icons.call_rounded,
                      label: 'Telepon',
                      onTap: () => _jalankanIntent(
                        context,
                        () => intent.bukaTelepon(kos),
                      ),
                    ),
                    const SizedBox(height: 10),
                    _TombolIntent(
                      icon: Icons.chat_rounded,
                      label: 'WhatsApp',
                      onTap: () => _jalankanIntent(
                        context,
                        () => intent.bukaWhatsApp(kos),
                      ),
                    ),
                    const SizedBox(height: 10),
                    _TombolIntent(
                      icon: Icons.map_rounded,
                      label: 'Buka di Maps',
                      onTap: () => _jalankanIntent(
                        context,
                        () => intent.bukaLokasi(kos),
                      ),
                    ),
                    const SizedBox(height: 10),
                    // Share membutuhkan posisi tombol (untuk iPad).
                    Builder(
                      builder: (BuildContext buttonContext) {
                        return _TombolIntent(
                          icon: Icons.share_rounded,
                          label: 'Bagikan',
                          onTap: () {
                            final RenderBox? box =
                                buttonContext.findRenderObject() as RenderBox?;
                            final Rect? asal = box == null
                                ? null
                                : box.localToGlobal(Offset.zero) & box.size;
                            _jalankanIntent(
                              context,
                              () => intent.bagikan(kos, asalTombol: asal),
                            );
                          },
                        );
                      },
                    ),
                    const SizedBox(height: 20),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.accentSoft,
                        borderRadius: BorderRadius.circular(
                          AppTheme.radiusMedium,
                        ),
                      ),
                      child: Text(
                        'URI intent:\n'
                        'tel:${kos.teleponBersih.isEmpty ? '-' : kos.teleponBersih}\n'
                        'https://wa.me/${kos.teleponBersih.isEmpty ? '-' : kos.nomorWhatsApp}\n'
                        'geo:${kos.lat.toStringAsFixed(6)},'
                        '${kos.lng.toStringAsFixed(6)}?q=${kos.nama}',
                        style: Theme.of(context).textTheme.bodySmall
                            ?.copyWith(color: AppColors.textSecondary),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Buka form booking untuk kos ini. Booking disimpan ke akun pengguna,
  /// jadi tanpa login pengguna diminta masuk dulu.
  void _bookingKos(BuildContext context) {
    final bool siap = context.read<BookingProvider>().siap;
    if (!siap) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Masuk dulu untuk memesan kos.'),
          action: SnackBarAction(
            label: 'Masuk',
            onPressed: () => Navigator.of(context).pushNamed(AppRoutes.login),
          ),
        ),
      );
      return;
    }

    Navigator.of(context).pushNamed<bool>(
      AppRoutes.bookingForm,
      arguments: BookingFormArgs(kos: kos),
    );
  }

  Future<void> _ubahFavorit(BuildContext context) async {
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    final NavigatorState navigator = Navigator.of(context);
    final FavoriteProvider favorit = context.read<FavoriteProvider>();
    final bool kini = await favorit.toggle(kos);

    messenger.showSnackBar(
      SnackBar(
        content: Text(
          favorit.pesanError != null
              ? 'Gagal memperbarui simpanan.'
              : kini
              ? 'Disimpan ke Kos yang Saya Simpan'
              : 'Dihapus dari Kos yang Saya Simpan',
        ),
        action: favorit.pesanError == null && kini
            ? SnackBarAction(
                label: 'Lihat',
                onPressed: () => navigator.pushNamed(AppRoutes.favorites),
              )
            : null,
      ),
    );
  }
}

/// Foto besar dengan Stack + badge harga.
class _FotoHeader extends StatelessWidget {
  const _FotoHeader({required this.kos});

  final Kos kos;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
      child: AspectRatio(
        aspectRatio: 16 / 10,
        child: Stack(
          fit: StackFit.expand,
          children: [
            KosThumbnail(
              imageUrl: kos.fotoUrl,
              nama: kos.nama,
              radius: AppTheme.radiusLarge,
            ),
            Positioned(
              left: 14,
              top: 14,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  '${Formatters.rupiahSingkat(kos.harga)} /bln',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: AppColors.onPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Satu baris informasi (ikon + label + isi).
class _BarisInfo extends StatelessWidget {
  const _BarisInfo({
    required this.icon,
    required this.judul,
    required this.isi,
  });

  final IconData icon;
  final String judul;
  final String isi;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: const BoxDecoration(
            color: AppColors.accentSoft,
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: AppColors.secondary, size: 20),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                judul,
                style: Theme.of(context).textTheme.labelSmall
                    ?.copyWith(color: AppColors.textSecondary),
              ),
              const SizedBox(height: 2),
              Text(isi, style: Theme.of(context).textTheme.bodyMedium),
            ],
          ),
        ),
      ],
    );
  }
}

/// Tombol aksi intent: Container + Row + ikon.
class _TombolIntent extends StatelessWidget {
  const _TombolIntent({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.accentSoft,
      borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              Icon(icon, color: AppColors.secondary, size: 22),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  label,
                  style: Theme.of(context).textTheme.titleSmall
                      ?.copyWith(fontWeight: FontWeight.w600),
                ),
              ),
              const Icon(
                Icons.open_in_new_rounded,
                size: 18,
                color: AppColors.textSecondary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
