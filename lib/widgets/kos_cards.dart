import 'package:flutter/material.dart';

import '../config/app_theme.dart';
import '../models/kos.dart';
import '../routes.dart';
import '../utils/formatters.dart';
import 'kos_card.dart';

/// Kartu kos untuk Beranda (Job 6: custom widget dipakai ulang).
///
/// Layout:
/// - Stack: foto besar + badge harga (kiri atas) + tombol favorit (kanan atas)
/// - Row: nama kos + harga
/// - Row: lokasi + kategori
/// - Wrap: maksimal 3 fasilitas sebagai chip kecil
class KosCard extends StatelessWidget {
  const KosCard({
    super.key,
    required this.kos,
    this.isFavorit = false,
    this.onToggleFavorit,
  });

  final Kos kos;
  final bool isFavorit;
  final VoidCallback? onToggleFavorit;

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
            // Stack menumpuk foto, badge harga, dan tombol favorit.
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
                      color: AppColors.coral,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      '${Formatters.rupiahSingkat(kos.harga)} /bln',
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                Positioned(
                  top: 8,
                  right: 8,
                  child: Material(
                    color: Colors.white.withValues(alpha: 0.92),
                    shape: const CircleBorder(),
                    child: IconButton(
                      tooltip: isFavorit
                          ? 'Hapus dari favorit'
                          : 'Tambah ke favorit',
                      onPressed: onToggleFavorit,
                      icon: Icon(
                        isFavorit
                            ? Icons.favorite_rounded
                            : Icons.favorite_border_rounded,
                        color: AppColors.coral,
                      ),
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
                              color: AppColors.coral,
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
                        color: AppColors.textMuted,
                      ),
                      const SizedBox(width: 2),
                      Expanded(
                        child: Text(
                          kos.alamat,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(color: AppColors.textMuted),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.pinkLighter,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          kos.kategori,
                          style: Theme.of(context).textTheme.labelSmall
                              ?.copyWith(color: AppColors.coralDark),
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
                                color: AppColors.pinkLighter,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                f,
                                style: Theme.of(context).textTheme.labelSmall
                                    ?.copyWith(color: AppColors.textMuted),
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
