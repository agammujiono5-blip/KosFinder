import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../models/booking.dart';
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
  /// Versi 3: membangun ulang tabel `kos` agar kolom `website_url` (NOT NULL,
  ///          tak lagi dipakai model) benar-benar hilang. SQLite tidak bisa
  ///          `DROP COLUMN` pada kolom NOT NULL di semua versi, jadi tabel
  ///          dibuat ulang lalu datanya disalin.
  /// Versi 4: menambah tabel `bookings` (cache pemesanan kos).
  static const int _versiDb = 4;

  /// DDL tabel `kos` versi terbaru.
  static const String _buatTabelKos = '''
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
  ''';

  /// DDL tabel `bookings` (versi 4).
  static const String _buatTabelBookings = '''
    CREATE TABLE bookings (
      id TEXT PRIMARY KEY,
      uid TEXT NOT NULL,
      kos_id TEXT NOT NULL,
      nama_kos TEXT NOT NULL,
      kamar TEXT NOT NULL,
      tanggal_masuk INTEGER NOT NULL,
      durasi_bulan INTEGER NOT NULL,
      harga_per_bulan INTEGER NOT NULL,
      catatan TEXT NOT NULL DEFAULT '',
      status TEXT NOT NULL,
      created_at INTEGER NOT NULL
    )
  ''';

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
        await db.execute(_buatTabelKos);
        await db.execute('''
          CREATE TABLE favorites (
            kos_id TEXT PRIMARY KEY,
            dibuat INTEGER NOT NULL
          )
        ''');
        await db.execute(_buatTabelBookings);
      },
      // Migrasi database lama di perangkat pengguna tanpa menghapus cache.
      onUpgrade: (Database db, int lama, int baru) async {
        if (lama < 3) {
          // Tabel lama bisa (a) v1 tanpa telepon/maps_url, atau (b) v2 yang
          // sudah punya keduanya tetapi masih menyisakan `website_url`.
          // Bangun ulang tabel dengan skema terbaru, lalu salin kolom yang
          // memang ada agar cache tidak hilang.
          final Set<String> kolomLama = await _namaKolom(db, 'kos');
          final String kolomHasil = <String>[
            'id',
            'nama',
            'harga',
            'alamat',
            'lat',
            'lng',
            'fasilitas',
            'kategori',
            'foto_url',
            if (kolomLama.contains('telepon')) 'telepon' else "'' AS telepon",
            if (kolomLama.contains('maps_url'))
              'maps_url'
            else
              "'' AS maps_url",
            'owner_id',
            'created_at',
          ].join(', ');

          await db.execute('ALTER TABLE kos RENAME TO kos_lama');
          await db.execute(_buatTabelKos);
          await db.execute('''
            INSERT OR REPLACE INTO kos (id, nama, harga, alamat, lat, lng,
              fasilitas, kategori, foto_url, telepon, maps_url, owner_id,
              created_at)
            SELECT $kolomHasil FROM kos_lama
          ''');
          await db.execute('DROP TABLE kos_lama');
        }
        if (lama < 4) {
          await db.execute(_buatTabelBookings);
        }
      },
    );
    return _db!;
  }

  /// Daftar nama kolom sebuah tabel (dipakai saat migrasi).
  static Future<Set<String>> _namaKolom(Database db, String tabel) async {
    final List<Map<String, Object?>> info = await db.rawQuery(
      'PRAGMA table_info($tabel)',
    );
    return info.map((Map<String, Object?> k) => k['name'].toString()).toSet();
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

  /// Menyalin seluruh daftar booking ke cache (replace semua).
  Future<void> simpanDaftarBooking(List<Booking> daftar) async {
    final Database db = await _database;
    await db.transaction((Transaction tx) async {
      await tx.delete('bookings');
      final Batch batch = tx.batch();
      for (final Booking booking in daftar) {
        batch.insert(
          'bookings',
          booking.toDbMap(),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
      await batch.commit(noResult: true);
    });
  }

  /// Membaca cache booking. List kosong jika belum pernah sinkron.
  Future<List<Booking>> bacaDaftarBooking() async {
    try {
      final Database db = await _database;
      final List<Map<String, Object?>> baris = await db.query(
        'bookings',
        orderBy: 'created_at DESC',
      );
      return baris.map(Booking.fromDbMap).toList(growable: false);
    } catch (error) {
      debugPrint('Gagal membaca cache booking: $error');
      return const <Booking>[];
    }
  }

  /// Menyimpan/memperbarui satu booking (dipakai setelah tambah/ubah).
  Future<void> simpanSatuBooking(Booking booking) async {
    final Database db = await _database;
    await db.insert(
      'bookings',
      booking.toDbMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  /// Menghapus satu booking dari cache.
  Future<void> hapusBooking(String id) async {
    final Database db = await _database;
    await db.delete('bookings', where: 'id = ?', whereArgs: <Object>[id]);
  }

  /// Menghapus semua cache (dipakai saat logout agar data pemilik lama
  /// tidak terbaca oleh pengguna berikutnya).
  Future<void> bersihkan() async {
    final Database db = await _database;
    await db.delete('kos');
    await db.delete('favorites');
    await db.delete('bookings');
  }
}
