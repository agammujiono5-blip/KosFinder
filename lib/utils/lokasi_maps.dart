/// Satu titik lokasi hasil pembacaan tautan/pin Google Maps.
class TitikLokasi {
  const TitikLokasi({required this.lat, required this.lng});

  final double lat;
  final double lng;

  /// Teks koordinat untuk ditampilkan di form.
  String get koordinat =>
      '${lat.toStringAsFixed(6)}, ${lng.toStringAsFixed(6)}';
}

/// Membaca koordinat dari teks yang ditempel pengguna.
///
/// Format yang didukung (semuanya bisa disalin dari Google Maps):
/// - `-7.7712, 110.3893` (lat,lng biasa)
/// - `geo:-7.7712,110.3893?q=Kos`
/// - `https://maps.google.com/?q=-7.7712,110.3893`
/// - `.../@-7.7712,110.3893,17z`
/// - `...!3d-7.7712!4d110.3893` (tautan "Bagikan" dari aplikasi Maps)
/// - `.../search/-7.7712,+110.3893`
///
/// Mengembalikan null bila tidak ada pasangan koordinat yang sah.
/// Lintang 0 ditolak karena pasangan seperti "110.38,17" (bujur, zoom)
/// sering muncul di tautan Maps dan bukan titik kos di Indonesia.
/// Fungsi murni (tanpa I/O) sehingga mudah diuji.
class LokasiMaps {
  LokasiMaps._();

  static final RegExp _polaLokasi = RegExp(
    r'(-?\d{1,3}(?:\.\d+)?)\s*[,;]\s*(\d{1,3}(?:\.\d+)?)',
  );

  /// Mengambil pasangan pertama yang berupa lintang (-90..90) dan bujur
  /// (-180..180), lalu memastikan jalurnya masuk akal.
  static TitikLokasi? dariTeks(String teks) {
    if (teks.trim().isEmpty) return null;

    // Decode tautan lebih dulu: query di URL berisi `%2C` dan bukan koma.
    String bersih = teks.trim();
    try {
      bersih = Uri.decodeFull(bersih);
    } catch (_) {
      // Teks tidak ter-encode; pakai apa adanya.
    }

    // 1. Pola !3d<lat>!4d<lng> (paling akurat, dipakai tautan Maps).
    final RegExp polaPin = RegExp(r'!3d(-?\d+(?:\.\d+)?)!4d(-?\d+(?:\.\d+)?)');
    final RegExpMatch? pin = polaPin.firstMatch(bersih);
    if (pin != null) {
      final TitikLokasi? hasil = _buat(pin.group(1), pin.group(2));
      if (hasil != null) return hasil;
    }

    // 2. Pasangan angka pertama yang sah (lat,lng atau @lat,lng).
    final List<TitikLokasi> kandidat = <TitikLokasi>[];
    for (final RegExpMatch cocok in _polaLokasi.allMatches(bersih)) {
      final TitikLokasi? hasil = _buat(cocok.group(1), cocok.group(2));
      if (hasil != null) kandidat.add(hasil);
    }
    if (kandidat.isEmpty) return null;

    // Tautan tanpa !3d/!4d kadang memuat dua koordinat (pusat peta dan titik
    // pin). Pilih yang paling masuk akal: lintang bukan 0 dan paling
    // "spesifik" (banyak angka desimal), lalu yang pertama.
    kandidat.sort((TitikLokasi a, TitikLokasi b) {
      final int desimalA = _jumlahDesimal(a.lat);
      final int desimalB = _jumlahDesimal(b.lat);
      return desimalB.compareTo(desimalA);
    });
    return kandidat.first;
  }

  /// Membuat tautan pin Google Maps yang bisa dibuka di aplikasi Maps.
  ///
  /// Hanya koordinat yang dibawa (di-encode agar koma menjadi `%2C`) dan
  /// dapat dibaca ulang oleh [dariTeks]. [nama] diterima supaya pemanggil
  /// bisa memakai tanda tangan yang sama, tetapi tidak dipakai di URL karena
  /// query teks bebas akan "dimakan" Maps saat memilih tempat.
  static String tautanPin(double lat, double lng, {String? nama}) {
    final String query = Uri.encodeComponent('$lat,$lng');
    return 'https://www.google.com/maps/search/?api=1&query=$query';
  }

  static int _jumlahDesimal(double nilai) {
    final String teks = nilai.toString();
    final int titik = teks.indexOf('.');
    return titik < 0 ? 0 : teks.length - titik - 1;
  }

  static TitikLokasi? _buat(String? lat, String? lng) {
    final double? a = double.tryParse(lat ?? '');
    final double? b = double.tryParse(lng ?? '');
    if (a == null || b == null) return null;
    if (a.abs() > 90 || b.abs() > 180) return null;
    // Projek ini di Yogyakarta: lintang 0 berarti pasangan angka salah
    // (zoom, id objek, dsb.), bukan titik kos.
    if (a.abs() < 0.0001) return null;
    return TitikLokasi(lat: a, lng: b);
  }
}
