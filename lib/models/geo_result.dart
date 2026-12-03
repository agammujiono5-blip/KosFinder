/// Satu hasil pencarian alamat dari Nominatim.
///
/// Nominatim mengirim `lat` dan `lon` sebagai **String**, jadi angka
/// dikonversi dengan `double.parse` dan nilai null ditolak.
class GeoResult {
  const GeoResult({
    required this.displayName,
    required this.lat,
    required this.lon,
  });

  /// Nama tempat lengkap dari Nominatim (`display_name`).
  final String displayName;
  final double lat;
  final double lon;

  factory GeoResult.fromJson(Map<String, dynamic> json) {
    final String nama = (json['display_name'] ?? '').toString().trim();
    if (nama.isEmpty) {
      throw const FormatException('display_name kosong');
    }

    final double? lintang = _parseKoordinat(json['lat']);
    final double? bujur = _parseKoordinat(json['lon']);
    if (lintang == null || bujur == null) {
      throw const FormatException('Koordinat lat/lon tidak valid');
    }

    return GeoResult(displayName: nama, lat: lintang, lon: bujur);
  }

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'display_name': displayName,
      'lat': lat,
      'lon': lon,
    };
  }

  /// Teks koordinat untuk ditampilkan di form/detail.
  String get koordinat =>
      '${lat.toStringAsFixed(5)}, ${lon.toStringAsFixed(5)}';
}

double? _parseKoordinat(Object? nilai) {
  if (nilai == null) return null;
  if (nilai is num) return nilai.toDouble();
  final String teks = nilai.toString().trim();
  if (teks.isEmpty) return null;
  return double.tryParse(teks);
}
