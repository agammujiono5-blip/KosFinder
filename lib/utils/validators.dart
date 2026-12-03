/// Validasi form. Semua fungsi mengembalikan `null` jika valid, atau pesan
/// error berbahasa Indonesia (format yang diminta `TextFormField.validator`).
class Validators {
  Validators._();

  static final RegExp _polaEmail = RegExp(
    r'^[\w\.\-+]+@([\w\-]+\.)+[A-Za-z]{2,}$',
  );

  static String? email(String? nilai) {
    final String teks = (nilai ?? '').trim();
    if (teks.isEmpty) return 'Email wajib diisi';
    if (!_polaEmail.hasMatch(teks)) return 'Format email tidak valid';
    return null;
  }

  static String? password(String? nilai) {
    final String teks = nilai ?? '';
    if (teks.isEmpty) return 'Kata sandi wajib diisi';
    if (teks.length < 6) return 'Kata sandi minimal 6 karakter';
    return null;
  }

  static String? konfirmasiPassword(String? nilai, String password) {
    if ((nilai ?? '').isEmpty) return 'Ulangi kata sandi';
    if (nilai != password) return 'Konfirmasi kata sandi tidak sama';
    return null;
  }

  static String? nama(String? nilai) {
    final String teks = (nilai ?? '').trim();
    if (teks.isEmpty) return 'Nama wajib diisi';
    if (teks.length < 3) return 'Nama minimal 3 karakter';
    return null;
  }

  static String? required(String? nilai, {String label = 'Kolom ini'}) {
    if ((nilai ?? '').trim().isEmpty) return '$label wajib diisi';
    return null;
  }

  static String? harga(String? nilai) {
    final String teks = (nilai ?? '').trim();
    if (teks.isEmpty) return 'Harga wajib diisi';
    final int? angka = int.tryParse(teks.replaceAll(RegExp(r'[^0-9]'), ''));
    if (angka == null) return 'Harga harus berupa angka';
    if (angka < 50000) return 'Harga minimal Rp 50.000';
    return null;
  }

  /// Nomor HP pemilik (opsional). Bila diisi, harus nomor Indonesia yang
  /// bisa dipakai tombol Telepon/WhatsApp: 08xx atau +62 8xx.
  static String? telepon(String? nilai) {
    final String teks = (nilai ?? '').trim();
    if (teks.isEmpty) return null;
    final String digits = teks
        .replaceAll(RegExp(r'[\s\-().]'), '')
        .replaceFirst(RegExp(r'^\+62'), '0');
    if (!RegExp(r'^08\d{8,11}$').hasMatch(digits)) {
      return 'Nomor HP tidak valid (contoh: 0812-3456-7890)';
    }
    return null;
  }

  /// Alamat untuk geocoding sebaiknya cukup spesifik.
  static String? alamat(String? nilai) {
    final String teks = (nilai ?? '').trim();
    if (teks.isEmpty) return 'Alamat wajib diisi';
    if (teks.length < 8) return 'Alamat terlalu pendek, tambahkan detail';
    return null;
  }
}
