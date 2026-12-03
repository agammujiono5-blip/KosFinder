import 'dart:async';

import 'package:flutter/foundation.dart';

import '../config/firebase_config.dart';
import '../models/kos.dart';
import '../models/kos_filter.dart';
import '../utils/kos_contoh.dart';
import '../services/kos_service.dart';
import '../services/local_db_service.dart';
import '../services/prefs_service.dart';
import '../utils/error_messages.dart';

/// Sumber data kos untuk seluruh UI.
///
/// Alur: UI -> Provider -> Firestore -> cache sqflite.
/// Jika Firestore gagal (offline), data dibaca dari sqflite.
class KosProvider extends ChangeNotifier {
  KosProvider({KosService? service, LocalDbService? localDb})
    : _service = service ?? KosService(),
      _localDb = localDb ?? LocalDbService.instance;

  final KosService _service;
  final LocalDbService _localDb;

  StreamSubscription<List<Kos>>? _langganan;

  List<Kos> _semua = const <Kos>[];
  KosFilter _filter = const KosFilter();
  bool _memuat = false;
  bool _dariCache = false;
  String? _pesanError;

  /// Semua kos tanpa filter.
  List<Kos> get semua => _semua;

  /// Kos setelah filter aktif (dipakai Beranda).
  List<Kos> get terfilter => _terapkan(_filter);

  /// Menghitung jumlah kos untuk pratinjau filter di halaman Filter
  /// (tanpa mengubah filter aktif).
  int terapkanUntukPratinjau(KosFilter filter) => _terapkan(filter).length;

  List<Kos> _terapkan(KosFilter filter) => filter.terapkan<Kos>(
    _semua,
    view: KosView<Kos>(
      harga: (Kos kos) => kos.harga,
      kategori: (Kos kos) => kos.kategori,
      fasilitas: (Kos kos) => kos.fasilitas,
    ),
  );

  KosFilter get filter => _filter;
  bool get memuat => _memuat;
  bool get dariCache => _dariCache;
  String? get pesanError => _pesanError;
  bool get kosong => _semua.isEmpty && !_memuat;

  /// Memulai pemuatan data.
  ///
  /// [realtime] dipakai di Beranda: setiap perubahan Firestore langsung
  /// tercermin. Bila Firebase tidak siap, hanya cache yang dipakai.
  Future<void> muat({bool realtime = false}) async {
    _memuat = true;
    _pesanError = null;
    notifyListeners();

    // Tampilkan cache dulu supaya layar tidak kosong saat menunggu jaringan.
    await _muatDariCache();

    if (!FirebaseSetup.siap) {
      // Tanpa Firebase: pakai data contoh di memori sebagai simulasi cache,
      // supaya filter/favorit/detail tetap bisa diuji saat demo offline.
      if (_semua.isEmpty) _semua = dataContohLokal();
      _memuat = false;
      _dariCache = true;
      _pesanError =
          'Firebase belum aktif. Menampilkan data contoh dari perangkat.';
      notifyListeners();
      return;
    }

    if (realtime) {
      mulaiRealtime();
      return;
    }

    await _muatDariFirestore();
  }

  /// Berlangganan perubahan koleksi kos.
  void mulaiRealtime() {
    _langganan?.cancel();
    _langganan = _service.streamSemua().listen(
      (List<Kos> daftar) async {
        _semua = daftar;
        _dariCache = false;
        _memuat = false;
        _pesanError = null;
        notifyListeners();

        // Salin ke cache di latar belakang.
        await _localDb.simpanDaftarKos(daftar);
      },
      onError: (Object error) async {
        _pesanError = 'Gagal menyinkronkan data: ${ErrorMessages.from(error)}';
        _memuat = false;
        _dariCache = true;
        if (_semua.isEmpty) {
          await _muatDariCache();
        }
        notifyListeners();
      },
    );
  }

  Future<void> _muatDariFirestore() async {
    try {
      final List<Kos> daftar = await _service.ambilSemua();
      _semua = daftar;
      _dariCache = false;
      _pesanError = null;
      await _localDb.simpanDaftarKos(daftar);
    } catch (error) {
      _pesanError = ErrorMessages.from(error);
      _dariCache = true;
      await _muatDariCache();
    } finally {
      _memuat = false;
      notifyListeners();
    }
  }

  Future<void> _muatDariCache() async {
    final List<Kos> cache = await _localDb.bacaDaftarKos();
    if (cache.isEmpty) return;
    _semua = cache;
    _dariCache = true;
  }

  /// Muat ulang manual (tombol "Coba Lagi").
  Future<void> muatUlang() => muat(realtime: _langganan != null);

  // ---------------------------------------------------------------------
  // Filter
  // ---------------------------------------------------------------------

  /// Menerapkan filter dari halaman Filter dan menyimpannya ke
  /// SharedPreferences (Job 10).
  Future<void> terapkanFilter(KosFilter filter) async {
    _filter = filter;
    notifyListeners();
    await PrefsService.instance.simpanFilter(filter);
  }

  /// Memuat filter terakhir yang tersimpan.
  void muatFilterTersimpan() {
    _filter = PrefsService.instance.filterTerakhir;
    notifyListeners();
  }

  Future<void> resetFilter() async {
    _filter = const KosFilter();
    notifyListeners();
    await PrefsService.instance.hapusFilter();
  }

  // ---------------------------------------------------------------------
  // CRUD
  // ---------------------------------------------------------------------

  Kos? cariBerdasarkanId(String id) {
    for (final Kos kos in _semua) {
      if (kos.id == id) return kos;
    }
    return null;
  }

  /// Menambah kos lalu memperbarui daftar & cache.
  ///
  /// Melempar error agar Form dapat menampilkan SnackBar; Provider tidak
  /// menelan exception pada operasi tulis.
  Future<Kos> tambah(Kos kos) async {
    final Kos tersimpan = await _service.tambah(kos);
    _semua = <Kos>[tersimpan, ..._semua];
    await _localDb.simpanSatuKos(tersimpan);
    notifyListeners();
    return tersimpan;
  }

  Future<void> ubah(Kos kos) async {
    await _service.ubah(kos);
    _semua = _semua
        .map((Kos item) => item.id == kos.id ? kos : item)
        .toList(growable: false);
    await _localDb.simpanSatuKos(kos);
    notifyListeners();
  }

  Future<void> hapus(String id) async {
    await _service.hapus(id);
    _semua = _semua.where((Kos kos) => kos.id != id).toList(growable: false);
    await _localDb.hapusKos(id);
    notifyListeners();
  }

  /// Delapan kos contoh untuk mode tanpa Firebase.
  static List<Kos> dataContohLokal() =>
      KosContoh.daftar.map(Kos.fromDbMap).toList(growable: false);

  /// Kos milik pengguna yang sedang login.
  List<Kos> milik(String ownerId) =>
      _semua.where((Kos kos) => kos.ownerId == ownerId).toList(growable: false);

  /// Menyalin 8 kos contoh ke Firestore. Mengembalikan jumlah yang disisipkan.
  Future<int> seedDataContoh(String ownerId) async {
    final int jumlah = await _service.seedDataContoh(ownerId: ownerId);
    if (jumlah > 0) await muatUlang();
    return jumlah;
  }

  @override
  void dispose() {
    _langganan?.cancel();
    super.dispose();
  }
}
