import 'package:cloud_firestore/cloud_firestore.dart';

import '../config/app_config.dart';
import '../config/firebase_config.dart';
import '../models/kos.dart';

/// Membaca koleksi `kos` dari Cloud Firestore (sumber utama).
///
/// Aplikasi ini untuk pencari kos: data kos diisi oleh pengelola lewat
/// Firebase Console, jadi di aplikasi hanya ada operasi baca.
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
          return Kos.fromJson(<String, dynamic>{...doc.data(), 'id': doc.id});
        })
        .toList(growable: false);
  }

  /// Stream realtime; dipakai agar daftar di Beranda langsung berubah
  /// ketika data di Firestore diperbarui.
  Stream<List<Kos>> streamSemua() {
    return _collection.orderBy('createdAt', descending: true).snapshots().map((
      QuerySnapshot<Map<String, dynamic>> snapshot,
    ) {
      return snapshot.docs
          .map(
            (QueryDocumentSnapshot<Map<String, dynamic>> doc) =>
                Kos.fromJson(<String, dynamic>{...doc.data(), 'id': doc.id}),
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
    return Kos.fromJson(<String, dynamic>{...data, 'id': doc.id});
  }
}
