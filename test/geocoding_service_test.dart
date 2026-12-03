import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:kosfinder/models/geo_result.dart';
import 'package:kosfinder/services/geocoding_service.dart';

void main() {
  test('cariAlamat memetakan JSON Nominatim menjadi GeoResult', () async {
    late http.Request requestTertangkap;

    final MockClient client = MockClient((http.Request request) async {
      requestTertangkap = request;
      return http.Response(
        jsonEncode(<Map<String, dynamic>>[
          <String, dynamic>{
            'display_name': 'Universitas Negeri Yogyakarta, Sleman',
            'lat': '-7.771234',
            'lon': '110.388123',
          },
          // Item rusak harus dilewati, bukan menggagalkan semua.
          <String, dynamic>{'display_name': 'Rusak', 'lat': null, 'lon': null},
        ]),
        200,
        headers: <String, String>{'content-type': 'application/json'},
      );
    });

    final GeocodingService service = GeocodingService(client: client);
    final List<GeoResult> hasil = await service.cariAlamat('UNY Yogyakarta');

    expect(hasil, hasLength(1));
    expect(hasil.single.lat, closeTo(-7.771234, 0.000001));

    // Job 11a: endpoint /search dengan parameter format=json & limit.
    expect(requestTertangkap.url.path, '/search');
    expect(requestTertangkap.url.scheme, 'https');
    expect(requestTertangkap.url.queryParameters['format'], 'json');
    expect(requestTertangkap.url.queryParameters['limit'], '5');
    expect(requestTertangkap.headers['User-Agent'], contains('KosFinder'));
  });

  test('status selain 200 melempar GeocodingException berisi status', () async {
    final MockClient client = MockClient((_) async {
      return http.Response('rate limited', 429);
    });

    final GeocodingService service = GeocodingService(client: client);

    await expectLater(
      () => service.cariAlamat('UNY'),
      throwsA(
        isA<GeocodingException>()
            .having((GeocodingException e) => e.statusCode, 'statusCode', 429)
            .having(
              (GeocodingException e) => e.pesan,
              'pesan',
              contains('429'),
            ),
      ),
    );
  });

  test('alamat terlalu pendek ditolak sebelum request', () async {
    var terpanggil = false;
    final GeocodingService service = GeocodingService(
      client: MockClient((_) async {
        terpanggil = true;
        return http.Response('[]', 200);
      }),
    );

    await expectLater(
      () => service.cariAlamat('un'),
      throwsA(isA<GeocodingException>()),
    );
    expect(terpanggil, isFalse);
  });

  test('baseUrl yang salah (mis. http) ditolak karena bukan HTTPS', () async {
    final GeocodingService service = GeocodingService(
      client: MockClient((_) async => http.Response('[]', 200)),
      baseUrl: 'http://nominatim.openstreetmap.org',
    );

    await expectLater(
      () => service.cariAlamat('Karangmalang'),
      throwsA(
        isA<GeocodingException>().having(
          (GeocodingException e) => e.pesan,
          'pesan',
          contains('HTTPS'),
        ),
      ),
    );
  });

  test('dua pencarian beruntun dibatasi minimal 1 detik', () async {
    int jumlahRequest = 0;
    final List<DateTime> waktu = <DateTime>[];

    final GeocodingService service = GeocodingService(
      client: MockClient((_) async {
        jumlahRequest++;
        waktu.add(DateTime.now());
        return http.Response('[]', 200);
      }),
    );

    await service.cariAlamat('Karangmalang, Yogyakarta');
    await service.cariAlamat('Kaliurang KM 5, Yogyakarta');

    expect(jumlahRequest, 2);
    final Duration selisih = waktu[1].difference(waktu[0]);
    expect(selisih.inMilliseconds, greaterThanOrEqualTo(950));
  });
}
