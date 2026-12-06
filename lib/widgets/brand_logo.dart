import 'package:flutter/material.dart';

import '../config/app_theme.dart';

/// Logo KosFinder buatan sendiri: rumah + pin lokasi.
///
/// Sengaja memakai ikon Material (bukan aset merek pihak lain) supaya aman
/// secara hak cipta dan mudah digambar ulang saat presentasi.
class BrandLogo extends StatelessWidget {
  const BrandLogo({
    super.key,
    this.size = 96,
    this.background = AppColors.surface,
    this.foreground = AppColors.secondary,
    this.shadow = true,
  });

  /// Panjang sisi kotak logo.
  final double size;
  final Color background;
  final Color foreground;

  /// Bayangan lembut; dimatikan untuk logo kecil di halaman minimalis.
  final bool shadow;

  @override
  Widget build(BuildContext context) {
    // Proporsi dibuat relatif terhadap `size` agar logo tetap tajam di
    // ukuran apa pun (splash, login, drawer).
    final double iconSize = size * 0.52;
    final double badgeSize = size * 0.36;

    return SizedBox(
      width: size,
      height: size,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(size * 0.3),
          boxShadow: shadow ? AppTheme.softShadow : const <BoxShadow>[],
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            Icon(Icons.home_rounded, size: iconSize, color: foreground),
            Positioned(
              right: size * 0.06,
              bottom: size * 0.06,
              child: Container(
                width: badgeSize,
                height: badgeSize,
                decoration: const BoxDecoration(
                  color: AppColors.primary,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.location_on_rounded,
                  color: AppColors.surface,
                  size: badgeSize * 0.68,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
