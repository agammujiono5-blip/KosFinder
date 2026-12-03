import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kosfinder/config/app_theme.dart';
import 'package:kosfinder/models/geo_result.dart';
import 'package:kosfinder/models/kos_filter.dart';
import 'package:kosfinder/providers/kos_provider.dart';
import 'package:provider/provider.dart';
import 'package:kosfinder/routes.dart';

/// Regresi: route bertipe harus cocok dengan pushNamed bertipe.
///
/// Sebelumnya `_material` mengembalikan `MaterialPageRoute<dynamic>`, sehingga
/// pushNamed bertipe `KosFilter` melempar TypeError (route dinamis tidak
/// cocok dengan tipe yang diminta).
void main() {
  test('route filter bertipe KosFilter', () {
    final Route<dynamic>? route = AppRoutes.onGenerateRoute(
      const RouteSettings(name: AppRoutes.filter, arguments: KosFilter()),
    );
    expect(route, isA<MaterialPageRoute<KosFilter?>>());
  });

  test('route form, success, dan editProfile bertipe bool', () {
    for (final String nama in <String>[
      AppRoutes.form,
      AppRoutes.success,
      AppRoutes.editProfile,
    ]) {
      final Route<dynamic>? route = AppRoutes.onGenerateRoute(
        RouteSettings(name: nama),
      );
      expect(route, isA<MaterialPageRoute<bool?>>(), reason: nama);
    }
  });

  test('route searchLocation bertipe GeoResult', () {
    final Route<dynamic>? route = AppRoutes.onGenerateRoute(
      const RouteSettings(name: AppRoutes.searchLocation),
    );
    expect(route, isA<MaterialPageRoute<GeoResult?>>());
  });

  test('alias material<T> mengikuti tipe yang diminta', () {
    final Route<bool> route = AppRoutes.material<bool>(
      const SizedBox(),
      const RouteSettings(),
    );
    expect(route, isA<MaterialPageRoute<bool>>());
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

  testWidgets('pushNamed<bool> ke form lalu pop(true) mengembalikan true', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(393, 852);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    bool? hasil;

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        onGenerateRoute: AppRoutes.onGenerateRoute,
        home: Builder(
          builder: (BuildContext context) => Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () async {
                  hasil = await Navigator.of(context)
                      .pushNamed<bool>(AppRoutes.form);
                },
                child: const Text('tambah'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('tambah'));
    await tester.pumpAndSettle();
    expect(find.text('Tambah Kos'), findsOneWidget);

    Navigator.of(tester.element(find.text('Tambah Kos'))).pop(true);
    await tester.pumpAndSettle();

    expect(hasil, isTrue);
    expect(tester.takeException(), isNull);
  });
}
