import 'package:flutter/material.dart';

import '../models/lokasi_kampus.dart';
import '../services/prefs_service.dart';

/// Provider pengaturan aplikasi (Job 9 + Job 10).
///
/// Mengatur tema terang/gelap dan patokan lokasi kampus. Keduanya memakai
/// SharedPreferences sehingga pilihan tetap tersimpan setelah aplikasi
/// ditutup.
class SettingsProvider extends ChangeNotifier {
  SettingsProvider({PrefsService? prefs})
    : _prefs = prefs ?? PrefsService.instance {
    _temaGelap = _prefs.temaGelap;
    _lokasiKampus = _prefs.lokasiKampus;
  }

  final PrefsService _prefs;

  bool _temaGelap = false;
  LokasiKampus _lokasiKampus = LokasiKampus.uny;

  bool get temaGelap => _temaGelap;
  ThemeMode get themeMode => _temaGelap ? ThemeMode.dark : ThemeMode.light;

  Future<void> ubahTema(bool gelap) async {
    if (_temaGelap == gelap) return;
    _temaGelap = gelap;
    notifyListeners();
    await _prefs.simpanTema(gelap);
  }

  Future<void> toggleTema() => ubahTema(!_temaGelap);

  /// Patokan lokasi untuk header Beranda ("ganti lokasi").
  LokasiKampus get lokasiKampus => _lokasiKampus;

  /// True bila pengguna sudah memilih lokasi selain bawaan.
  bool get lokasiDiganti => !_lokasiKampus.bawaan;

  Future<void> ubahLokasi(LokasiKampus lokasi) async {
    _lokasiKampus = lokasi;
    notifyListeners();
    await _prefs.simpanLokasiKampus(lokasi);
  }

  Future<void> resetLokasi() async {
    _lokasiKampus = LokasiKampus.uny;
    notifyListeners();
    await _prefs.hapusLokasiKampus();
  }

  /// Status onboarding: true bila pengguna sudah pernah menekan Mulai/Lewati.
  bool get onboardingSelesai => _prefs.onboardingSelesai;

  Future<void> tandaiOnboardingSelesai() =>
      _prefs.simpanOnboardingSelesai(true);
}
