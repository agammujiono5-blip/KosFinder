import 'package:firebase_auth/firebase_auth.dart';

/// Menerjemahkan error teknis menjadi pesan yang bisa dibaca pengguna.
///
/// Dipakai di UI agar semua layar menampilkan pesan dengan gaya yang sama.
class ErrorMessages {
  ErrorMessages._();

  static String from(Object error) {
    if (error is FirebaseAuthException) {
      return _auth(error.code);
    }
    if (error is FirebaseException) {
      return _firestore(error.code);
    }

    final String teks = error.toString();
    if (teks.startsWith('Exception: ')) {
      return teks.substring('Exception: '.length);
    }
    return teks;
  }

  static String _auth(String kode) {
    switch (kode) {
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return 'Email atau kata sandi salah.';
      case 'invalid-email':
        return 'Format email tidak valid.';
      case 'email-already-in-use':
        return 'Email sudah terdaftar. Gunakan email lain atau masuk.';
      case 'weak-password':
        return 'Kata sandi terlalu lemah (minimal 6 karakter).';
      case 'user-disabled':
        return 'Akun ini dinonaktifkan.';
      case 'too-many-requests':
        return 'Terlalu banyak percobaan. Coba lagi beberapa saat.';
      case 'network-request-failed':
        return 'Tidak ada koneksi internet.';
      case 'requires-recent-login':
        return 'Silakan masuk ulang sebelum melakukan tindakan ini.';
      case 'account-exists-with-different-credential':
        return 'Email ini sudah terdaftar dengan cara masuk lain. Gunakan '
            'metode yang sama seperti saat mendaftar.';
      case 'operation-not-allowed':
        return 'Metode login ini belum diaktifkan di Firebase Console.';
      case 'popup-closed-by-user':
      case 'cancelled':
      case 'web-context-cancelled':
        return 'Login dibatalkan.';
      case 'credential-already-in-use':
        return 'Akun ini sudah terhubung ke pengguna lain.';
      default:
        return 'Autentikasi gagal ($kode).';
    }
  }

  static String _firestore(String kode) {
    switch (kode) {
      case 'permission-denied':
        return 'Akses ditolak. Pastikan aturan keamanan Firestore sudah dipasang.';
      case 'unavailable':
        return 'Server tidak dapat dihubungi. Data cache akan ditampilkan.';
      case 'not-found':
        return 'Data tidak ditemukan.';
      case 'failed-precondition':
        return 'Operasi membutuhkan indeks Firestore. Buka tautan pada log untuk membuatnya.';
      case 'already-exists':
        return 'Data sudah ada.';
      default:
        return 'Terjadi kesalahan database ($kode).';
    }
  }
}
