import 'package:shared_preferences/shared_preferences.dart';

import '../models/kos_filter.dart';
import '../models/lokasi_kampus.dart';

/// Pembungkus SharedPreferences untuk pengaturan aplikasi.
///
/// Disimpan: tema, email "ingat saya", filter terakhir, status onboarding,
/// dan mode demo. Semua getter aman dipanggil sebelum [init] karena memakai
/// nilai bawaan.
class PrefsService {
  PrefsService._();

  static final PrefsService instance = PrefsService._();

  static const String _keyTema = 'tema_gelap';
  static const String _keyFilter = 'filter_terakhir';
  static const String _keyEmail = 'email_ingat';
  static const String _keyOnboarding = 'onboarding_selesai';
  static const String _keyLokasi = 'lokasi_kampus';
  static const String _keyFavoritUid = 'favorit_uid';

  SharedPreferences? _prefs;

  /// Panggil sekali di `main()` sebelum `runApp`.
  Future<void> init() async {
    _prefs ??= await SharedPreferences.getInstance();
  }

  bool get temaGelap => _prefs?.getBool(_keyTema) ?? false;

  Future<void> simpanTema(bool gelap) async {
    await _prefs?.setBool(_keyTema, gelap);
  }

  bool get onboardingSelesai => _prefs?.getBool(_keyOnboarding) ?? false;

  Future<void> simpanOnboardingSelesai(bool selesai) async {
    await _prefs?.setBool(_keyOnboarding, selesai);
  }

  /// Filter terakhir dari halaman Filter (Job 10: SharedPreferences).
  KosFilter get filterTerakhir =>
      KosFilter.decode(_prefs?.getString(_keyFilter));

  Future<void> simpanFilter(KosFilter filter) async {
    await _prefs?.setString(_keyFilter, filter.encode());
  }

  Future<void> hapusFilter() async {
    await _prefs?.remove(_keyFilter);
  }

  /// Email untuk fitur "Ingat saya" di halaman login.
  String? get emailDiingat {
    final String? email = _prefs?.getString(_keyEmail);
    return (email == null || email.isEmpty) ? null : email;
  }

  Future<void> simpanEmailDiingat(String email) async {
    await _prefs?.setString(_keyEmail, email);
  }

  Future<void> hapusEmailDiingat() async {
    await _prefs?.remove(_keyEmail);
  }

  /// Patokan lokasi aplikasi ("Lokasi kamu" di Beranda).
  LokasiKampus get lokasiKampus =>
      LokasiKampus.decode(_prefs?.getString(_keyLokasi));

  Future<void> simpanLokasiKampus(LokasiKampus lokasi) async {
    await _prefs?.setString(_keyLokasi, lokasi.encode());
  }

  Future<void> hapusLokasiKampus() async {
    await _prefs?.remove(_keyLokasi);
  }

  /// UID pemilik cache favorit di sqflite. Dipakai untuk mendeteksi
  /// pergantian akun sehingga favorit akun lama tidak bocor ke akun baru.
  String? get favoritUid {
    final String? uid = _prefs?.getString(_keyFavoritUid);
    return (uid == null || uid.isEmpty) ? null : uid;
  }

  Future<void> simpanFavoritUid(String uid) async {
    await _prefs?.setString(_keyFavoritUid, uid);
  }

  /// Menghapus seluruh pengaturan (dipakai saat logout penuh).
  Future<void> bersihkanPengaturan() async {
    await _prefs?.remove(_keyEmail);
    await _prefs?.remove(_keyFilter);
  }
}
