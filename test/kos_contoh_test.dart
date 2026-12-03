import 'package:flutter_test/flutter_test.dart';
import 'package:kosfinder/models/kos.dart';
import 'package:kosfinder/services/kos_service.dart';
import 'package:kosfinder/utils/kos_contoh.dart';
import 'package:kosfinder/utils/lokasi_maps.dart';

void main() {
  group('Data contoh dari Google Maps', () {
    test('8 kos, id unik, tautan place_id, koordinat di Yogyakarta', () {
      expect(KosContoh.daftar, hasLength(8));

      final Set<String> ids = <String>{};
      for (final Map<String, Object?> row in KosContoh.daftar) {
        expect(ids.add(row['id']!.toString()), isTrue);
        final String mapsUrl = row['maps_url']!.toString();
        expect(mapsUrl, contains('maps/place/?q=place_id:ChIJ'));

        final double lat = (row['lat'] as num).toDouble();
        final double lng = (row['lng'] as num).toDouble();
        // Wilayah DIY: lat -8..-7.6, lng 110.2..110.5.
        expect(lat, inInclusiveRange(-8.0, -7.6));
        expect(lng, inInclusiveRange(110.2, 110.5));
      }
    });

    test('nomor telepon yang tersedia valid untuk Telepon/WhatsApp', () {
      final List<Kos> contoh = KosService.daftarKosContoh(ownerId: 'uid-test');

      expect(contoh, hasLength(8));
      final List<Kos> berNomor = contoh
          .where((Kos kos) => kos.telepon.isNotEmpty)
          .toList();

      // B20 dan C30 memang tidak punya nomor publik di Maps.
      expect(berNomor, hasLength(6));
      for (final Kos kos in berNomor) {
        expect(kos.teleponValid, isTrue, reason: '${kos.nama}: ${kos.telepon}');
        expect(kos.teleponBersih, startsWith('08'));
        expect(kos.nomorWhatsApp, startsWith('62'));
      }

      final Kos tanpaNomor = contoh.firstWhere(
        (Kos kos) => kos.telepon.isEmpty,
      );
      expect(tanpaNomor.teleponValid, isFalse);
    });

    test('tautan pin untuk membuka Maps dari data kos bisa dibaca ulang', () {
      for (final Kos kos in KosService.daftarKosContoh(ownerId: 'x')) {
        final String tautan = LokasiMaps.tautanPin(
          kos.lat,
          kos.lng,
          nama: kos.nama,
        );
        final TitikLokasi? titik = LokasiMaps.dariTeks(tautan);
        expect(titik?.lat, closeTo(kos.lat, 1e-9));
        expect(titik?.lng, closeTo(kos.lng, 1e-9));
      }
    });
  });
}
