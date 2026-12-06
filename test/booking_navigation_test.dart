import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:kosfinder/config/app_theme.dart';
import 'package:kosfinder/models/kos.dart';
import 'package:kosfinder/providers/auth_provider.dart';
import 'package:kosfinder/providers/booking_provider.dart';
import 'package:kosfinder/providers/favorite_provider.dart';
import 'package:kosfinder/providers/kos_provider.dart';
import 'package:kosfinder/routes.dart';
import 'package:kosfinder/screens/booking_screen.dart';
import 'package:kosfinder/screens/detail_screen.dart';
import 'package:provider/provider.dart';

/// Regresi: tombol booking harus membuka form booking.
///
/// Bug yang dijaga: sebelumnya `BookingScreen._bukaForm` menunggu
/// `KosProvider.muat()` (bisa lama/offline) sebelum `pushNamed`, sehingga
/// ketukan tombol terasa "tidak bereaksi".
void main() {
  setUpAll(() => initializeDateFormatting('id_ID'));

  final Kos kos = Kos(
    id: 'seed-01',
    nama: 'Kos Melati Putri Karangmalang',
    harga: 850000,
    alamat: 'Jl. Karangmalang No. 12, Caturtunggal, Depok, Sleman',
    lat: -7.7712,
    lng: 110.3893,
    fasilitas: const <String>['WiFi', 'Parkir'],
    kategori: 'Putri',
    fotoUrl: '',
    telepon: '0812-2963-794',
    ownerId: 'uid-demo',
    createdAt: DateTime(2026, 1, 2),
  );

  /// [login] = true menyimulasikan pengguna yang sudah masuk (booking bisa
  /// dibuat). Tanpa itu, BookingProvider.siap == false.
  Widget bungkus(Widget halaman, {bool login = true}) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<AuthProvider>(create: (_) => AuthProvider()),
        ChangeNotifierProvider<KosProvider>(create: (_) => KosProvider()),
        ChangeNotifierProvider<FavoriteProvider>(
          create: (_) => FavoriteProvider(),
        ),
        ChangeNotifierProvider<BookingProvider>(
          create: (_) => _BookingLogin(login: login),
        ),
      ],
      child: MaterialApp(
        theme: AppTheme.light,
        onGenerateRoute: AppRoutes.onGenerateRoute,
        home: halaman,
      ),
    );
  }

  testWidgets('tanpa login, "Booking Kos Ini" minta masuk dulu', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(393, 852);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(bungkus(DetailScreen(kos: kos), login: false));
    await tester.pump();

    await tester.scrollUntilVisible(
      find.text('Booking Kos Ini'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Booking Kos Ini'));
    await tester.pumpAndSettle();

    expect(find.text('Masuk dulu untuk memesan kos.'), findsOneWidget);
    expect(find.text('Buat Booking'), findsNothing);
  });

  testWidgets('tombol "Booking Kos Ini" di Detail membuka form booking', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(393, 852);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(bungkus(DetailScreen(kos: kos)));
    await tester.pump();

    await tester.scrollUntilVisible(
      find.text('Booking Kos Ini'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Booking Kos Ini'));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('Buat Booking'), findsOneWidget);
    // Kos yang dipilih dari Detail langsung terisi di form (label "Kos yang
    // dipesan" ada di bagian atas form).
    expect(find.text('Kos yang dipesan'), findsOneWidget);
  });

  testWidgets('FAB "Booking Baru" membuka form tanpa menunggu muat kos', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(393, 852);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(bungkus(const BookingScreen()));
    await tester.pump();

    await tester.tap(find.text('Booking Baru').last);
    // Satu frame saja: form harus sudah muncul tanpa menunggu jaringan.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(tester.takeException(), isNull);
    expect(find.text('Buat Booking'), findsOneWidget);
  });
}

/// BookingProvider yang "sudah login" (atau tidak), tanpa Firebase.
class _BookingLogin extends BookingProvider {
  _BookingLogin({required this.login});

  final bool login;

  @override
  bool get siap => login;
}
