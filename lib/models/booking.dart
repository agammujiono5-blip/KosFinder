import 'package:cloud_firestore/cloud_firestore.dart';

/// Status sebuah pemesanan kos.
enum StatusBooking {
  aktif,
  selesai,
  dibatalkan;

  /// Label yang ditampilkan di UI.
  String get label {
    switch (this) {
      case StatusBooking.aktif:
        return 'Aktif';
      case StatusBooking.selesai:
        return 'Selesai';
      case StatusBooking.dibatalkan:
        return 'Dibatalkan';
    }
  }

  /// Nilai yang disimpan di Firestore / sqflite.
  String get kode => name;

  static StatusBooking dariKode(Object? nilai) {
    switch (nilai?.toString()) {
      case 'selesai':
        return StatusBooking.selesai;
      case 'dibatalkan':
        return StatusBooking.dibatalkan;
      default:
        return StatusBooking.aktif;
    }
  }
}

/// Model satu pemesanan (booking) kos.
///
/// Disimpan di `users/{uid}/bookings/{id}` pada Firestore dan dicache di
/// tabel `bookings` sqflite. Setiap pengguna hanya mengelola bookingnya
/// sendiri (lihat `firestore.rules`).
class Booking {
  const Booking({
    required this.id,
    required this.uid,
    required this.kosId,
    required this.namaKos,
    required this.kamar,
    required this.tanggalMasuk,
    required this.durasiBulan,
    required this.hargaPerBulan,
    required this.catatan,
    required this.status,
    required this.createdAt,
  });

  /// ID dokumen Firestore. String kosong berarti belum tersimpan.
  final String id;

  /// UID pemilik booking (pengguna yang memesan).
  final String uid;

  final String kosId;
  final String namaKos;

  /// Nomor kamar yang dipesan, mis. `A-03`.
  final String kamar;

  final DateTime tanggalMasuk;

  /// Lama sewa dalam bulan (minimal 1).
  final int durasiBulan;

  /// Harga sewa per bulan saat booking dibuat (agar riwayat tidak berubah
  /// ketika harga kos diperbarui).
  final int hargaPerBulan;

  final String catatan;
  final StatusBooking status;
  final DateTime createdAt;

  /// Total biaya sewa = harga per bulan × durasi.
  int get total => hargaPerBulan * durasiBulan;

  factory Booking.fromJson(Map<String, dynamic> json) {
    return Booking(
      id: (json['id'] ?? '').toString(),
      uid: (json['uid'] ?? '').toString(),
      kosId: (json['kosId'] ?? '').toString(),
      namaKos: (json['namaKos'] ?? '').toString(),
      kamar: (json['kamar'] ?? '').toString(),
      tanggalMasuk: _keTanggal(json['tanggalMasuk']),
      durasiBulan: _keInt(json['durasiBulan'], 1),
      hargaPerBulan: _keInt(json['hargaPerBulan'], 0),
      catatan: (json['catatan'] ?? '').toString(),
      status: StatusBooking.dariKode(json['status']),
      createdAt: _keTanggal(json['createdAt']),
    );
  }

  /// Salinan dengan uid diisi.
  ///
  /// Wajib dipakai sebelum menulis ke Firestore: aturan keamanan menolak
  /// dokumen yang `uid`-nya tidak sama dengan `request.auth.uid`, dan
  /// `permission-denied` yang muncul sulit dilacak bila uid kosong.
  Booking denganUid(String uidBaru) => copyWith(uid: uidBaru);

  /// Bentuk dokumen Firestore. `id` tidak disimpan karena `doc.id` adalah
  /// sumber kebenaran.
  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'uid': uid,
      'kosId': kosId,
      'namaKos': namaKos,
      'kamar': kamar,
      'tanggalMasuk': Timestamp.fromDate(tanggalMasuk),
      'durasiBulan': durasiBulan,
      'hargaPerBulan': hargaPerBulan,
      'catatan': catatan,
      'status': status.kode,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }

  /// Bentuk baris sqflite (tanggal disimpan sebagai epoch milidetik).
  Map<String, Object?> toDbMap() {
    return <String, Object?>{
      'id': id,
      'uid': uid,
      'kos_id': kosId,
      'nama_kos': namaKos,
      'kamar': kamar,
      'tanggal_masuk': tanggalMasuk.millisecondsSinceEpoch,
      'durasi_bulan': durasiBulan,
      'harga_per_bulan': hargaPerBulan,
      'catatan': catatan,
      'status': status.kode,
      'created_at': createdAt.millisecondsSinceEpoch,
    };
  }

  factory Booking.fromDbMap(Map<String, Object?> map) {
    return Booking(
      id: (map['id'] ?? '').toString(),
      uid: (map['uid'] ?? '').toString(),
      kosId: (map['kos_id'] ?? '').toString(),
      namaKos: (map['nama_kos'] ?? '').toString(),
      kamar: (map['kamar'] ?? '').toString(),
      tanggalMasuk: _keTanggal(map['tanggal_masuk']),
      durasiBulan: _keInt(map['durasi_bulan'], 1),
      hargaPerBulan: _keInt(map['harga_per_bulan'], 0),
      catatan: (map['catatan'] ?? '').toString(),
      status: StatusBooking.dariKode(map['status']),
      createdAt: _keTanggal(map['created_at']),
    );
  }

  Booking copyWith({
    String? id,
    String? uid,
    String? kamar,
    DateTime? tanggalMasuk,
    int? durasiBulan,
    String? catatan,
    StatusBooking? status,
  }) {
    return Booking(
      id: id ?? this.id,
      uid: uid ?? this.uid,
      kosId: kosId,
      namaKos: namaKos,
      kamar: kamar ?? this.kamar,
      tanggalMasuk: tanggalMasuk ?? this.tanggalMasuk,
      durasiBulan: durasiBulan ?? this.durasiBulan,
      hargaPerBulan: hargaPerBulan,
      catatan: catatan ?? this.catatan,
      status: status ?? this.status,
      createdAt: createdAt,
    );
  }

  /// Menerima Timestamp Firestore, epoch (int/num), atau ISO string.
  static DateTime _keTanggal(Object? nilai) {
    if (nilai is Timestamp) return nilai.toDate();
    if (nilai is num) {
      return DateTime.fromMillisecondsSinceEpoch(nilai.toInt());
    }
    if (nilai is String && nilai.isNotEmpty) {
      return DateTime.tryParse(nilai) ?? DateTime.now();
    }
    return DateTime.now();
  }

  static int _keInt(Object? nilai, int bawaan) {
    if (nilai is num) return nilai.toInt();
    return int.tryParse(nilai?.toString() ?? '') ?? bawaan;
  }
}
