import 'dart:convert';

/// Model filter yang dipakai Beranda, halaman Filter, dan disimpan di
/// SharedPreferences sebagai JSON.
class KosFilter {
  const KosFilter({
    this.minHarga = 0,
    this.maxHarga = 5000000,
    this.fasilitas = const <String>{},
    this.kategori = 'Semua',
  });

  static const double hargaMinimum = 0;
  static const double hargaMaksimum = 5000000;

  /// Daftar fasilitas yang bisa dipilih (List dipakai di UI FilterChip).
  static const List<String> pilihanFasilitas = <String>[
    'WiFi',
    'AC',
    'Kamar mandi dalam',
    'Parkir',
    'Dapur',
  ];

  static const List<String> pilihanKategori = <String>[
    'Semua',
    'Putra',
    'Putri',
    'Campur',
  ];

  final double minHarga;
  final double maxHarga;

  /// Set dipakai agar pengecekan `contains` cepat dan tidak duplikat.
  final Set<String> fasilitas;
  final String kategori;

  /// Apakah ada filter yang aktif (selain nilai bawaan).
  bool get aktif =>
      minHarga > hargaMinimum ||
      maxHarga < hargaMaksimum ||
      fasilitas.isNotEmpty ||
      kategori != 'Semua';

  /// Jumlah filter aktif, ditampilkan sebagai badge di tombol filter.
  ///
  /// Fasilitas dihitung satu kelompok (bukan per chip) supaya angka badge
  /// mudah dipahami pengguna.
  int get jumlahAktif {
    int jumlah = 0;
    if (minHarga > hargaMinimum || maxHarga < hargaMaksimum) jumlah++;
    if (fasilitas.isNotEmpty) jumlah++;
    if (kategori != 'Semua') jumlah++;
    return jumlah;
  }

  /// Menyaring daftar kos. Logika sederhana agar mudah dijelaskan:
  /// harga harus di rentang, kategori cocok, dan SEMUA fasilitas terpilih
  /// harus dimiliki kos.
  List<T> terapkan<T>(List<T> data, {required KosView<T> view}) {
    return data
        .where((T item) {
          final int harga = view.harga(item);
          if (harga < minHarga || harga > maxHarga) return false;

          if (kategori != 'Semua' && view.kategori(item) != kategori) {
            return false;
          }

          if (fasilitas.isNotEmpty) {
            final List<String> dimiliki = view.fasilitas(item);
            if (!fasilitas.every(dimiliki.contains)) return false;
          }

          return true;
        })
        .toList(growable: false);
  }

  KosFilter copyWith({
    double? minHarga,
    double? maxHarga,
    Set<String>? fasilitas,
    String? kategori,
  }) {
    return KosFilter(
      minHarga: minHarga ?? this.minHarga,
      maxHarga: maxHarga ?? this.maxHarga,
      fasilitas: fasilitas ?? this.fasilitas,
      kategori: kategori ?? this.kategori,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'minHarga': minHarga,
      'maxHarga': maxHarga,
      'fasilitas': fasilitas.toList(),
      'kategori': kategori,
    };
  }

  factory KosFilter.fromJson(Map<String, dynamic> json) {
    double bacaAngka(Object? nilai, double bawaan) {
      if (nilai is num) return nilai.toDouble();
      return double.tryParse(nilai?.toString() ?? '') ?? bawaan;
    }

    final List<String> daftar = (json['fasilitas'] is List)
        ? (json['fasilitas'] as List)
              .map((dynamic item) => item.toString())
              .toList()
        : <String>[];

    return KosFilter(
      minHarga: bacaAngka(json['minHarga'], hargaMinimum),
      maxHarga: bacaAngka(json['maxHarga'], hargaMaksimum),
      fasilitas: daftar.toSet(),
      kategori: pilihanKategori.contains(json['kategori'])
          ? json['kategori'] as String
          : 'Semua',
    );
  }

  /// Simpan ke teks JSON untuk SharedPreferences.
  String encode() => jsonEncode(toJson());

  static KosFilter decode(String? teks) {
    if (teks == null || teks.isEmpty) return const KosFilter();
    try {
      return KosFilter.fromJson(jsonDecode(teks) as Map<String, dynamic>);
    } catch (_) {
      return const KosFilter();
    }
  }
}

/// Cara filter membaca nilai dari objek apa pun tanpa mengikat model.
///
/// Dipakai agar [KosFilter.terapkan] bisa diuji dengan Map sederhana juga.
class KosView<T> {
  const KosView({
    required this.harga,
    required this.kategori,
    required this.fasilitas,
  });

  final int Function(T) harga;
  final String Function(T) kategori;
  final List<String> Function(T) fasilitas;
}
