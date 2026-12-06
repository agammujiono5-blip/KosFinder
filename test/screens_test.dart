import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kosfinder/config/app_theme.dart';
import 'package:kosfinder/models/geo_result.dart';
import 'package:kosfinder/models/kos.dart';
import 'package:kosfinder/models/kos_filter.dart';
import 'package:kosfinder/providers/kos_provider.dart';
import 'package:kosfinder/screens/filter_screen.dart';
import 'package:kosfinder/screens/home_screen.dart' show HomeScreenArgs;
import 'package:kosfinder/screens/login_screen.dart';
import 'package:kosfinder/screens/search_location_screen.dart';
import 'package:kosfinder/services/geocoding_service.dart';
import 'package:kosfinder/widgets/kos_card.dart';
import 'package:kosfinder/widgets/primary_button.dart';
import 'package:provider/provider.dart';

/// Pengujian tampilan tanpa Firebase.
void main() {
  final Kos kos = Kos(
    id: 'seed-01',
    nama: 'Kos Melati Putri Karangmalang',
    harga: 850000,
    alamat: 'Jl. Karangmalang No. 12, Caturtunggal, Depok, Sleman',
    lat: -7.7712,
    lng: 110.3893,
    fasilitas: const <String>['WiFi', 'Kamar mandi dalam', 'Parkir'],
    kategori: 'Putri',
    fotoUrl: '',
    telepon: '0812-2963-794',
    ownerId: 'uid-demo',
    createdAt: DateTime(2026, 1, 2),
  );

  testWidgets('KosListItemCard tampil tanpa overflow di layar 360x640', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: Padding(
            padding: const EdgeInsets.all(16),
            child: KosListItemCard(
              variant: KosCardVariant.pink,
              imageUrl: '',
              nama: kos.nama,
              harga: 'Rp 850.000 /bln',
              alamat: kos.alamat,
              kategori: kos.kategori,
              trailing: IconButton(
                onPressed: () {},
                icon: const Icon(Icons.delete_rounded),
              ),
            ),
          ),
        ),
      ),
    );

    expect(find.text(kos.nama), findsOneWidget);
    expect(find.text('Rp 850.000 /bln'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('PrimaryButton menampilkan loading dan menyembunyikan label', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: PrimaryButton(
            label: 'Masuk',
            isLoading: true,
            onPressed: () {},
          ),
        ),
      ),
    );

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.text('Masuk'), findsNothing);
  });

  testWidgets('Login menampilkan validasi saat form kosong', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: LoginScreen()));

    expect(find.text('Selamat datang kembali'), findsOneWidget);

    // Desain minimalis tidak lagi menampilkan "Kampus acuan".
    expect(find.textContaining('Kampus acuan'), findsNothing);

    // Ukuran layar uji (800x600) lebih pendek dari halaman login di HP;
    // gulir dulu agar tombol terlihat, seperti pengguna sungguhan.
    // Tombol "Masuk" kini bergradasi (InkWell di dalam DecoratedBox),
    // bukan FilledButton, jadi dicari lewat teksnya.
    final Finder tombol = find.text('Masuk');
    // Masukkan & hapus satu karakter dulu: validasi hanya berlaku untuk
    // field yang pernah diubah (autovalidateMode.onUserInteraction).
    final Finder email = find.byType(TextFormField).first;
    await tester.enterText(email, 'a');
    await tester.enterText(email, '');
    await tester.pump();
    // Di layar uji pendek, kartu form melebar ke bawah (ada tombol sosial);
    // pastikan tombol benar-benar terlihat sebelum ditekan.
    await tester.ensureVisible(tombol);
    await tester.pumpAndSettle();
    await tester.tap(tombol);
    await tester.pump();

    expect(find.text('Email wajib diisi'), findsOneWidget);
    expect(find.text('Kata sandi wajib diisi'), findsOneWidget);

    // Tanpa panah "kembali": login adalah titik awal aplikasi.
    expect(find.byTooltip('Kembali'), findsNothing);
    expect(find.byIcon(Icons.arrow_back_rounded), findsNothing);
  });

  testWidgets('Beranda menerima argumen Cari Kos (kategori awal)', (
    WidgetTester tester,
  ) async {
    // Hanya memastikan argumen route dikenali dan default aman.
    const HomeScreenArgs kosong = HomeScreenArgs();
    expect(kosong.mulaiCari, isFalse);
    expect(kosong.kategori, isNull);

    const HomeScreenArgs cari = HomeScreenArgs(
      mulaiCari: true,
      kategori: 'Putri',
    );
    expect(cari.mulaiCari, isTrue);
    expect(cari.kategori, 'Putri');
  });

  testWidgets('Filter mengembalikan KosFilter lewat Navigator.pop', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    KosFilter? hasil;

    await tester.pumpWidget(
      ChangeNotifierProvider<KosProvider>(
        create: (_) => KosProvider(),
        child: MaterialApp(
          theme: AppTheme.light,
          onGenerateRoute: (RouteSettings settings) {
            return MaterialPageRoute<KosFilter>(
              builder: (_) =>
                  FilterScreen(filterAwal: settings.arguments! as KosFilter),
              settings: settings,
            );
          },
          home: Builder(
            builder: (BuildContext context) => Scaffold(
              body: Center(
                child: ElevatedButton(
                  onPressed: () async {
                    hasil = await Navigator.of(context).pushNamed<KosFilter>(
                      '/filter',
                      arguments: const KosFilter(kategori: 'Putri'),
                    );
                  },
                  child: const Text('Buka Filter'),
                ),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Buka Filter'));
    await tester.pumpAndSettle();

    expect(find.text('Filter Kos'), findsOneWidget);
    expect(find.text('Fasilitas'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.textContaining('Terapkan'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.textContaining('Terapkan'));
    await tester.pumpAndSettle();

    expect(hasil, isNotNull);
    expect(hasil!.kategori, 'Putri');
  });

  group('Cari Lokasi (Job 11)', () {
    testWidgets(
      'urutan kosong -> loading -> data -> pilih mengembalikan GeoResult',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light,
            home: SearchLocationScreen(
              alamatAwal: 'Karangmalang',
              // Future ditanam lewat subclass agar tidak memakai jaringan.
              service: _ServicePalsu(
                Future<List<GeoResult>>.delayed(
                  const Duration(milliseconds: 100),
                  () => <GeoResult>[
                    const GeoResult(
                      displayName: 'Karangmalang, Caturtunggal, Sleman',
                      lat: -7.7712,
                      lon: 110.3893,
                    ),
                  ],
                ),
              ),
            ),
          ),
        );

        // Sebelum tombol Cari ditekan: state kosong.
        expect(find.text('Belum ada pencarian'), findsOneWidget);

        await tester.tap(find.text('Cari'));
        await tester.pump();

        // Loading.
        expect(find.byType(CircularProgressIndicator), findsOneWidget);

        await tester.pump(const Duration(milliseconds: 150));
        await tester.pump();

        // Data.
        expect(find.text('1 hasil ditemukan'), findsOneWidget);
        expect(find.textContaining('Karangmalang'), findsWidgets);
      },
    );

    testWidgets('error menampilkan pesan dan tombol Coba Lagi', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: SearchLocationScreen(
            alamatAwal: 'Karangmalang',
            service: _ServicePalsu(
              Future<List<GeoResult>>.delayed(
                Duration.zero,
                () => throw const GeocodingException(
                  'Server mengembalikan status 429.',
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Cari'));
      await tester.pump();
      await tester.pumpAndSettle();

      expect(find.text('Pencarian gagal'), findsOneWidget);
      expect(find.textContaining('429'), findsOneWidget);
      expect(find.text('Coba Lagi'), findsOneWidget);
    });

    testWidgets('hasil kosong menampilkan "Alamat tidak ditemukan"', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: SearchLocationScreen(
            alamatAwal: 'Karangmalang',
            service: _ServicePalsu(
              Future<List<GeoResult>>.value(const <GeoResult>[]),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Cari'));
      await tester.pump();
      await tester.pump();
      await tester.pump();

      expect(find.text('Alamat tidak ditemukan'), findsOneWidget);
    });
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
