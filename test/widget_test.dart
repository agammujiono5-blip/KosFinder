import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kosfinder/providers/auth_provider.dart';
import 'package:kosfinder/providers/settings_provider.dart';
import 'package:kosfinder/screens/onboarding_screen.dart';
import 'package:kosfinder/screens/splash_screen.dart';
import 'package:kosfinder/widgets/brand_logo.dart';
import 'package:provider/provider.dart';

void main() {
  testWidgets('Splash menampilkan logo dan nama aplikasi', (tester) async {
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<AuthProvider>(create: (_) => AuthProvider()),
          ChangeNotifierProvider<SettingsProvider>(
            create: (_) => SettingsProvider(),
          ),
        ],
        child: MaterialApp(
          home: const SplashScreen(),
          // Route tujuan splash disediakan agar navigasi otomatis tidak error.
          routes: {'/onboarding': (_) => const SizedBox.shrink()},
        ),
      ),
    );

    expect(find.byType(BrandLogo), findsOneWidget);
    expect(find.text('KosFinder'), findsOneWidget);
    expect(find.text('Kos Sekitar Kampus'), findsOneWidget);

    // Selesaikan timer splash agar tidak ada pending timer saat test berakhir.
    await tester.pump(const Duration(seconds: 3));
  });

  testWidgets('Onboarding menampilkan tombol Lewati dan Lanjut', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: OnboardingScreen()));

    expect(find.text('Lewati'), findsOneWidget);
    expect(find.text('Lanjut'), findsOneWidget);
    expect(find.textContaining('Temukan kos dekat kampus'), findsOneWidget);
  });
}
