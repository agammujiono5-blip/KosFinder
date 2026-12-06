import 'dart:async';

import 'package:flutter/foundation.dart';

import '../config/firebase_config.dart';
import '../models/kos.dart';
import '../services/auth_service.dart';
import '../services/local_db_service.dart';
import '../services/prefs_service.dart';
import '../utils/error_messages.dart';

/// Provider favorit lintas halaman (Job 9).
///
/// Firestore adalah sumber utama; sqflite dipakai sebagai salinan agar
/// daftar favorit tetap tampil saat aplikasi dibuka kembali.
class FavoriteProvider extends ChangeNotifier {
  FavoriteProvider({AuthService? authService, LocalDbService? localDb})
    : _auth = authService ?? AuthService(),
      _localDb = localDb ?? LocalDbService.instance;

  final AuthService _auth;
  final LocalDbService _localDb;

  Set<String> _ids = <String>{};
  bool _memuat = false;
  String? _pesanError;
  String? _uidTerakhir;

  Set<String> get ids => Set<String>.unmodifiable(_ids);
  bool get memuat => _memuat;
  String? get pesanError => _pesanError;
  int get jumlah => _ids.length;

  bool isFavorit(String kosId) => _ids.contains(kosId);

  /// Dipanggil otomatis lewat `ChangeNotifierProxyProvider` saat status
  /// login berubah. Dijadwalkan dengan microtask agar tidak memanggil
  /// `notifyListeners()` di tengah proses build.
  void sinkronDenganAuth(String? uid) {
    if (_uidTerakhir == uid) return;
    _uidTerakhir = uid;

    Future<void>.microtask(() async {
      if (uid == null) {
        // Kosongkan favorit di memori. Cache sqflite dibiarkan agar masih
        // tampil saat Firebase tidak aktif (mode offline/demo), tetapi
        // ditandai bukan milik akun mana pun.
        _ids = <String>{};
        _pesanError = null;
        notifyListeners();
      } else {
        await muat(uid: uid);
      }
    });
  }

  /// Memuat favorit milik [uid]. Jika Firebase tidak siap, pakai cache.
  ///
  /// Cache sqflite dibersihkan lebih dulu bila penanda UID terakhir berbeda
  /// (mis. akun berganti tanpa logout), supaya favorit akun lama tidak
  /// tampil untuk akun baru.
  Future<void> muat({required String? uid}) async {
    _memuat = true;
    _pesanError = null;
    notifyListeners();

    if (uid != null) {
      final String? uidCache = PrefsService.instance.favoritUid;
      if (uidCache != null && uidCache != uid) {
        await _localDb.simpanFavorit(const <String>{});
        _ids = <String>{};
      }
      await PrefsService.instance.simpanFavoritUid(uid);
    }

    final Set<String> cache = await _localDb.bacaFavorit();
    if (cache.isNotEmpty) _ids = cache;

    if (uid == null || !FirebaseSetup.siap) {
      _memuat = false;
      notifyListeners();
      return;
    }

    try {
      _ids = await _auth.ambilFavorit();
      await _localDb.simpanFavorit(_ids);
    } catch (error) {
      // Offline: data cache tetap dipakai, pengguna diberi tahu lewat UI.
      _pesanError = ErrorMessages.from(error);
    } finally {
      _memuat = false;
      notifyListeners();
    }
  }

  /// Menambah/menghapus favorit (toggle).
  ///
  /// UI langsung berubah (optimistic update), lalu disinkronkan ke server.
  /// Jika server gagal, perubahan dibatalkan agar tidak menipu pengguna.
  Future<bool> toggle(Kos kos) async {
    final bool sedangFavorit = _ids.contains(kos.id);
    final Set<String> sebelumnya = Set<String>.from(_ids);

    if (sedangFavorit) {
      _ids.remove(kos.id);
    } else {
      _ids.add(kos.id);
    }
    notifyListeners();

    try {
      if (FirebaseSetup.siap) {
        if (sedangFavorit) {
          await _auth.hapusFavorit(kos.id);
        } else {
          await _auth.tambahFavorit(kos.id);
        }
      }
      await _localDb.simpanFavorit(_ids);
      _pesanError = null;
      notifyListeners();
      return !sedangFavorit;
    } catch (error) {
      _ids = sebelumnya;
      _pesanError = ErrorMessages.from(error);
      notifyListeners();
      return sedangFavorit;
    }
  }

  /// Mengambil objek kos yang difavoritkan dari daftar semua kos.
  List<Kos> daftarKos(List<Kos> semua) =>
      semua.where((Kos kos) => _ids.contains(kos.id)).toList(growable: false);

  Future<void> bersihkan() async {
    _ids = <String>{};
    _pesanError = null;
    await _localDb.simpanFavorit(_ids);
    notifyListeners();
  }
}
