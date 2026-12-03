import 'package:flutter_test/flutter_test.dart';
import 'package:kosfinder/models/kos.dart';
import 'package:kosfinder/services/deep_link_service.dart';
import 'package:kosfinder/services/intent_result.dart';
import 'package:kosfinder/services/intent_service.dart';

void main() {
  group('DeepLinkService.kosIdDariUri (Job 7e)', () {
    test('skema kustom kosfinder://kos/<id>', () {
      expect(
        DeepLinkService.kosIdDariUri(Uri.parse('kosfinder://kos/seed-01')),
        'seed-01',
      );
    });

    test('HTTPS https://kosfinder.app/kos/<id>', () {
      expect(
        DeepLinkService.kosIdDariUri(
          Uri.parse('https://kosfinder.app/kos/AbC123_x-y'),
        ),
        'AbC123_x-y',
      );
    });

    test('menolak host/path salah dan karakter mencurigakan', () {
      expect(
        DeepLinkService.kosIdDariUri(Uri.parse('https://contoh.com/kos/1')),
        isNull,
      );
      expect(
        DeepLinkService.kosIdDariUri(
          Uri.parse('https://kosfinder.app/profil/1'),
        ),
        isNull,
      );
      expect(
        DeepLinkService.kosIdDariUri(Uri.parse('kosfinder://kos/?q=1')),
        isNull,
      );
      expect(
        DeepLinkService.kosIdDariUri(Uri.parse('kosfinder://lain/seed-01')),
        isNull,
      );
    });
  });

  group('IntentService (Job 7)', () {
    test('URI geo memakai koordinat geocoding', () {
      final IntentService intent = IntentService();
      final Uri uri = intent.uriLokasi(_kos());

      expect(uri.scheme, 'geo');
      expect(uri.path, '-7.771200,110.389300');
      expect(uri.queryParameters['q'], 'Kos Melati');
    });

    test('teks bagikan memuat nama, harga, alamat, dan link peta', () {
      final IntentService intent = IntentService();
      final String teks = intent.teksBagikan(_kos());

      expect(teks, contains('Kos Melati'));
      expect(teks, contains('Rp 850.000'));
      expect(teks, contains('Jl. Karangmalang'));
      expect(teks, contains('0812-2963-794'));
      expect(teks, contains('google.com/maps'));
    });

    test('URI telepon memakai nomor bersih', () {
      final IntentService intent = IntentService();
      final Uri? uri = intent.uriTelepon(_kos());

      expect(uri, isNotNull);
      expect(uri!.scheme, 'tel');
      expect(uri.path, '08122963794');
    });

    test('URI WhatsApp memakai kode 62 dan pesan pembuka', () {
      final IntentService intent = IntentService();
      final Uri? uri = intent.uriWhatsApp(_kos());

      expect(uri, isNotNull);
      expect(uri!.host, 'wa.me');
      expect(uri.path, '/628122963794');
      expect(uri.queryParameters['text'], contains('Kos Melati'));
    });

    test(
      'tanpa nomor valid tidak membuat URI dan gagal dengan pesan',
      () async {
        final IntentService intent = IntentService();
        final Kos tanpaNomor = _kos().copyWith(telepon: '');

        expect(intent.uriTelepon(tanpaNomor), isNull);
        expect(intent.uriWhatsApp(tanpaNomor), isNull);

        final IntentResult hasil = await intent.bukaTelepon(tanpaNomor);
        expect(hasil.berhasil, isFalse);
        expect(hasil.pesan, contains('belum tersedia'));
      },
    );
  });
}

Kos _kos() {
  return Kos(
    id: 'seed-01',
    nama: 'Kos Melati',
    harga: 850000,
    alamat: 'Jl. Karangmalang No. 12',
    lat: -7.7712,
    lng: 110.3893,
    fasilitas: const <String>['WiFi'],
    kategori: 'Putri',
    fotoUrl: '',
    telepon: '0812-2963-794',
    ownerId: 'uid',
    createdAt: DateTime(2026),
  );
}
