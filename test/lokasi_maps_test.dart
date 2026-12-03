import 'package:flutter_test/flutter_test.dart';
import 'package:kosfinder/models/lokasi_kampus.dart';
import 'package:kosfinder/utils/lokasi_maps.dart';

void main() {
  group('LokasiMaps.dariTeks', () {
    test('membaca lat,lng biasa', () {
      final TitikLokasi? titik = LokasiMaps.dariTeks('-7.7712, 110.3893');
      expect(titik, isNotNull);
      expect(titik!.lat, closeTo(-7.7712, 1e-9));
      expect(titik.lng, closeTo(110.3893, 1e-9));
    });

    test('membaca URI geo: dan tautan @lat,lng', () {
      final TitikLokasi? geo = LokasiMaps.dariTeks('-7.7712,110.3893?q=Kos');
      expect(geo?.lat, closeTo(-7.7712, 1e-9));

      final TitikLokasi? tautan = LokasiMaps.dariTeks(
        'https://www.google.com/maps/place/Kos/@-7.7712,110.3893,17z',
      );
      expect(tautan?.lng, closeTo(110.3893, 1e-9));
    });

    test('membaca tautan Bagikan Maps (!3d..!4d..)', () {
      final TitikLokasi? titik = LokasiMaps.dariTeks(
        'https://www.google.com/maps/place/Kos+A/data=!4m6!3m5!1s0x0:0x0'
        '!8m2!3d-7.771234!4d110.389876',
      );
      expect(titik?.lat, closeTo(-7.771234, 1e-9));
      expect(titik?.lng, closeTo(110.389876, 1e-9));
    });

    test('mengabaikan pasangan angka tidak masuk akal (lat 0)', () {
      // (0, 110.3893) dan (0,0) bukan titik kos; harus ditolak.
      expect(LokasiMaps.dariTeks('0,110.3893'), isNull);
      // (-0.5, 110.5) masih sah, jadi lat 0 di tengah bukan titik.
      expect(LokasiMaps.dariTeks('0.0,110.5'), isNull);
      expect(LokasiMaps.dariTeks('0,0'), isNull);
      // Tanpa titik sah, teks singkat tautan pendek juga null.
      expect(LokasiMaps.dariTeks('https://maps.app.goo.gl/abcDEF123'), isNull);
    });

    test(
      'tautan dengan dua koordinat memilih yang desimalnya paling akurat',
      () {
        // Tautan /@../17z berisi "110" (zoom) dan koordinat lengkap.
        final TitikLokasi? titik = LokasiMaps.dariTeks(
          'https://www.google.com/maps/place/Kos/@-7.7712,110.3893,17z/data=x',
        );
        expect(titik?.lat, closeTo(-7.7712, 1e-9));
        expect(titik?.lng, closeTo(110.3893, 1e-9));
      },
    );

    test('mengembalikan null untuk teks tanpa koordinat', () {
      expect(LokasiMaps.dariTeks(''), isNull);
      expect(LokasiMaps.dariTeks('Karangmalang, Yogyakarta'), isNull);
    });

    test('tautan pin dapat dibaca ulang', () {
      final String tautan = LokasiMaps.tautanPin(
        -7.7712,
        110.3893,
        nama: 'Kos Melati',
      );
      expect(tautan, contains('api=1'));
      final TitikLokasi? titik = LokasiMaps.dariTeks(tautan);
      expect(titik?.lat, closeTo(-7.7712, 1e-9));
      expect(titik?.lng, closeTo(110.3893, 1e-9));
    });
  });

  group('LokasiKampus', () {
    test('encode/decode tetap sama', () {
      const LokasiKampus asal = LokasiKampus(
        nama: 'Universitas Gadjah Mada',
        lat: -7.7711,
        lng: 110.3778,
      );
      final LokasiKampus hasil = LokasiKampus.decode(asal.encode());

      expect(hasil.nama, asal.nama);
      expect(hasil.lat, closeTo(asal.lat, 1e-9));
      expect(hasil.lng, closeTo(asal.lng, 1e-9));
    });

    test('data rusak/kosong kembali ke lokasi bawaan UNY', () {
      expect(LokasiKampus.decode(null).nama, LokasiKampus.uny.nama);
      expect(LokasiKampus.decode('rusak||').nama, LokasiKampus.uny.nama);
      expect(LokasiKampus.uny.bawaan, isTrue);
    });
  });
}
