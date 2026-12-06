import 'package:flutter/material.dart';

import 'models/booking.dart';
import 'models/geo_result.dart';
import 'models/kos.dart';
import 'models/kos_filter.dart';
import 'models/user_profile.dart';
import 'screens/booking_form_screen.dart';
import 'screens/booking_screen.dart';
import 'screens/detail_from_link_screen.dart';
import 'screens/detail_screen.dart';
import 'screens/edit_profile_screen.dart';
import 'screens/favorites_screen.dart';
import 'screens/filter_screen.dart';
import 'screens/ganti_lokasi_screen.dart';
import 'screens/home_screen.dart';
import 'screens/login_screen.dart';
import 'screens/onboarding_screen.dart';
import 'screens/profile_screen.dart';
import 'screens/register_screen.dart';
import 'screens/search_location_screen.dart';
import 'screens/splash_screen.dart';
import 'screens/success_screen.dart';

/// Nama route dipusatkan agar tidak ada salah ketik string.
class AppRoutes {
  AppRoutes._();

  static const String splash = '/';
  static const String onboarding = '/onboarding';
  static const String login = '/login';
  static const String register = '/register';
  static const String home = '/home';
  static const String filter = '/filter';
  static const String detail = '/detail';
  static const String favorites = '/favorites';
  static const String searchLocation = '/search-location';
  static const String booking = '/booking';
  static const String bookingForm = '/booking/form';
  static const String profile = '/profile';
  static const String editProfile = '/edit-profile';
  static const String detailFromLink = '/detail-from-link';
  static const String success = '/success';
  static const String gantiLokasi = '/ganti-lokasi';

  /// Pembuat route terpusat.
  ///
  /// Semua argumen diambil dari `settings.arguments`, sehingga data bisa
  /// dikirim antarhalaman lewat named route (Job 8).
  static Route<dynamic>? onGenerateRoute(RouteSettings settings) {
    switch (settings.name) {
      case splash:
        return _material(const SplashScreen(), settings);
      case onboarding:
        return _material(const OnboardingScreen(), settings);
      case login:
        return _material(const LoginScreen(), settings);
      case register:
        return _material(const RegisterScreen(), settings);
      case home:
        // Argumen opsional: HomeScreenArgs (menu "Cari Kos" di drawer).
        final Object? argHome = settings.arguments;
        return _material(
          HomeScreen(args: argHome is HomeScreenArgs ? argHome : null),
          settings,
        );
      case favorites:
        return _material(const FavoritesScreen(), settings);
      case gantiLokasi:
        // Tipe bool: pemanggil menunggu pushNamed<bool> (true = tersimpan).
        return _material<bool>(const GantiLokasiScreen(), settings);
      case profile:
        return _material(const ProfileScreen(), settings);

      case editProfile:
        // Argumen opsional: UserProfile. Tipe bool: pemanggil menunggu
        // pushNamed<bool> (true = tersimpan).
        return _material<bool>(
          EditProfileScreen(profil: settings.arguments as UserProfile?),
          settings,
        );

      case booking:
        return _material(const BookingScreen(), settings);

      case bookingForm:
        // Argumen opsional: BookingFormArgs (booking yang diubah / kos awal).
        // Tipe bool: pemanggil menunggu pushNamed<bool> (true = tersimpan).
        final Object? argBooking = settings.arguments;
        final BookingFormArgs argsBooking = argBooking is BookingFormArgs
            ? argBooking
            : const BookingFormArgs();
        return _material<bool>(
          BookingFormScreen(
            booking: argsBooking.booking,
            kosAwal: argsBooking.kos,
          ),
          settings,
        );

      case searchLocation:
        // Argumen opsional: alamat awal (String).
        final Object? argAlamat = settings.arguments;
        // Tipe GeoResult: hasil ketukan dikirim balik ke form kos.
        return _material<GeoResult>(
          SearchLocationScreen(
            alamatAwal: argAlamat is String ? argAlamat : null,
          ),
          settings,
        );

      case detailFromLink:
        // Argumen: id kos (String) dari deep link.
        final Object? argId = settings.arguments;
        return _material(
          DetailFromLinkScreen(kosId: argId is String ? argId : ''),
          settings,
        );

      case filter:
        // Argumen: KosFilter saat ini. Tipe KosFilter wajib: HomeScreen
        // memakai pushNamed<KosFilter> (Job 8: data antarhalaman).
        return _material<KosFilter>(
          FilterScreen(
            filterAwal: settings.arguments as KosFilter? ?? const KosFilter(),
          ),
          settings,
        );

      case detail:
        // Argumen: objek Kos.
        //
        // Wajib `_material<Object>`: Detail dibuka dengan `pushNamed` biasa
        // (tanpa parameter tipe), yang berarti `push<Object>`. Route
        // `MaterialPageRoute<dynamic>` tidak cocok dengan `Route<Object>`
        // sehingga akan melempar error tipe saat runtime.
        final Object? arg = settings.arguments;
        if (arg is! Kos) {
          return _material<Object>(
            const _PesanRoute(
              judul: 'Detail Kos',
              pesan: 'Data kos tidak ditemukan. Buka kos dari daftar Beranda.',
            ),
            settings,
          );
        }
        return _material<Object>(DetailScreen(kos: arg), settings);

      case success:
        // Argumen: Map berisi 'tipe' dan data opsional.
        final Map<String, dynamic> data =
            settings.arguments is Map<String, dynamic>
            ? settings.arguments! as Map<String, dynamic>
            : <String, dynamic>{};

        if (data['tipe'] == 'registrasi') {
          return _material<bool>(
            SuccessScreen(
              title: 'Akun Berhasil Dibuat!',
              message:
                  'Selamat datang, ${data['nama'] ?? 'pengguna'}!\n'
                  'Mulai temukan kos yang cocok untukmu.',
              actionLabel: 'Lanjut ke Beranda',
              showLogo: true,
            ),
            settings,
          );
        }

        return _material<bool>(
          SuccessScreen(
            title: data['judul']?.toString() ?? 'Berhasil!',
            message: data['pesan']?.toString() ?? 'Data sudah disimpan.',
            actionLabel: data['labelTombol']?.toString() ?? 'Lanjut',
            keduaLabel: data['labelKedua']?.toString(),
            keduaHasil: data['hasilKedua'] ?? true,
            showLogo: false,
          ),
          settings,
        );

      default:
        // Route yang tidak dikenal memakai pesan yang jelas.
        return _material(
          _PesanRoute(
            judul: 'Halaman belum tersedia',
            pesan: 'Route "${settings.name}" tidak dikenal.',
          ),
          settings,
        );
    }
  }

  /// Membuat route bertipe `T`.
  ///
  /// Penting: `Navigator.pushNamed` bertipe melakukan type-check terhadap
  /// route yang dikembalikan `onGenerateRoute`. Bila route dibuat dengan
  /// `MaterialPageRoute` dinamis, memanggil `pushNamed` bertipe `KosFilter` atau
  /// `pushNamed` bertipe `bool` gagal dengan pesan
  /// "type … is not a subtype of …" karena route dinamis tidak cocok
  /// dengan tipe yang diminta.
  /// Karena itu tipe wajib diteruskan ke sini, sama dengan tipe pada
  /// `pushNamed` saat route dibuka. Untuk route yang dibuka dengan
  /// `pushNamed` biasa, wajib memakai `_material<Object>`.
  static Route<T> _material<T>(Widget page, RouteSettings settings) {
    return MaterialPageRoute<T>(builder: (_) => page, settings: settings);
  }
}

/// Argumen untuk route `/booking/form`.
///
/// Salah satu boleh null: tanpa keduanya berarti mode tambah tanpa kos
/// terpilih; dengan [kos] berarti booking langsung dari Detail.
class BookingFormArgs {
  const BookingFormArgs({this.booking, this.kos});

  final Booking? booking;
  final Kos? kos;
}

/// Halaman sederhana untuk route yang belum tersedia / argumen salah.
class _PesanRoute extends StatelessWidget {
  const _PesanRoute({required this.judul, required this.pesan});

  final String judul;
  final String pesan;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(judul)),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.construction_rounded,
                size: 56,
                color: Theme.of(context).colorScheme.primary,
              ),
              const SizedBox(height: 16),
              Text(pesan, textAlign: TextAlign.center),
            ],
          ),
        ),
      ),
    );
  }
}
