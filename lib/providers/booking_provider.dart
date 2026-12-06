import 'dart:async';

import 'package:flutter/foundation.dart';

import '../config/firebase_config.dart';
import '../models/booking.dart';
import '../services/booking_service.dart';
import '../services/local_db_service.dart';
import '../utils/error_messages.dart';

/// State pemesanan kos lintas halaman (Job 9).
///
/// Firestore (`users/{uid}/bookings`) adalah sumber utama; sqflite dipakai
/// sebagai salinan agar daftar booking tetap tampil saat offline / aplikasi
/// dibuka kembali.
class BookingProvider extends ChangeNotifier {
  BookingProvider({BookingService? service, LocalDbService? localDb})
    : _service = service ?? BookingService(),
      _localDb = localDb ?? LocalDbService.instance;

  final BookingService _service;
  final LocalDbService _localDb;

  List<Booking> _daftar = const <Booking>[];
  bool _memuat = false;
  bool _dariCache = false;
  String? _pesanError;
  String? _uid;

  List<Booking> get daftar => List<Booking>.unmodifiable(_daftar);
  bool get memuat => _memuat;
  bool get dariCache => _dariCache;
  String? get pesanError => _pesanError;
  bool get kosong => _daftar.isEmpty && !_memuat;
  int get jumlah => _daftar.length;

  /// True bila pengguna sudah login dan booking bisa dibuat/diubah.
  /// Dipakai UI untuk mencegah tombol booking yang akan gagal tanpa login.
  bool get siap => _uid != null;

  /// Dipanggil otomatis lewat `ChangeNotifierProxyProvider` saat status
  /// login berubah. Dijadwalkan dengan microtask agar tidak memanggil
  /// `notifyListeners()` di tengah proses build.
  void sinkronDenganAuth(String? uid) {
    if (_uid == uid) return;
    _uid = uid;

    Future<void>.microtask(() async {
      if (uid == null) {
        _daftar = const <Booking>[];
        _pesanError = null;
        notifyListeners();
      } else {
        await muat(uid: uid);
      }
    });
  }

  /// Memuat booking milik [uid]. Jika Firebase tidak siap, pakai cache.
  Future<void> muat({String? uid}) async {
    final String? id = uid ?? _uid;
    if (id == null) return;

    _memuat = true;
    _pesanError = null;
    notifyListeners();

    // Tampilkan cache dulu supaya layar tidak kosong saat menunggu jaringan.
    final List<Booking> cache = await _localDb.bacaDaftarBooking();
    if (cache.isNotEmpty) {
      _daftar = cache;
      _dariCache = true;
    }

    if (!FirebaseSetup.siap) {
      _memuat = false;
      if (_daftar.isEmpty) {
        _pesanError = 'Firebase belum aktif. Booking dibaca dari cache.';
      }
      notifyListeners();
      return;
    }

    try {
      _daftar = await _service.ambilSemua(id);
      _dariCache = false;
      await _localDb.simpanDaftarBooking(_daftar);
    } catch (error) {
      _dariCache = true;
      _pesanError = ErrorMessages.from(error);
    } finally {
      _memuat = false;
      notifyListeners();
    }
  }

  Future<void> muatUlang() => muat();

  /// Membuat booking baru. Melempar error agar form bisa menampilkan pesan.
  Future<Booking> tambah(Booking booking) async {
    final String? id = _uid;
    if (id == null) {
      throw StateError('Pengguna belum login.');
    }
    final Booking tersimpan = await _service.tambah(id, booking);
    _daftar = <Booking>[tersimpan, ..._daftar];
    await _localDb.simpanSatuBooking(tersimpan);
    _dariCache = false;
    notifyListeners();
    return tersimpan;
  }

  /// Memperbarui booking (kamar, tanggal, durasi, catatan).
  Future<void> ubah(Booking booking) async {
    final String? id = _uid;
    if (id == null) {
      throw StateError('Pengguna belum login.');
    }
    await _service.ubah(id, booking);
    _daftar = _daftar
        .map((Booking item) => item.id == booking.id ? booking : item)
        .toList(growable: false);
    await _localDb.simpanSatuBooking(booking);
    notifyListeners();
  }

  /// Mengubah status booking menjadi dibatalkan/selesai tanpa menghapus.
  Future<void> ubahStatus(Booking booking, StatusBooking status) =>
      ubah(booking.copyWith(status: status));

  /// Menghapus booking permanen.
  Future<void> hapus(String bookingId) async {
    final String? id = _uid;
    if (id == null) {
      throw StateError('Pengguna belum login.');
    }
    await _service.hapus(id, bookingId);
    _daftar = _daftar
        .where((Booking item) => item.id != bookingId)
        .toList(growable: false);
    await _localDb.hapusBooking(bookingId);
    notifyListeners();
  }
}
