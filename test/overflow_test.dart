import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:kosfinder/config/app_theme.dart';
import 'package:kosfinder/models/geo_result.dart';
import 'package:kosfinder/models/kos.dart';
import 'package:kosfinder/models/kos_filter.dart';
import 'package:kosfinder/providers/auth_provider.dart';
import 'package:kosfinder/providers/favorite_provider.dart';
import 'package:kosfinder/providers/kos_provider.dart';
import 'package:kosfinder/providers/settings_provider.dart';
import 'package:kosfinder/routes.dart';
import 'package:kosfinder/screens/detail_screen.dart';
import 'package:kosfinder/screens/ganti_lokasi_screen.dart';
import 'package:kosfinder/screens/login_screen.dart';
import 'package:kosfinder/screens/search_location_screen.dart';
import 'package:kosfinder/services/geocoding_service.dart';
import 'package:kosfinder/widgets/kos_card.dart';
import 'package:provider/provider.dart';

/// Pemeriksaan overflow di beberapa ukuran layar ponsel yang lazim
/// (Job 6: tidak boleh overflow).
/// (Job 6: tidak boleh overflow).
///
/// Setiap test memasang Provider tanpa Firebase. Pengecekan dilakukan
/// dengan `tester.takeException()`: RenderFlex overflow dicatat sebagai
/// exception oleh framework.
void main() {
  // Format tanggal "2 Des 2026" membutuhkan data locale id_ID.
  setUpAll(() => initializeDateFormatting('id_ID'));
  final List<Size> ukuranLayar = <Size>[
    const Size(320, 568), // ponsel kecil (iPhone SE generasi awal)
    const Size(360, 640), // Android umum
    const Size(393, 852), // Pixel / iPhone 15
    const Size(412, 915), // Android besar
    // Layar sangat pendek + teks sistem besar (aksesibilitas).
    const Size(320, 480),
  ];

  final Kos kos = Kos(
    id: 'seed-01',
    nama: 'Kos Melati Putri Karangmalang dengan Nama yang Sangat Panjang',
    harga: 1850000,
    alamat: 'Jl. Karangmalang No. 12 Gang Panjang, Caturtunggal, Depok, Sleman',
    lat: -7.7712,
    lng: 110.3893,
    fasilitas: const <String>[
      'WiFi',
      'AC',
      'Kamar mandi dalam',
      'Parkir',
      'Dapur',
    ],
    kategori: 'Putri',
    fotoUrl: '',
    telepon: '0812-2963-794',
    ownerId: 'demo-owner',
    createdAt: DateTime(2026, 1, 2),
  );

  Widget bungkus(Widget halaman) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<SettingsProvider>(
          create: (_) => SettingsProvider(),
        ),
        ChangeNotifierProvider<AuthProvider>(create: (_) => AuthProvider()),
        ChangeNotifierProvider<KosProvider>(create: (_) => KosProvider()),
        ChangeNotifierProvider<FavoriteProvider>(
          create: (_) => FavoriteProvider(),
        ),
      ],
      child: MaterialApp(
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        onGenerateRoute: AppRoutes.onGenerateRoute,
        home: halaman,
      ),
    );
  }

  for (final Size ukuran in ukuranLayar) {
    final String label = '${ukuran.width.toInt()}x${ukuran.height.toInt()}';

    testWidgets('KosListItemCard tidak overflow di $label', (
      WidgetTester tester,
    ) async {
      tester.view.physicalSize = ukuran;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        bungkus(
          Scaffold(
            body: ListView(
              children: [
                KosListItemCard(
                  imageUrl: '',
                  nama: kos.nama,
                  harga: 'Rp 1.850.000 /bln',
                  alamat: kos.alamat,
                  kategori: kos.kategori,
                  badge: const Text('Diunggah 3 hari lalu'),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        onPressed: () {},
                        icon: const Icon(Icons.edit),
                      ),
                      IconButton(
                        onPressed: () {},
                        icon: const Icon(Icons.delete),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      );

      expect(tester.takeException(), isNull);
    });

    testWidgets('Detail Kos (Telepon/WhatsApp) tidak overflow di $label', (
      WidgetTester tester,
    ) async {
      tester.view.physicalSize = ukuran;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(bungkus(DetailScreen(kos: kos)));
      await tester.pump();

      expect(find.text('Telepon'), findsOneWidget);
      expect(find.text('WhatsApp'), findsOneWidget);
      expect(find.text('0812-2963-794'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('Ganti Lokasi tidak overflow di $label', (
      WidgetTester tester,
    ) async {
      tester.view.physicalSize = ukuran;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(bungkus(const GantiLokasiScreen()));
      await tester.pump();

      // Di layar pendek, tombol simpan masih di bawah lipatan (ListView),
      // jadi yang dicek judul + bagian atas form.
      expect(find.text('Ganti Lokasi'), findsWidgets);
      expect(find.text('Nama lokasi'), findsOneWidget);
      await tester.drag(find.byType(ListView), const Offset(0, -600));
      await tester.pump();
      expect(tester.takeException(), isNull);
    });

    testWidgets('Halaman Login tidak overflow di $label', (
      WidgetTester tester,
    ) async {
      tester.view.physicalSize = ukuran;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      // Halaman login diuji langsung (bukan lewat /splash) agar Timer splash
      // tidak menggantung di luar widget tree.
      await tester.pumpWidget(bungkus(const LoginScreen()));
      await tester.pump();

      // Desain minimalis: judul memakai kapital di awal kata.
      expect(find.text('Selamat datang kembali'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('Halaman Filter tidak overflow di $label', (
      WidgetTester tester,
    ) async {
      tester.view.physicalSize = ukuran;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final GlobalKey<NavigatorState> nav = GlobalKey<NavigatorState>();
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<KosProvider>(create: (_) => KosProvider()),
          ],
          child: MaterialApp(
            navigatorKey: nav,
            theme: AppTheme.light,
            onGenerateRoute: AppRoutes.onGenerateRoute,
            home: Builder(
              builder: (BuildContext context) => Scaffold(
                body: Center(
                  child: TextButton(
                    onPressed: () => Navigator.of(
                      context,
                    ).pushNamed(AppRoutes.filter, arguments: const KosFilter()),
                    child: const Text('buka'),
                  ),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('buka'));
      await tester.pumpAndSettle();

      expect(find.text('Filter Kos'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('Cari Lokasi dengan hasil tidak overflow di $label', (
      WidgetTester tester,
    ) async {
      tester.view.physicalSize = ukuran;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: SearchLocationScreen(
            alamatAwal: 'Karangmalang, Yogyakarta',
            service: _ServicePalsu(
              Future<List<GeoResult>>.value(<GeoResult>[
                const GeoResult(
                  displayName:
                      'Karangmalang, Caturtunggal, Kec. Depok, Kabupaten Sleman, '
                      'Daerah Istimewa Yogyakarta, 55281, Indonesia',
                  lat: -7.7712,
                  lon: 110.3893,
                ),
              ]),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Cari'));
      await tester.pump();
      await tester.pumpAndSettle();

      expect(find.text('1 hasil ditemukan'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('Halaman Login tetap muat dengan teks sistem 1.5x', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(textScaler: TextScaler.linear(1.5)),
        child: bungkus(const LoginScreen()),
      ),
    );
    await tester.pump();

    expect(find.text('Selamat datang kembali'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

class _ServicePalsu extends GeocodingService {
  _ServicePalsu(this._future);

  final Future<List<GeoResult>> _future;

  @override
  Future<List<GeoResult>> cariAlamat(String alamat, {int limit = 5}) {
    return _future;
  }
}
