import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:kosfinder/config/app_theme.dart';
import 'package:kosfinder/models/geo_result.dart';
import 'package:kosfinder/models/kos.dart';
import 'package:kosfinder/models/kos_filter.dart';
import 'package:kosfinder/providers/favorite_provider.dart';
import 'package:kosfinder/providers/kos_provider.dart';
import 'package:provider/provider.dart';
import 'package:kosfinder/routes.dart';

/// Regresi: route bertipe harus cocok dengan pushNamed bertipe.
///
/// Sebelumnya `_material` mengembalikan `MaterialPageRoute<dynamic>`, sehingga
/// pushNamed bertipe `KosFilter` melempar TypeError (route dinamis tidak
/// cocok dengan tipe yang diminta). Hal yang sama berlaku untuk `/detail`
/// yang dibuka dengan `pushNamed` biasa (= `push<Object>`).
void main() {
  test('route filter bertipe KosFilter', () {
    final Route<dynamic>? route = AppRoutes.onGenerateRoute(
      const RouteSettings(name: AppRoutes.filter, arguments: KosFilter()),
    );
    expect(route, isA<MaterialPageRoute<KosFilter?>>());
  });

  test('route success dan editProfile bertipe bool', () {
    for (final String nama in <String>[
      AppRoutes.success,
      AppRoutes.editProfile,
    ]) {
      final Route<dynamic>? route = AppRoutes.onGenerateRoute(
        RouteSettings(name: nama),
      );
      expect(route, isA<MaterialPageRoute<bool?>>(), reason: nama);
    }
  });

  test('route detail bertipe Object untuk pushNamed biasa', () {
    final Kos kos = KosProvider.dataContohLokal().first;
    final Route<dynamic>? route = AppRoutes.onGenerateRoute(
      RouteSettings(name: AppRoutes.detail, arguments: kos),
    );
    expect(route, isA<MaterialPageRoute<Object?>>());
  });

  test('route form booking bertipe bool', () {
    for (final Object? argumen in <Object?>[null, const BookingFormArgs()]) {
      final Route<dynamic>? route = AppRoutes.onGenerateRoute(
        RouteSettings(name: AppRoutes.bookingForm, arguments: argumen),
      );
      expect(route, isA<MaterialPageRoute<bool?>>());
    }
  });

  test('route booking dan favorites bertipe Object untuk pushNamed biasa', () {
    for (final String nama in <String>[
      AppRoutes.booking,
      AppRoutes.favorites,
    ]) {
      final Route<dynamic>? route = AppRoutes.onGenerateRoute(
        RouteSettings(name: nama),
      );
      expect(route, isA<MaterialPageRoute<Object?>>(), reason: nama);
    }
  });

  test('route searchLocation bertipe GeoResult', () {
    final Route<dynamic>? route = AppRoutes.onGenerateRoute(
      const RouteSettings(name: AppRoutes.searchLocation),
    );
    expect(route, isA<MaterialPageRoute<GeoResult?>>());
  });

  testWidgets('pushNamed<KosFilter> lalu pop(KosFilter) tidak melempar', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(393, 852);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    KosFilter? hasil;

    await tester.pumpWidget(
      ChangeNotifierProvider<KosProvider>(
        create: (_) => KosProvider(),
        child: MaterialApp(
          theme: AppTheme.light,
          onGenerateRoute: AppRoutes.onGenerateRoute,
          home: Builder(
            builder: (BuildContext context) => Scaffold(
              body: Center(
                child: TextButton(
                  onPressed: () async {
                    hasil = await Navigator.of(context).pushNamed<KosFilter>(
                      AppRoutes.filter,
                      arguments: const KosFilter(),
                    );
                  },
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
    expect(tester.takeException(), isNull);
    expect(find.text('Filter Kos'), findsOneWidget);

    // Simulasikan tombol Terapkan: pop dengan nilai bertipe KosFilter.
    Navigator.of(tester.element(find.text('Filter Kos')))
        .pop(const KosFilter(kategori: 'Pria'));
    await tester.pumpAndSettle();

    expect(hasil?.kategori, 'Pria');
    expect(tester.takeException(), isNull);
  });

  testWidgets('pushNamed biasa ke detail tidak melempar error tipe', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(393, 852);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    // Detail memformat tanggal dengan locale id_ID (sama seperti main()).
    await initializeDateFormatting('id_ID');

    final Kos kos = KosProvider.dataContohLokal().first;

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<KosProvider>(create: (_) => KosProvider()),
          ChangeNotifierProvider<FavoriteProvider>(
            create: (_) => FavoriteProvider(),
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          onGenerateRoute: AppRoutes.onGenerateRoute,
          home: Builder(
            builder: (BuildContext context) => Scaffold(
              body: Center(
                child: TextButton(
                  onPressed: () async {
                    await Navigator.of(context)
                        .pushNamed(AppRoutes.detail, arguments: kos);
                  },
                  child: const Text('buka detail'),
                ),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('buka detail'));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text(kos.nama), findsWidgets);
  });
}
