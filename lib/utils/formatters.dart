import 'package:intl/intl.dart';

/// Kumpulan format tampilan agar tidak ditulis berulang di tiap layar.
class Formatters {
  Formatters._();

  static final NumberFormat _rupiah = NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp ',
    decimalDigits: 0,
  );
  static final DateFormat _tanggal = DateFormat('d MMM yyyy', 'id_ID');

  /// 1200000 -> "Rp 1.200.000"
  static String rupiah(num nilai) => _rupiah.format(nilai);

  /// 1200000 -> "Rp 1,2 jt" untuk badge sempit.
  static String rupiahSingkat(num nilai) {
    if (nilai >= 1000000) {
      final double juta = nilai / 1000000;
      final String teks = juta == juta.roundToDouble()
          ? juta.toStringAsFixed(0)
          : juta.toStringAsFixed(1).replaceAll('.', ',');
      return 'Rp $teks jt';
    }
    if (nilai >= 1000) {
      return 'Rp ${(nilai / 1000).round()} rb';
    }
    return rupiah(nilai);
  }

  /// "1.200.000" -> 1200000. Null/kosong -> null.
  static int? parseHarga(String? teks) {
    if (teks == null) return null;
    final String bersih = teks.replaceAll(RegExp(r'[^0-9]'), '');
    if (bersih.isEmpty) return null;
    return int.tryParse(bersih);
  }

  static String tanggal(DateTime nilai) => _tanggal.format(nilai);

  /// "3 hari lalu" untuk daftar kos saya.
  static String tanggalRelatif(DateTime nilai) {
    final Duration selisih = DateTime.now().difference(nilai);
    if (selisih.inMinutes < 1) return 'Baru saja';
    if (selisih.inHours < 1) return '${selisih.inMinutes} menit lalu';
    if (selisih.inDays < 1) return '${selisih.inHours} jam lalu';
    if (selisih.inDays < 30) return '${selisih.inDays} hari lalu';
    return tanggal(nilai);
  }

  /// Nama file/slug sederhana dari teks bebas.
  static String slug(String teks) {
    return teks
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
        .replaceAll(RegExp(r'^-+|-+$'), '');
  }
}
