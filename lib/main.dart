import 'package:flutter/material.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';

import 'config/app_config.dart';
import 'config/app_theme.dart';
import 'config/firebase_config.dart';
import 'providers/auth_provider.dart';
import 'providers/booking_provider.dart';
import 'providers/favorite_provider.dart';
import 'providers/kos_provider.dart';
import 'providers/settings_provider.dart';
import 'routes.dart';
import 'services/deep_link_service.dart';
import 'services/navigation_service.dart';
import 'services/prefs_service.dart';

final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

Future<void> main() async {
  // Wajib dipanggil sebelum memakai plugin native (Firebase, sqflite, dll).
  WidgetsFlutterBinding.ensureInitialized();

  // Konfigurasi API (base URL, User-Agent, dll.) dari file .env.
  await AppConfig.load();

  // Data locale intl (id_ID) untuk format tanggal, mis. "2 Des 2026".
  // Tanpa ini aplikasi melempar LocaleDataException saat merilis profil.
  await initializeDateFormatting('id_ID');

  await PrefsService.instance.init();
  await FirebaseSetup.initialize();

  runApp(const KosFinderApp());
}

/// Akar aplikasi: memasang semua Provider, tema, dan route.
///
/// Stateful karena perlu menyalakan [DeepLinkHandler] setelah widget tree
/// (dan navigatorKey) siap dipakai.
class KosFinderApp extends StatefulWidget {
  const KosFinderApp({super.key});

  @override
  State<KosFinderApp> createState() => _KosFinderAppState();
}

class _KosFinderAppState extends State<KosFinderApp> {
  late final DeepLinkHandler _deepLink;

  @override
  void initState() {
    super.initState();
    // Job 7e: link kosfinder://kos/<id> membuka Detail Kos.
    _deepLink = DeepLinkHandler(
      navigatorKey: navigatorKey,
      service: DeepLinkService(),
    );

    // Tunggu frame pertama agar navigatorKey sudah terpasang.
    WidgetsBinding.instance.addPostFrameCallback((_) => _deepLink.mulai());
  }

  @override
  void dispose() {
    _deepLink.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // MultiProvider memasang seluruh state lintas halaman (Job 9).
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<SettingsProvider>(
          create: (_) => SettingsProvider(),
        ),
        ChangeNotifierProvider<AuthProvider>(
          create: (_) => AuthProvider()..mulaiPantau(),
        ),
        ChangeNotifierProvider<KosProvider>(
          create: (_) => KosProvider()..muatFilterTersimpan(),
        ),
        // Favorit mengikuti pengguna yang sedang login.
        ChangeNotifierProxyProvider<AuthProvider, FavoriteProvider>(
          create: (_) => FavoriteProvider(),
          update: (_, auth, favorites) {
            final FavoriteProvider provider = favorites ?? FavoriteProvider();
            provider.sinkronDenganAuth(auth.uid);
            return provider;
          },
        ),
        // Booking kos juga mengikuti pengguna yang sedang login.
        ChangeNotifierProxyProvider<AuthProvider, BookingProvider>(
          create: (_) => BookingProvider(),
          update: (_, auth, booking) {
            final BookingProvider provider = booking ?? BookingProvider();
            provider.sinkronDenganAuth(auth.uid);
            return provider;
          },
        ),
      ],
      child: Consumer<SettingsProvider>(
        builder: (context, settings, _) {
          return MaterialApp(
            navigatorKey: navigatorKey,
            title: AppConfig.appName,
            debugShowCheckedModeBanner: false,
            theme: AppTheme.light,
            darkTheme: AppTheme.dark,
            // Tema mengikuti pilihan di halaman Profil (SharedPreferences).
            themeMode: settings.themeMode,
            initialRoute: AppRoutes.splash,
            onGenerateRoute: AppRoutes.onGenerateRoute,
          );
        },
      ),
    );
  }
}
