import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../config/firebase_config.dart';
import '../models/user_profile.dart';
import '../services/auth_service.dart';
import '../services/local_db_service.dart';
import '../services/prefs_service.dart';
import '../services/social_auth_service.dart';
import '../utils/error_messages.dart';

/// Status autentikasi aplikasi.
enum AuthStatus { belumSiap, belumLogin, login }

/// Provider autentikasi (Job 9 + Job 12).
///
/// Menyimpan status login & profil agar bisa dibaca lintas halaman lewat
/// `context.watch<AuthProvider>()`.
///
/// Pola operasi: set loading -> jalankan aksi -> simpan error/sukses.
/// Fungsi mengembalikan `true` bila berhasil, sehingga UI tinggal mengecek
/// `pesanError` untuk menampilkan alasannya.
class AuthProvider extends ChangeNotifier {
  AuthProvider({AuthService? service, SocialAuthService? socialService})
    : _service = service ?? AuthService(),
      _social = socialService ?? SocialAuthService();

  final AuthService _service;
  final SocialAuthService _social;
  StreamSubscription<User?>? _langganan;

  AuthStatus _status = AuthStatus.belumSiap;
  UserProfile? _profil;
  bool _sedangProses = false;
  String? _pesanError;

  AuthStatus get status => _status;
  UserProfile? get profil => _profil;
  bool get sedangProses => _sedangProses;
  String? get pesanError => _pesanError;
  bool get sudahLogin => _status == AuthStatus.login;

  /// ID pemilik untuk data kos. Null jika belum login.
  String? get uid => _profil?.uid;

  /// Memantau perubahan sesi Firebase.
  ///
  /// Jika Firebase tidak tersedia (offline saat aplikasi dibuka), status
  /// dianggap belum login agar pengguna tetap melihat halaman login.
  void mulaiPantau() {
    if (!FirebaseSetup.siap) {
      _setStatus(AuthStatus.belumLogin);
      return;
    }

    _langganan?.cancel();
    _langganan = _service.statusStream.listen((User? user) async {
      if (user == null) {
        _profil = null;
        _setStatus(AuthStatus.belumLogin);
        return;
      }

      await _muatProfil(user.uid);
    });

    _sinkronAwal();
  }

  Future<void> _sinkronAwal() async {
    final User? user = _service.currentUser;
    if (user == null) {
      _setStatus(AuthStatus.belumLogin);
      return;
    }
    await _muatProfil(user.uid);
  }

  Future<void> _muatProfil(String uid) async {
    try {
      _profil = await _service.ambilProfil(uid);
    } catch (error) {
      // Profil gagal dibaca bukan alasan untuk menendang pengguna keluar;
      // data penting (email) tetap bisa diambil dari Auth.
      debugPrint('Gagal memuat profil: $error');
      _profil ??= UserProfile(
        uid: uid,
        nama: '',
        email: _service.currentUser?.email ?? '',
        kampus: '',
        createdAt: DateTime.now(),
      );
    }
    _setStatus(AuthStatus.login);
  }

  Future<bool> register({
    required String email,
    required String password,
    required String nama,
    required String kampus,
  }) async {
    return _jalankan(() async {
      _profil = await _service.register(
        email: email,
        password: password,
        nama: nama,
        kampus: kampus,
      );
      _setStatus(AuthStatus.login);
    });
  }

  Future<bool> login({
    required String email,
    required String password,
    bool ingatSaya = false,
  }) async {
    final bool berhasil = await _jalankan(() async {
      final User user = await _service.login(email: email, password: password);
      await _muatProfil(user.uid);
    });

    if (berhasil) {
      if (ingatSaya) {
        await PrefsService.instance.simpanEmailDiingat(email.trim());
      } else {
        await PrefsService.instance.hapusEmailDiingat();
      }
    }
    return berhasil;
  }

  Future<void> logout() async {
    try {
      await _service.logout();
    } catch (error) {
      debugPrint('Logout Firebase gagal: $error');
    }
    _profil = null;
    _setStatus(AuthStatus.belumLogin);

    // Cache milik pengguna sebelumnya dihapus agar tidak terbaca lagi.
    await LocalDbService.instance.bersihkan();
  }

  /// Login lewat Google, Facebook, X, atau Apple (Job 9).
  ///
  /// Setelah Firebase Auth berhasil, profil Firestore dipastikan ada
  /// (dibuat otomatis pada login pertama), lalu sesi dibaca dari Auth.
  Future<bool> loginSosial(ProviderSosial provider) async {
    return _jalankan(() async {
      await _social.login(provider);
      await _social.pastikanProfil();
      final User? user = _service.currentUser;
      if (user == null) {
        throw StateError('Login gagal: sesi Firebase tidak terbentuk.');
      }
      await _muatProfil(user.uid);
    });
  }

  Future<bool> updateProfil({
    required String nama,
    required String kampus,
  }) async {
    final UserProfile? lama = _profil;
    if (lama == null) {
      _pesanError = 'Profil belum dimuat. Coba muat ulang.';
      notifyListeners();
      return false;
    }

    return _jalankan(() async {
      await _service.updateProfil(nama: nama, kampus: kampus);
      _profil = lama.copyWith(nama: nama.trim(), kampus: kampus.trim());
    });
  }

  Future<bool> kirimResetPassword(String email) async {
    return _jalankan(() async {
      await _service.kirimResetPassword(email);
    });
  }

  /// Pola seragam: set loading, jalankan, tangkap error, reset loading.
  ///
  /// Pesan error sudah diterjemahkan lewat [ErrorMessages] sehingga UI cukup
  /// menampilkan [pesanError].
  Future<bool> _jalankan(Future<void> Function() aksi) async {
    _sedangProses = true;
    _pesanError = null;
    notifyListeners();

    try {
      await aksi();
      return true;
    } catch (error) {
      _pesanError = ErrorMessages.from(error);
      return false;
    } finally {
      _sedangProses = false;
      notifyListeners();
    }
  }

  void _setStatus(AuthStatus status) {
    _status = status;
    notifyListeners();
  }

  void bersihkanError() {
    _pesanError = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _langganan?.cancel();
    super.dispose();
  }
}
