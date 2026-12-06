import 'package:cloud_firestore/cloud_firestore.dart';

import '../config/app_config.dart';
import '../config/firebase_config.dart';
import '../models/booking.dart';

/// CRUD pemesanan di subkoleksi `users/{uid}/bookings`.
///
/// Setiap pengguna hanya mengelola booking miliknya sendiri; aturan
/// Firestore memaksa `request.auth.uid == uid`.
class BookingService {
  CollectionReference<Map<String, dynamic>> _koleksi(String uid) =>
      FirebaseSetup.firestore
          .collection(AppConfig.usersCollection)
          .doc(uid)
          .collection(AppConfig.bookingsSubcollection);

  /// Semua booking milik [uid], terbaru lebih dulu.
  Future<List<Booking>> ambilSemua(String uid) async {
    final QuerySnapshot<Map<String, dynamic>> snapshot = await _koleksi(uid)
        .orderBy('createdAt', descending: true)
        .get();

    return snapshot.docs
        .map(
          (QueryDocumentSnapshot<Map<String, dynamic>> doc) =>
              Booking.fromJson(<String, dynamic>{...doc.data(), 'id': doc.id}),
        )
        .toList(growable: false);
  }

  /// Membuat booking baru lalu mengembalikan objek dengan ID dari server.
  Future<Booking> tambah(String uid, Booking booking) async {
    // `uid` dipaksakan dari sesi, bukan dari objek yang dikirim UI. Tanpa ini,
    // booking baru menyimpan `uid: ''` dan ditolak aturan Firestore
    // (`request.resource.data.uid == request.auth.uid`).
    final Booking data = booking.denganUid(uid);
    final DocumentReference<Map<String, dynamic>> ref = await _koleksi(uid)
        .add(data.toMap());
    return data.copyWith(id: ref.id);
  }

  /// Memperbarui booking yang sudah ada (nomor kamar, tanggal, durasi,
  /// catatan, status).
  Future<void> ubah(String uid, Booking booking) async {
    if (booking.id.isEmpty) {
      throw ArgumentError('ID booking kosong, tidak bisa diubah.');
    }
    await _koleksi(uid).doc(booking.id).update(booking.denganUid(uid).toMap());
  }

  /// Menghapus booking secara permanen.
  Future<void> hapus(String uid, String bookingId) async {
    await _koleksi(uid).doc(bookingId).delete();
  }
}
