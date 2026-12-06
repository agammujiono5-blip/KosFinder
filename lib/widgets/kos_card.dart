import 'package:flutter/material.dart';

import '../config/app_theme.dart';

/// Gaya tampilan kartu yang dipakai ulang di Favorit dan Kos yang Saya Simpan.
enum KosCardVariant {
  /// Kartu pink lembut dengan thumbnail (Favorit).
  pink,

  /// Kartu putih dengan thumbnail dan aksi (Kos yang Saya Simpan).
  plain,
}

/// Kartu informasi satu kos.
///
/// Job 6: custom widget yang dipakai ulang di Beranda, Favorit, dan
/// Kos yang Saya Simpan.
///
/// Layout memakai Row + Expanded + Image (thumbnail) sehingga teks panjang
/// terpotong dengan ellipsis dan tidak pernah overflow.
class KosListItemCard extends StatelessWidget {
  const KosListItemCard({
    super.key,
    required this.imageUrl,
    required this.nama,
    required this.harga,
    required this.alamat,
    required this.kategori,
    this.fasilitas = const <String>[],
    this.onTap,
    this.variant = KosCardVariant.plain,
    this.trailing,
    this.badge,
  });

  final String imageUrl;
  final String nama;
  final String harga;
  final String alamat;
  final String kategori;
  final List<String> fasilitas;
  final VoidCallback? onTap;
  final KosCardVariant variant;

  /// Tombol aksi di kanan bawah (mis. hapus favorit / ubah).
  final Widget? trailing;

  /// Badge kecil di atas nama (mis. "Kos saya").
  final Widget? badge;

  @override
  Widget build(BuildContext context) {
    final bool pink = variant == KosCardVariant.pink;

    return Material(
      color: pink ? AppColors.accent.withValues(alpha: 0.55) : null,
      borderRadius: BorderRadius.circular(AppTheme.radiusLarge),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Thumbnail dengan pencarian fallback jika gambar gagal.
              KosThumbnail(
                imageUrl: imageUrl,
                nama: nama,
                width: 96,
                height: 96,
                radius: AppTheme.radiusMedium,
              ),
              const SizedBox(width: 12),
              // Expanded wajib: memberi sisa lebar ke teks agar tidak
              // menekan gambar dan memicu overflow.
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (badge case final Widget b) ...[
                      b,
                      const SizedBox(height: 4),
                    ],
                    Text(
                      nama,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleSmall
                          ?.copyWith(fontWeight: FontWeight.w600),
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
                            alamat,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.bodySmall
                                ?.copyWith(color: AppColors.textSecondary),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    // Harga + tombol aksi sejajar dan tidak saling menimpa.
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            harga,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.titleSmall
                                ?.copyWith(
                                  color: AppColors.secondary,
                                  fontWeight: FontWeight.w700,
                                ),
                          ),
                        ),
                        if (trailing case final Widget t) t,
                      ],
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
}

/// Gambar kos dengan placeholder ikon dan fallback bila URL gagal.
///
/// Memakai `Image.network` (Job 4) + `loadingBuilder` + `errorBuilder`.
class KosThumbnail extends StatelessWidget {
  const KosThumbnail({
    super.key,
    required this.imageUrl,
    required this.nama,
    this.width,
    this.height,
    this.radius = AppTheme.radiusMedium,
  });

  final String imageUrl;
  final String nama;
  final double? width;
  final double? height;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: SizedBox(
        width: width,
        height: height,
        child: imageUrl.trim().isEmpty
            ? _placeholder(context)
            : Image.network(
                imageUrl,
                fit: BoxFit.cover,
                // Aksesibilitas: gambar punya deskripsi.
                semanticLabel: 'Foto $nama',
                loadingBuilder:
                    (
                      BuildContext context,
                      Widget child,
                      ImageChunkEvent? progress,
                    ) {
                      if (progress == null) return child;
                      return _placeholder(context, loading: true);
                    },
                errorBuilder: (
                  BuildContext context,
                  Object error,
                  StackTrace? stack,
                ) => _placeholder(context),
              ),
      ),
    );
  }

  Widget _placeholder(BuildContext context, {bool loading = false}) {
    return Container(
      color: AppColors.accentSoft,
      alignment: Alignment.center,
      child: loading
          ? const SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : const Icon(
              Icons.holiday_village_rounded,
              color: AppColors.secondary,
              size: 32,
            ),
    );
  }
}
