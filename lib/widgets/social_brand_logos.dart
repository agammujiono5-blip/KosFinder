import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// Logo merek login sosial memakai SVG vektor resmi sehingga tajam di semua
/// densitas layar dan bentuknya akurat.
///
/// Setiap logo digambar pada kanvas 24x24 lalu di-trim ke kotak gambarnya
/// sendiri ([SocialBrand.trim]) dan diperbesar ke [SocialLogoBox.size]. Ini
/// membuat semua logo terlihat sebesar kotak yang sama dan benar-benar berada
/// di tengah tombol — bukan turun karena ada ruang kosong di SVG.
enum SocialBrand {
  // (aset, kotak gambar di kanvas 24x24: kiri, atas, kanan, bawah)
  google('assets/brands/google_g.svg', 1, 1, 23, 23),
  facebook('assets/brands/facebook.svg', 2, 0, 22, 24),
  x('assets/brands/x.svg', 0, 0, 24, 24),
  apple('assets/brands/apple.svg', 3, 0, 21, 24);

  const SocialBrand(this.asset, this.left, this.top, this.right, this.bottom);

  final String asset;
  final double left;
  final double top;
  final double right;
  final double bottom;
}

/// Kotak logo dengan ukuran seragam, dipusatkan penuh di dalam tombol.
class SocialLogoBox extends StatelessWidget {
  const SocialLogoBox({
    super.key,
    required this.brand,
    this.size = 20,
    this.color,
  });

  final SocialBrand brand;
  final double size;

  /// Warna untuk logo monokrom (Facebook, X, Apple). Google berwarna asli.
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final double lebar = brand.right - brand.left;
    final double tinggi = brand.bottom - brand.top;
    final double skala = size / (lebar > tinggi ? lebar : tinggi);
    final double w = lebar * skala;
    final double h = tinggi * skala;

    // Kanvas ditarik keluar lalu kotak gambar diletakkan pas di [w] x [h],
    // sehingga sisa ruang SVG tidak menyisakan celah di dalam kotak.
    return SizedBox(
      width: w,
      height: h,
      child: ClipRect(
        child: OverflowBox(
          maxWidth: 24 * skala,
          maxHeight: 24 * skala,
          alignment: Alignment(
            -(brand.left + brand.right) / 24 + 0.5,
            -(brand.top + brand.bottom) / 24 + 0.5,
          ),
          child: SvgPicture.asset(
            brand.asset,
            width: 24 * skala,
            height: 24 * skala,
            fit: BoxFit.fill,
            allowDrawingOutsideViewBox: true,
            colorFilter: brand == SocialBrand.google || color == null
                ? null
                : ColorFilter.mode(color!, BlendMode.srcIn),
          ),
        ),
      ),
    );
  }
}
