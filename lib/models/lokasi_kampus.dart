import '../config/app_config.dart';

/// Patokan lokasi aplikasi ("Lokasi kamu" di Beranda).
///
/// Default adalah kampus UNY (lihat [AppConfig.kampus]); pengguna bisa
/// menggantinya ke kampus lain atau titik pilihannya sendiri di Google Maps.
/// Nilai disimpan di SharedPreferences lewat `PrefsService`.
class LokasiKampus {
  const LokasiKampus({
    required this.nama,
    required this.lat,
    required this.lng,
    this.bawaan = false,
  });

  /// Nama yang tampil di header Beranda, mis. "Universitas Gadjah Mada".
  final String nama;
  final double lat;
  final double lng;

  /// True untuk pilihan bawaan (tidak menghitung sebagai "diganti").
  final bool bawaan;

  /// Lokasi bawaan proyek: kampus UNY, Yogyakarta.
  static final LokasiKampus uny = LokasiKampus(
    nama: AppConfig.kampus,
    lat: -7.7712,
    lng: 110.3874,
    bawaan: true,
  );

  /// Pilihan cepat kampus di sekitar Yogyakarta.
  static final List<LokasiKampus> pilihanCepat = <LokasiKampus>[
    uny,
    const LokasiKampus(
      nama: 'Universitas Gadjah Mada',
      lat: -7.7711,
      lng: 110.3778,
    ),
    const LokasiKampus(
      nama: 'Universitas Islam Indonesia',
      lat: -7.6875,
      lng: 110.4132,
    ),
    const LokasiKampus(
      nama: 'Universitas Ahmad Dahlan',
      lat: -7.8387,
      lng: 110.3756,
    ),
    const LokasiKampus(
      nama: 'Universitas Sanata Dharma',
      lat: -7.7773,
      lng: 110.3831,
    ),
  ];

  LokasiKampus copyWith({String? nama, double? lat, double? lng}) {
    return LokasiKampus(
      nama: nama ?? this.nama,
      lat: lat ?? this.lat,
      lng: lng ?? this.lng,
      bawaan: bawaan,
    );
  }

  /// Baris satu untuk disimpan di SharedPreferences.
  String encode() => '$nama|$lat|$lng';

  /// Membaca hasil [encode]; data rusak mengembalikan [uny].
  static LokasiKampus decode(String? teks) {
    if (teks == null || teks.isEmpty) return uny;
    final List<String> bagian = teks.split('|');
    if (bagian.length != 3) return uny;
    final double? lat = double.tryParse(bagian[1]);
    final double? lng = double.tryParse(bagian[2]);
    final String nama = bagian[0].trim();
    if (lat == null || lng == null || nama.isEmpty) return uny;
    return LokasiKampus(nama: nama, lat: lat, lng: lng);
  }

  @override
  String toString() => 'LokasiKampus($nama, $lat, $lng)';
}
