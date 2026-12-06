import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kosfinder/models/booking.dart';

/// Regresi untuk model `Booking`: konversi Firestore (json), cache sqflite
/// (db map), dan hitungan total biaya.
void main() {
  final DateTime masuk = DateTime(2027, 1, 15, 10, 30);
  final DateTime dibuat = DateTime(2026, 12, 6, 9);

  Booking contoh() => Booking(
    id: 'b1',
    uid: 'u1',
    kosId: 'k1',
    namaKos: 'Kos Melati',
    kamar: 'A-03',
    tanggalMasuk: masuk,
    durasiBulan: 6,
    hargaPerBulan: 750000,
    catatan: 'Dekat jendela',
    status: StatusBooking.aktif,
    createdAt: dibuat,
  );

  test('total = harga per bulan x durasi', () {
    expect(contoh().total, 4500000);
  });

  test('fromJson membaca Timestamp Firestore', () {
    final Map<String, dynamic> json = <String, dynamic>{
      'id': 'b1',
      'uid': 'u1',
      'kosId': 'k1',
      'namaKos': 'Kos Melati',
      'kamar': 'A-03',
      'tanggalMasuk': Timestamp.fromDate(masuk),
      'durasiBulan': 6,
      'hargaPerBulan': 750000,
      'catatan': 'Dekat jendela',
      'status': 'selesai',
      'createdAt': Timestamp.fromDate(dibuat),
    };

    final Booking booking = Booking.fromJson(json);
    expect(booking.id, 'b1');
    expect(booking.uid, 'u1');
    expect(booking.kamar, 'A-03');
    expect(booking.tanggalMasuk, masuk);
    expect(booking.durasiBulan, 6);
    expect(booking.status, StatusBooking.selesai);
    expect(booking.createdAt, dibuat);
  });

  test('fromJson tahan field kosong / tipe tak terduga', () {
    final Booking booking = Booking.fromJson(<String, dynamic>{
      'durasiBulan': '3',
      'status': 'entah',
    });
    expect(booking.id, '');
    expect(booking.durasiBulan, 3);
    expect(booking.hargaPerBulan, 0);
    expect(booking.status, StatusBooking.aktif);
  });

  test('toMap tidak menyimpan id dan status berupa kode', () {
    final Map<String, dynamic> map = contoh().toMap();
    expect(map.containsKey('id'), isFalse);
    expect(map['uid'], 'u1');
    expect(map['status'], 'aktif');
    expect(map['tanggalMasuk'], isA<Timestamp>());
  });

  test('toDbMap/fromDbMap bolak-balik mempertahankan data', () {
    final Booking asli = contoh();
    final Booking hasil = Booking.fromDbMap(asli.toDbMap());

    expect(hasil.id, asli.id);
    expect(hasil.uid, asli.uid);
    expect(hasil.kosId, asli.kosId);
    expect(hasil.namaKos, asli.namaKos);
    expect(hasil.kamar, asli.kamar);
    expect(hasil.tanggalMasuk, asli.tanggalMasuk);
    expect(hasil.durasiBulan, asli.durasiBulan);
    expect(hasil.hargaPerBulan, asli.hargaPerBulan);
    expect(hasil.catatan, asli.catatan);
    expect(hasil.status, asli.status);
    expect(hasil.createdAt, asli.createdAt);
  });

  test('copyWith mengubah field yang dipilih saja', () {
    final Booking asli = contoh();
    final Booking ubah = asli.copyWith(
      kamar: 'B-01',
      durasiBulan: 12,
      status: StatusBooking.dibatalkan,
    );

    expect(ubah.kamar, 'B-01');
    expect(ubah.durasiBulan, 12);
    expect(ubah.status, StatusBooking.dibatalkan);
    expect(ubah.hargaPerBulan, asli.hargaPerBulan);
    expect(ubah.createdAt, asli.createdAt);
    expect(ubah.total, asli.hargaPerBulan * 12);
  });

  test('copyWith tanpa uid mempertahankan uid lama', () {
    final Booking asli = contoh();
    expect(asli.copyWith(kamar: 'B-01').uid, 'u1');
    expect(asli.copyWith(uid: 'u2').uid, 'u2');
  });

  /// Regresi: booking baru dulu dikirim dengan `uid: ''` sehingga Firestore
  /// menolaknya dengan `permission-denied` (pesan "Akses ditolak…").
  test('denganUid mengisi uid pada payload Firestore', () {
    final Booking baru = Booking(
      id: '',
      uid: '',
      kosId: 'k1',
      namaKos: 'Kos Melati',
      kamar: 'A-03',
      tanggalMasuk: masuk,
      durasiBulan: 3,
      hargaPerBulan: 750000,
      catatan: '',
      status: StatusBooking.aktif,
      createdAt: dibuat,
    );

    final Booking beruid = baru.denganUid('u1');
    expect(beruid.uid, 'u1');
    expect(beruid.kamar, 'A-03');
    // toMap (payload yang dikirim ke Firestore) ikut membawa uid benar.
    expect(beruid.toMap()['uid'], 'u1');
  });
}
