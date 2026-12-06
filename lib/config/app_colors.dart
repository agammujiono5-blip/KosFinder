import 'package:flutter/material.dart';

/// Palet warna KosFinder.
///
/// Empat warna utama:
/// - [primary]   navy      `#00105B`
/// - [secondary] indigo    `#6061B6`
/// - [accent]    lavender  `#C9B5E0`
/// - [background] krem     `#FCF9EC`
///
/// Warna turunan ([primarySoft], [border], [textSecondary], dst.) diturunkan
/// dari keempat warna di atas agar seluruh antarmuka terasa satu keluarga.
/// Semua layar dan widget wajib mengambil warna dari sini (atau dari
/// `Theme.of(context)`) — bukan menulis `Color(0x…)` langsung.
class AppColors {
  AppColors._();

  // ------------------------------------------------------------------
  // Warna utama
  // ------------------------------------------------------------------
  static const Color primary = Color(0xFF00105B); // Navy
  static const Color secondary = Color(0xFF6061B6); // Indigo
  static const Color accent = Color(0xFFC9B5E0); // Lavender
  static const Color background = Color(0xFFFCF9EC); // Krem

  // ------------------------------------------------------------------
  // Permukaan & garis
  // ------------------------------------------------------------------
  /// Permukaan kartu / field: putih.
  static const Color surface = Color(0xFFFFFFFF);

  /// Krem sedikit lebih tua untuk area sekunder (chip, banner, track slider).
  static const Color surfaceAlt = Color(0xFFF4EFE0);

  /// Lavender sangat muda untuk aksen lembut (badge, highlight).
  static const Color accentSoft = Color(0xFFF1EAF9);

  /// Garis tepi kartu / field saat diam.
  static const Color border = Color(0xFFE2D9F0);

  // ------------------------------------------------------------------
  // Teks & ikon
  // ------------------------------------------------------------------

  /// Teks utama: navy (kontras tinggi di atas krem/putih).
  static const Color textPrimary = Color(0xFF00105B);

  /// Teks sekunder: abu-keunguan, diturunkan dari navy + lavender.
  static const Color textSecondary = Color(0xFF5C5F7A);

  /// Teks di atas latar navy/indigo.
  static const Color onPrimary = Color(0xFFFFFFFF);

  // ------------------------------------------------------------------
  // Status
  // ------------------------------------------------------------------

  /// Error / hapus. Satu-satunya warna merah di aplikasi.
  static const Color error = Color(0xFFB3261E);

  /// Latar lembut untuk pesan error.
  static const Color errorSoft = Color(0xFFFCEDEC);

  /// Sukses (mis. status booking aktif, pesan berhasil).
  static const Color success = Color(0xFF2E7D5B);

  /// Latar lembut untuk pesan sukses.
  static const Color successSoft = Color(0xFFE8F3EE);

  /// Peringatan (mis. offline).
  static const Color warning = Color(0xFF8A6D1F);

  // ------------------------------------------------------------------
  // Mode gelap
  // ------------------------------------------------------------------

  /// Latar halaman gelap: navy sangat pekat.
  static const Color darkBackground = Color(0xFF000824);
  static const Color darkSurface = Color(0xFF0A1740);
  static const Color darkSurfaceAlt = Color(0xFF132152);
  static const Color darkText = Color(0xFFF5F2E8);
  static const Color darkTextSecondary = Color(0xFFB9BDD6);
  static const Color darkBorder = Color(0xFF2B3A6B);

  // ------------------------------------------------------------------
  // Merek pihak ketiga (hanya untuk tombol login sosial)
  // ------------------------------------------------------------------
  static const Color facebook = Color(0xFF1877F2);
  static const Color xBlack = Color(0xFF111111);
}
