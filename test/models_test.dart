import 'package:flutter_test/flutter_test.dart';
import 'package:kosfinder/models/geo_result.dart';
import 'package:kosfinder/models/kos.dart';
import 'package:kosfinder/models/kos_filter.dart';

void main() {
  group('Kos', () {
    test('fromJson membaca lat/lon bertipe String dari Firestore', () {
      final Kos kos = Kos.fromJson(<String, dynamic>{
        'id': 'abc',
        'nama': 'Kos Melati',
        'harga': 850000,
        'alamat': 'Jl. Karangmalang',
        'lat': '-7.7712',
        'lng': '110.3893',
        'fasilitas': <String>['WiFi', 'AC'],
        'kategori': 'putri',
        'fotoUrl': '',
        'telepon': '0812-2963-794',
        'ownerId': 'uid-1',
      });

      expect(kos.lat, closeTo(-7.7712, 0.00001));
      expect(kos.lng, closeTo(110.3893, 0.00001));
      expect(kos.kategori, 'Putri');
      expect(kos.fasilitas, <String>['WiFi', 'AC']);
      expect(kos.teleponBersih, '08122963794');
      expect(kos.teleponValid, isTrue);
      expect(kos.nomorWhatsApp, '628122963794');
    });

    test('nomor +62 dan nomor tidak valid', () {
      final Kos internasional = Kos.fromJson(<String, dynamic>{
        'telepon': '+62 812-2963-794',
      });
      expect(internasional.teleponBersih, '08122963794');

      final Kos kosong = Kos.fromJson(<String, dynamic>{'telepon': ''});
      expect(kosong.teleponBersih, isEmpty);
      expect(kosong.teleponValid, isFalse);

      final Kos pendek = Kos.fromJson(<String, dynamic>{
        'telepon': '0811-250-171',
      });
      expect(pendek.teleponValid, isTrue);
      expect(pendek.nomorWhatsApp, '62811250171');
    });

    test('toMap -> fromJson tetap konsisten', () {
      final Kos asal = Kos(
        id: 'x1',
        nama: 'Kos A',
        harga: 1000000,
        alamat: 'Jl. Colombo',
        lat: -7.77,
        lng: 110.38,
        fasilitas: const <String>['Parkir'],
        kategori: 'Campur',
        fotoUrl: '',
        telepon: '0812-2963-794',
        mapsUrl: 'https://www.google.com/maps/search/?api=1&query=x',
        ownerId: 'uid',
        createdAt: DateTime(2026, 1, 2),
      );

      final Kos hasil = Kos.fromJson(asal.toMap());
      expect(hasil.nama, asal.nama);
      expect(hasil.harga, asal.harga);
      expect(hasil.fasilitas, asal.fasilitas);
      expect(hasil.telepon, '0812-2963-794');
      expect(
        hasil.mapsUrl,
        'https://www.google.com/maps/search/?api=1&query=x',
      );
    });

    test('toDbMap menyimpan fasilitas sebagai JSON dan bisa dibaca ulang', () {
      final Kos asal = Kos(
        id: 'x2',
        nama: 'Kos B',
        harga: 700000,
        alamat: 'Jl. Affandi',
        lat: -7.78,
        lng: 110.39,
        fasilitas: const <String>['WiFi', 'Dapur'],
        kategori: 'Putra',
        fotoUrl: '',
        telepon: '0812-2963-794',
        ownerId: 'uid',
        createdAt: DateTime(2026, 3, 4),
      );

      final Map<String, Object?> baris = asal.toDbMap();
      expect(baris['fasilitas'], isA<String>());

      final Kos hasil = Kos.fromDbMap(baris);
      expect(hasil.fasilitas, asal.fasilitas);
      expect(hasil.createdAt, asal.createdAt);
    });
  });

  group('GeoResult', () {
    test('mengubah lat/lon String menjadi double', () {
      final GeoResult hasil = GeoResult.fromJson(<String, dynamic>{
        'display_name': 'Universitas Negeri Yogyakarta, Sleman',
        'lat': '-7.771234',
        'lon': '110.388123',
      });

      expect(hasil.lat, closeTo(-7.771234, 0.000001));
      expect(hasil.lon, closeTo(110.388123, 0.000001));
    });

    test('menolak koordinat null', () {
      expect(
        () => GeoResult.fromJson(<String, dynamic>{
          'display_name': 'Tanpa koordinat',
          'lat': null,
          'lon': null,
        }),
        throwsFormatException,
      );
    });
  });

  group('KosFilter', () {
    final List<Kos> data = <Kos>[
      _kos('1', 600000, 'Putra', <String>['WiFi']),
      _kos('2', 1200000, 'Putri', <String>['WiFi', 'AC', 'Parkir']),
      _kos('3', 2000000, 'Campur', <String>['AC', 'Dapur']),
    ];

    final KosView<Kos> view = KosView<Kos>(
      harga: (Kos kos) => kos.harga,
      kategori: (Kos kos) => kos.kategori,
      fasilitas: (Kos kos) => kos.fasilitas,
    );

    test('menyaring berdasarkan rentang harga', () {
      const KosFilter filter = KosFilter(minHarga: 700000, maxHarga: 1500000);
      final List<Kos> hasil = filter.terapkan<Kos>(data, view: view);

      expect(hasil.map((Kos e) => e.id), <String>['2']);
    });

    test('menyaring kategori dan fasilitas sekaligus', () {
      const KosFilter filter = KosFilter(
        kategori: 'Putri',
        fasilitas: <String>{'AC', 'Parkir'},
      );
      final List<Kos> hasil = filter.terapkan<Kos>(data, view: view);

      expect(hasil.single.id, '2');
      expect(filter.jumlahAktif, 2);
    });

    test('encode/decode filter tetap sama', () {
      const KosFilter asal = KosFilter(
        minHarga: 500000,
        maxHarga: 900000,
        fasilitas: <String>{'WiFi', 'Dapur'},
        kategori: 'Campur',
      );

      final KosFilter hasil = KosFilter.decode(asal.encode());
      expect(hasil.minHarga, asal.minHarga);
      expect(hasil.maxHarga, asal.maxHarga);
      expect(hasil.fasilitas, asal.fasilitas);
      expect(hasil.kategori, asal.kategori);
    });
  });
}

Kos _kos(String id, int harga, String kategori, List<String> fasilitas) {
  return Kos(
    id: id,
    nama: 'Kos $id',
    harga: harga,
    alamat: 'Alamat $id',
    lat: 0,
    lng: 0,
    fasilitas: fasilitas,
    kategori: kategori,
    fotoUrl: '',
    telepon: '0812-2963-794',
    ownerId: 'uid',
    createdAt: DateTime(2026),
  );
}
