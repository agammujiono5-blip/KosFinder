import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../config/app_config.dart';
import '../config/firebase_config.dart';
import '../models/kos.dart';
import '../utils/kos_contoh.dart';

/// Operasi CRUD koleksi `kos` di Cloud Firestore (sumber utama).
class KosService {
  CollectionReference<Map<String, dynamic>> get _collection =>
      FirebaseSetup.firestore.collection(AppConfig.kosCollection);

  /// Mengambil semua kos, terbaru lebih dulu.
  Future<List<Kos>> ambilSemua() async {
    final QuerySnapshot<Map<String, dynamic>> snapshot = await _collection
        .orderBy('createdAt', descending: true)
        .get();

    return snapshot.docs
        .map((QueryDocumentSnapshot<Map<String, dynamic>> doc) {
          // `id` dokumen disisipkan karena tidak disimpan di dalam field.
          return Kos.fromJson(<String, dynamic>{'id': doc.id, ...doc.data()});
        })
        .toList(growable: false);
  }

  /// Stream realtime; dipakai agar daftar langsung berubah setelah CRUD.
  Stream<List<Kos>> streamSemua() {
    return _collection.orderBy('createdAt', descending: true).snapshots().map((
      QuerySnapshot<Map<String, dynamic>> snapshot,
    ) {
      return snapshot.docs
          .map(
            (QueryDocumentSnapshot<Map<String, dynamic>> doc) =>
                Kos.fromJson(<String, dynamic>{'id': doc.id, ...doc.data()}),
          )
          .toList(growable: false);
    });
  }

  Future<Kos> ambilSatu(String id) async {
    final DocumentSnapshot<Map<String, dynamic>> doc = await _collection
        .doc(id)
        .get();
    final Map<String, dynamic>? data = doc.data();
    if (data == null) {
      throw Exception('Kos tidak ditemukan.');
    }
    return Kos.fromJson(<String, dynamic>{'id': doc.id, ...data});
  }

  /// Menambah dokumen baru lalu mengembalikan objek dengan ID dari server.
  Future<Kos> tambah(Kos kos) async {
    final DocumentReference<Map<String, dynamic>> ref = await _collection.add(
      kos.toMap(),
    );
    return kos.copyWith(id: ref.id);
  }

  Future<void> ubah(Kos kos) async {
    if (kos.id.isEmpty) {
      throw ArgumentError('ID kos kosong, tidak bisa diubah.');
    }
    await _collection.doc(kos.id).update(kos.toMap());
  }

  Future<void> hapus(String id) async {
    await _collection.doc(id).delete();
  }

  /// Menyalin data contoh (seed) ke Firestore.
  ///
  /// Jika Firestore sudah berisi data, seed dilewati. ID sengaja dibuat
  /// tetap (`seed-01`...) supaya aman dijalankan berulang.
  Future<int> seedDataContoh({required String ownerId}) async {
    final QuerySnapshot<Map<String, dynamic>> cek = await _collection
        .limit(1)
        .get();
    if (cek.docs.isNotEmpty) return 0;

    final WriteBatch batch = FirebaseSetup.firestore.batch();
    final List<Kos> contoh = daftarKosContoh(ownerId: ownerId);
    for (final Kos kos in contoh) {
      batch.set(_collection.doc(kos.id), kos.toMap());
    }
    await batch.commit();
    debugPrint('Seed ${contoh.length} kos contoh selesai.');
    return contoh.length;
  }

  /// Delapan kos contoh di sekitar kampus UNY (Yogyakarta).
  ///
  /// Sumber nama, alamat, koordinat, dan nomor HP: profil tempat publik di
  /// Google Maps (diambil 2 Desember 2026, lihat [KosContoh]). Foto memakai
  /// URL Unsplash karena foto Google Maps dilindungi hak cipta pemiliknya.
  static List<Kos> daftarKosContoh({required String ownerId}) {
    final DateTime kini = DateTime.now();

    return KosContoh.daftar
        .map((Map<String, Object?> row) {
          final int urutan = int.parse(
            (row['id'] ?? 'seed-00').toString().split('-').last,
          );
          return Kos(
            id: (row['id'] ?? '').toString(),
            nama: (row['nama'] ?? '').toString(),
            harga: (row['harga'] as int?) ?? 0,
            alamat: (row['alamat'] ?? '').toString(),
            lat: (row['lat'] as num).toDouble(),
            lng: (row['lng'] as num).toDouble(),
            fasilitas: Kos.fromDbMap(row).fasilitas,
            kategori: (row['kategori'] ?? 'Campur').toString(),
            fotoUrl: (row['foto_url'] ?? '').toString(),
            telepon: (row['telepon'] ?? '').toString(),
            mapsUrl: (row['maps_url'] ?? '').toString(),
            ownerId: ownerId,
            createdAt: kini.subtract(Duration(days: urutan)),
          );
        })
        .toList(growable: false);
  }
}
