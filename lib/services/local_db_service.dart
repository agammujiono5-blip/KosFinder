import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../models/kos.dart';

/// Cache lokal memakai sqflite (Job 10).
///
/// Data utama tetap Firestore. Tabel `kos` hanyalah salinan agar aplikasi
/// masih menampilkan data setelah ditutup atau saat offline. Tabel
/// `favorites` menyimpan ID kos favorit pengguna yang sedang login.
class LocalDbService {
  LocalDbService._();

  static final LocalDbService instance = LocalDbService._();

  static const String _namaDb = 'kosfinder.db';

  /// Versi 2: kolom `website_url` diganti `telepon` + `maps_url`.
  static const int _versiDb = 2;

  Database? _db;

  /// Membuka database (lazy). Aman dipanggil berkali-kali.
  Future<Database> get _database async {
    if (_db != null) return _db!;

    // getDatabasesPath() mengarah ke folder privat aplikasi di Android/iOS.
    final String folder = await getDatabasesPath();
    _db = await openDatabase(
      p.join(folder, _namaDb),
      version: _versiDb,
      onCreate: (Database db, int versi) async {
        await db.execute('''
          CREATE TABLE kos (
            id TEXT PRIMARY KEY,
            nama TEXT NOT NULL,
            harga INTEGER NOT NULL,
            alamat TEXT NOT NULL,
            lat REAL NOT NULL,
            lng REAL NOT NULL,
            fasilitas TEXT NOT NULL,
            kategori TEXT NOT NULL,
            foto_url TEXT NOT NULL,
            telepon TEXT NOT NULL DEFAULT '',
            maps_url TEXT NOT NULL DEFAULT '',
            owner_id TEXT NOT NULL,
            created_at INTEGER NOT NULL
          )
        ''');
        await db.execute('''
          CREATE TABLE favorites (
            kos_id TEXT PRIMARY KEY,
            dibuat INTEGER NOT NULL
          )
        ''');
      },
      // Migrasi database lama di perangkat pengguna tanpa menghapus cache.
      onUpgrade: (Database db, int lama, int baru) async {
        if (lama < 2) {
          await db.execute(
            "ALTER TABLE kos ADD COLUMN telepon TEXT NOT NULL DEFAULT ''",
          );
          await db.execute(
            "ALTER TABLE kos ADD COLUMN maps_url TEXT NOT NULL DEFAULT ''",
          );
        }
      },
    );
    return _db!;
  }

  /// Menyalin seluruh hasil Firestore ke cache.
  ///
  /// Memakai transaksi + `INSERT OR REPLACE` supaya data lama yang sudah
  /// dihapus di server ikut dibersihkan (replace semua).
  Future<void> simpanDaftarKos(List<Kos> daftar) async {
    final Database db = await _database;
    await db.transaction((Transaction tx) async {
      await tx.delete('kos');
      final Batch batch = tx.batch();
      for (final Kos kos in daftar) {
        batch.insert(
          'kos',
          kos.toDbMap(),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
      await batch.commit(noResult: true);
    });
  }

  /// Menyimpan/memperbarui satu kos (dipakai setelah tambah/ubah).
  Future<void> simpanSatuKos(Kos kos) async {
    final Database db = await _database;
    await db.insert(
      'kos',
      kos.toDbMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> hapusKos(String id) async {
    final Database db = await _database;
    await db.delete('kos', where: 'id = ?', whereArgs: <Object>[id]);
  }

  /// Membaca cache. Mengembalikan list kosong jika belum pernah sinkron.
  Future<List<Kos>> bacaDaftarKos() async {
    try {
      final Database db = await _database;
      final List<Map<String, Object?>> baris = await db.query(
        'kos',
        orderBy: 'created_at DESC',
      );
      return baris.map(Kos.fromDbMap).toList(growable: false);
    } catch (error) {
      debugPrint('Gagal membaca cache sqflite: $error');
      return const <Kos>[];
    }
  }

  Future<void> simpanFavorit(Set<String> ids) async {
    final Database db = await _database;
    await db.transaction((Transaction tx) async {
      await tx.delete('favorites');
      final Batch batch = tx.batch();
      final int sekarang = DateTime.now().millisecondsSinceEpoch;
      for (final String id in ids) {
        batch.insert('favorites', <String, Object?>{
          'kos_id': id,
          'dibuat': sekarang,
        }, conflictAlgorithm: ConflictAlgorithm.replace);
      }
      await batch.commit(noResult: true);
    });
  }

  Future<Set<String>> bacaFavorit() async {
    try {
      final Database db = await _database;
      final List<Map<String, Object?>> baris = await db.query(
        'favorites',
        orderBy: 'dibuat DESC',
      );
      return baris
          .map((Map<String, Object?> row) => row['kos_id']?.toString() ?? '')
          .where((String id) => id.isNotEmpty)
          .toSet();
    } catch (error) {
      debugPrint('Gagal membaca favorit dari cache: $error');
      return <String>{};
    }
  }

  /// Menghapus semua cache (dipakai saat logout agar data pemilik lama
  /// tidak terbaca oleh pengguna berikutnya).
  Future<void> bersihkan() async {
    final Database db = await _database;
    await db.delete('kos');
    await db.delete('favorites');
  }
}
