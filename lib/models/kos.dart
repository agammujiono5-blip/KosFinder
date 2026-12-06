import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';

/// Model data satu kos.
///
/// Satu class dipakai untuk tiga sumber data:
/// - Firestore  -> [Kos.fromJson] / [Kos.toMap]
/// - sqflite    -> [Kos.fromDbMap] / [Kos.toDbMap]
/// - objek UI   -> constructor langsung
///
/// Kontak kos memakai [telepon] (hasil scraping Google Maps) dan
/// [mapsUrl] (tautan profil Google Maps) untuk tombol Telepon,
/// WhatsApp, dan Buka di Maps.
class Kos {
  const Kos({
    required this.id,
    required this.nama,
    required this.harga,
    required this.alamat,
    required this.lat,
    required this.lng,
    required this.fasilitas,
    required this.kategori,
    required this.fotoUrl,
    this.telepon = '',
    this.mapsUrl = '',
    required this.ownerId,
    required this.createdAt,
  });

  /// ID dokumen Firestore. String kosong berarti data belum disimpan.
  final String id;
  final String nama;

  /// Harga sewa per bulan dalam rupiah.
  final int harga;
  final String alamat;
  final double lat;
  final double lng;

  /// Contoh: `['WiFi', 'AC', 'Parkir']`. Tipe List dipakai agar mudah
  /// difilter di UI.
  final List<String> fasilitas;

  /// Putra, Putri, atau Campur.
  final String kategori;
  final String fotoUrl;

  /// Nomor HP pemilik kos apa adanya dari Google Maps, mis. `0812-2963-794`.
  final String telepon;

  /// Tautan profil tempat di Google Maps (opsional).
  final String mapsUrl;

  /// UID pemilik kos (Firebase Auth). Dipakai aturan keamanan Firestore.
  final String ownerId;
  final DateTime createdAt;

  /// Nomor telepon hanya berisi digit, `+` dan awalan 0 untuk `tel:`.
  ///
  /// `0812-2963-794` -> `08122963794`; `+62 812-2963-794` -> `+628122963794`.
  String get teleponBersih {
    final String tanpaPemisah = telepon.replaceAll(RegExp(r'[\s\-().]'), '');
    if (tanpaPemisah.isEmpty) return '';
    final StringBuffer hasil = StringBuffer();
    for (int i = 0; i < tanpaPemisah.length; i++) {
      final String c = tanpaPemisah[i];
      if (RegExp(r'\d').hasMatch(c) || (c == '+' && i == 0)) {
        hasil.write(c);
      }
    }
    return hasil.toString().replaceFirst(RegExp(r'^\+62'), '0');
  }

  /// Angka untuk `wa.me` (tanpa `+`, tanpa 0 di depan, memakai kode 62).
  ///
  /// Mengecek panjang: nomor seluler Indonesia 10-13 digit (diawali 08).
  bool get teleponValid {
    final String n = teleponBersih;
    return RegExp(r'^08\d{8,11}$').hasMatch(n);
  }

  String get nomorWhatsApp {
    final String n = teleponBersih;
    if (!n.startsWith('0')) return n;
    return '62${n.substring(1)}';
  }

  /// Membaca dokumen Firestore.
  ///
  /// Nominatim mengirim lat/lon sebagai String, jadi konversi angka dibuat
  /// toleran terhadap String maupun num.
  factory Kos.fromJson(Map<String, dynamic> json) {
    return Kos(
      id: (json['id'] ?? '').toString(),
      nama: (json['nama'] ?? '').toString().trim(),
      harga: _keInt(json['harga']),
      alamat: (json['alamat'] ?? '').toString().trim(),
      lat: _keDouble(json['lat']),
      lng: _keDouble(json['lng']),
      fasilitas: _keDaftarString(json['fasilitas']),
      kategori: _normalisasiKategori(json['kategori']?.toString()),
      fotoUrl: (json['fotoUrl'] ?? '').toString().trim(),
      telepon: (json['telepon'] ?? '').toString().trim(),
      mapsUrl: (json['mapsUrl'] ?? '').toString().trim(),
      ownerId: (json['ownerId'] ?? '').toString(),
      createdAt: _keTanggal(json['createdAt']),
    );
  }

  /// Membaca baris tabel cache sqflite.
  factory Kos.fromDbMap(Map<String, Object?> map) {
    return Kos(
      id: (map['id'] ?? '').toString(),
      nama: (map['nama'] ?? '').toString(),
      harga: _keInt(map['harga']),
      alamat: (map['alamat'] ?? '').toString(),
      lat: _keDouble(map['lat']),
      lng: _keDouble(map['lng']),
      fasilitas: _keDaftarString(map['fasilitas']),
      kategori: _normalisasiKategori(map['kategori']?.toString()),
      fotoUrl: (map['foto_url'] ?? '').toString(),
      telepon: (map['telepon'] ?? '').toString(),
      mapsUrl: (map['maps_url'] ?? '').toString(),
      ownerId: (map['owner_id'] ?? '').toString(),
      createdAt: DateTime.fromMillisecondsSinceEpoch(_keInt(map['created_at'])),
    );
  }

  /// Bentuk dokumen Firestore. `createdAt` disimpan sebagai Timestamp agar
  /// bisa diurutkan langsung di server.
  ///
  /// `id` sengaja TIDAK ditulis: ID dokumen Firestore adalah sumber
  /// kebenaran. Menyimpan `id` di dalam field membuat salinan ID bisa
  /// berbeda dari `doc.id` dan menimpanya saat dokumen dibaca.
  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'nama': nama,
      'harga': harga,
      'alamat': alamat,
      'lat': lat,
      'lng': lng,
      'fasilitas': fasilitas,
      'kategori': kategori,
      'fotoUrl': fotoUrl,
      'telepon': telepon,
      'mapsUrl': mapsUrl,
      'ownerId': ownerId,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }

  /// Bentuk baris sqflite. List fasilitas disimpan sebagai teks JSON karena
  /// sqflite tidak memiliki tipe array.
  Map<String, Object?> toDbMap() {
    return <String, Object?>{
      'id': id,
      'nama': nama,
      'harga': harga,
      'alamat': alamat,
      'lat': lat,
      'lng': lng,
      'fasilitas': jsonEncode(fasilitas),
      'kategori': kategori,
      'foto_url': fotoUrl,
      'telepon': telepon,
      'maps_url': mapsUrl,
      'owner_id': ownerId,
      'created_at': createdAt.millisecondsSinceEpoch,
    };
  }

  Kos copyWith({
    String? id,
    String? nama,
    int? harga,
    String? alamat,
    double? lat,
    double? lng,
    List<String>? fasilitas,
    String? kategori,
    String? fotoUrl,
    String? telepon,
    String? mapsUrl,
    String? ownerId,
    DateTime? createdAt,
  }) {
    return Kos(
      id: id ?? this.id,
      nama: nama ?? this.nama,
      harga: harga ?? this.harga,
      alamat: alamat ?? this.alamat,
      lat: lat ?? this.lat,
      lng: lng ?? this.lng,
      fasilitas: fasilitas ?? this.fasilitas,
      kategori: kategori ?? this.kategori,
      fotoUrl: fotoUrl ?? this.fotoUrl,
      telepon: telepon ?? this.telepon,
      mapsUrl: mapsUrl ?? this.mapsUrl,
      ownerId: ownerId ?? this.ownerId,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  String toString() => 'Kos($id, $nama, $harga)';
}

/// Mengubah nilai apa pun menjadi int tanpa melempar error.
int _keInt(Object? nilai, {int fallback = 0}) {
  if (nilai == null) return fallback;
  if (nilai is int) return nilai;
  if (nilai is num) return nilai.toInt();
  final String bersih = nilai.toString().replaceAll(RegExp(r'[^0-9\-]'), '');
  return int.tryParse(bersih) ?? fallback;
}

/// Mengubah nilai apa pun menjadi double. Koma desimal diterima.
double _keDouble(Object? nilai, {double fallback = 0}) {
  if (nilai == null) return fallback;
  if (nilai is num) return nilai.toDouble();
  final String teks = nilai.toString().trim().replaceAll(',', '.');
  return double.tryParse(teks) ?? fallback;
}

/// Menerima Timestamp Firestore, milidetik, ISO string, atau null.
DateTime _keTanggal(Object? nilai) {
  if (nilai is Timestamp) return nilai.toDate();
  if (nilai is DateTime) return nilai;
  if (nilai is int) {
    // Angka di bawah 10^12 dianggap detik, bukan milidetik.
    return nilai < 1000000000000
        ? DateTime.fromMillisecondsSinceEpoch(nilai * 1000)
        : DateTime.fromMillisecondsSinceEpoch(nilai);
  }
  if (nilai is String) {
    return DateTime.tryParse(nilai) ?? DateTime.now();
  }
  return DateTime.now();
}

/// Fasilitas bisa berupa List (Firestore) atau teks JSON/CSV (sqflite).
List<String> _keDaftarString(Object? nilai) {
  if (nilai == null) return const <String>[];
  if (nilai is List) {
    return nilai
        .map((dynamic item) => item.toString().trim())
        .where((String item) => item.isNotEmpty)
        .toList(growable: false);
  }
  final String teks = nilai.toString().trim();
  if (teks.startsWith('[')) {
    try {
      final dynamic hasil = jsonDecode(teks);
      if (hasil is List) {
        return hasil
            .map((dynamic item) => item.toString().trim())
            .where((String item) => item.isNotEmpty)
            .toList(growable: false);
      }
    } catch (_) {
      // Abaikan dan coba pisah dengan koma di bawah.
    }
  }
  return teks
      .split(',')
      .map((String item) => item.trim())
      .where((String item) => item.isNotEmpty)
      .toList(growable: false);
}

String _normalisasiKategori(String? nilai) {
  switch ((nilai ?? '').trim().toLowerCase()) {
    case 'putra':
      return 'Putra';
    case 'putri':
      return 'Putri';
    case 'campur':
      return 'Campur';
    default:
      return 'Campur';
  }
}
