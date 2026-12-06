import 'package:flutter/material.dart';

import '../config/app_theme.dart';
import '../models/kos.dart';
import '../routes.dart';
import '../utils/formatters.dart';
import 'kos_card.dart';

/// Kartu kos untuk Beranda (Job 6: custom widget dipakai ulang).
///
/// Layout:
/// - Stack: foto besar + badge harga (kiri atas) + tombol simpan (kanan atas)
/// - Row: nama kos + harga
/// - Row: lokasi + kategori
/// - Wrap: maksimal 3 fasilitas sebagai chip kecil
class KosCard extends StatelessWidget {
  const KosCard({
    super.key,
    required this.kos,
    this.isDisimpan = false,
    this.onToggleSimpan,
    this.onLihatSimpanan,
  });

  final Kos kos;

  /// `true` bila kos sudah ada di "Kos yang Saya Simpan".
  final bool isDisimpan;

  /// Menambah/menghapus kos dari "Kos yang Saya Simpan".
  final VoidCallback? onToggleSimpan;

  /// Membuka daftar "Kos yang Saya Simpan" (dipakai tombol "Lihat").
  final VoidCallback? onLihatSimpanan;

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        // Named route + argumen kos: dipakai Detail Kos (Job 8).
        onTap: () =>
            Navigator.of(context).pushNamed(AppRoutes.detail, arguments: kos),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Stack menumpuk foto, badge harga, dan tombol simpan.
            Stack(
              children: [
                AspectRatio(
                  aspectRatio: 16 / 9,
                  child: KosThumbnail(
                    imageUrl: kos.fotoUrl,
                    nama: kos.nama,
                    radius: 0,
                  ),
                ),
                Positioned(
                  top: 12,
                  left: 12,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.secondary,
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
                Positioned(
                  top: 8,
                  right: 8,
                  child: Material(
                    color: AppColors.onPrimary.withValues(alpha: 0.92),
                    shape: const CircleBorder(),
                    child: IconButton(
                      tooltip: isDisimpan
                          ? 'Hapus dari Kos yang Saya Simpan'
                          : 'Simpan kos ini',
                      onPressed: onToggleSimpan,
                      icon: Icon(
                        isDisimpan
                            ? Icons.bookmark_rounded
                            : Icons.bookmark_border_rounded,
                        color: AppColors.secondary,
                      ),
                    ),
                  ),
                ),
                // Konfirmasi singkat setelah kos disimpan, dengan pintasan
                // ke halaman "Kos yang Saya Simpan".
                if (isDisimpan)
                  Positioned(
                    left: 12,
                    right: 12,
                    bottom: 10,
                    child: Container(
                      padding: const EdgeInsets.fromLTRB(12, 6, 6, 6),
                      decoration: BoxDecoration(
                        color: AppColors.onPrimary.withValues(alpha: 0.95),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.bookmark_added_rounded,
                            size: 16,
                            color: AppColors.primary,
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              'Tersimpan',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.labelSmall
                                  ?.copyWith(
                                    color: AppColors.primary,
                                    fontWeight: FontWeight.w600,
                                  ),
                            ),
                          ),
                          TextButton(
                            onPressed: onLihatSimpanan,
                            style: TextButton.styleFrom(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                              ),
                              minimumSize: const Size(0, 30),
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              foregroundColor: AppColors.primary,
                              textStyle: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            child: const Text('Lihat'),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          kos.nama,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.titleSmall
                              ?.copyWith(fontWeight: FontWeight.w600),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        Formatters.rupiah(kos.harga),
                        style: Theme.of(context).textTheme.labelMedium
                            ?.copyWith(
                              color: AppColors.secondary,
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      const Icon(
                        Icons.location_on_outlined,
                        size: 14,
                        color: AppColors.textSecondary,
                      ),
                      const SizedBox(width: 2),
                      Expanded(
                        child: Text(
                          kos.alamat,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(color: AppColors.textSecondary),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.accentSoft,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          kos.kategori,
                          style: Theme.of(context).textTheme.labelSmall
                              ?.copyWith(color: AppColors.primary),
                        ),
                      ),
                    ],
                  ),
                  if (kos.fasilitas.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    // Wrap mencegah overflow saat fasilitas banyak.
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: kos.fasilitas
                          .take(3)
                          .map(
                            (String f) => Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.accentSoft,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                f,
                                style: Theme.of(context).textTheme.labelSmall
                                    ?.copyWith(color: AppColors.textSecondary),
                              ),
                            ),
                          )
                          .toList(),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
