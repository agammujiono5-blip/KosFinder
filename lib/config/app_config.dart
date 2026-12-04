import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

/// Konfigurasi terpusat aplikasi KosFinder.
///
/// Nilai yang mudah berubah (base URL API, User-Agent, batas waktu, skema
/// deep link) TIDAK ditulis di kode, melainkan dibaca dari file `.env`.
///
/// - Template tersedia di `.env.example` (aman di-commit).
/// - Salin menjadi `.env` lalu isi nilainya: `cp .env.example .env`.
/// - `.env` tidak ikut ke Git (lihat `.gitignore`).
///
/// Bila `.env` tidak ditemukan/kosong, nilai fallback di bawah tetap dipakai
/// agar aplikasi tidak crash saat pertama kali dikloning.
class AppConfig {
  AppConfig._();

  /// Nama file env yang di-load (didaftarkan di `pubspec.yaml` → assets).
  static const String envFileName = '.env';

  /// Memuat `.env`. Dipanggil sekali dari `main()` sebelum `runApp`.
  ///
  /// Kegagalan tidak menghentikan aplikasi: getter di bawah akan memakai
  /// nilai fallback.
  static Future<void> load() async {
    if (dotenv.isInitialized) return;
    try {
      await dotenv.load(fileName: envFileName);
    } catch (error) {
      debugPrint(
        'File $envFileName tidak ditemukan, memakai nilai default: $error',
      );
    }
  }

  /// Membaca nilai String dari `.env`, atau [fallback] bila kosong.
  ///
  /// Tahan terhadap `NotInitializedError` (mis. pada `flutter test` di mana
  /// `AppConfig.load()` tidak dipanggil), sehingga fallback selalu aman.
  static String _baca(String key, String fallback) {
    final String? nilai;
    try {
      nilai = dotenv.maybeGet(key);
    } on NotInitializedError {
      return fallback;
    }
    if (nilai == null || nilai.trim().isEmpty) return fallback;
    return nilai.trim();
  }

  /// Membaca nilai angka dari `.env` (detik), atau [fallback].
  static int _bacaDetik(String key, int fallback) {
    final int? nilai = int.tryParse(_baca(key, ''));
    return nilai ?? fallback;
  }

  /// Nama aplikasi yang ditampilkan di UI.
  static String get appName => _baca('APP_NAME', 'KosFinder');

  /// Slogan singkat pada splash & onboarding.
  static String get tagline => _baca('APP_TAGLINE', 'Kos Sekitar Kampus');

  /// Kampus acuan proyek.
  static String get kampus =>
      _baca('APP_KAMPUS', 'Universitas Negeri Yogyakarta');

  /// Base URL REST API Nominatim (OpenStreetMap).
  ///
  /// HTTPS dipakai agar data perjalanan terenkripsi. Ini juga syarat
  /// Android 9+ yang memblokir lalu lintas HTTP biasa secara bawaan.
  static String get nominatimBaseUrl =>
      _baca('NOMINATIM_BASE_URL', 'https://nominatim.openstreetmap.org');

  /// User-Agent WAJIB untuk Nominatim.
  ///
  /// Kebijakan Nominatim meminta identitas aplikasi yang jelas. Ganti bagian
  /// email di `.env` dengan alamat yang benar sebelum dijalankan.
  static String get userAgent => _baca('NOMINATIM_USER_AGENT', 'KosFinder/1.0');

  /// Batas waktu request REST API.
  static Duration get networkTimeout =>
      Duration(seconds: _bacaDetik('NETWORK_TIMEOUT_SECONDS', 12));

  /// Jeda minimal antar pencarian agar tidak melanggar aturan Nominatim
  /// (maksimal 1 request per detik).
  static Duration get geocodingMinInterval =>
      Duration(seconds: _bacaDetik('GEOCODING_MIN_INTERVAL_SECONDS', 1));

  /// Host deep link yang dipakai intent-filter AndroidManifest.
  static String get deepLinkHost => _baca('DEEP_LINK_HOST', 'kosfinder.app');

  /// Skema kustom untuk pengujian lewat adb.
  static String get deepLinkScheme => _baca('DEEP_LINK_SCHEME', 'kosfinder');

  /// Path prefix deep link, mis. `https://kosfinder.app/kos/{id}`.
  static String get deepLinkPathPrefix =>
      _baca('DEEP_LINK_PATH_PREFIX', '/kos');

  // --- Firebase (FirebaseOptions), lihat lib/config/firebase_config.dart ---

  // Semua nilai di bawah WAJIB ada di `.env` (tidak ada fallback) supaya tidak
  // ada kredensial proyek yang tertulis di kode / ikut ke Git.

  static String get firebaseProjectId => _baca('FIREBASE_PROJECT_ID', '');

  static String get firebaseMessagingSenderId =>
      _baca('FIREBASE_MESSAGING_SENDER_ID', '');

  static String get firebaseStorageBucket =>
      _baca('FIREBASE_STORAGE_BUCKET', '');

  static String get firebaseAndroidApiKey =>
      _baca('FIREBASE_ANDROID_API_KEY', '');

  static String get firebaseAndroidAppId =>
      _baca('FIREBASE_ANDROID_APP_ID', '');

  static String get firebaseIosApiKey => _baca('FIREBASE_IOS_API_KEY', '');

  static String get firebaseIosAppId => _baca('FIREBASE_IOS_APP_ID', '');

  static String get firebaseIosBundleId => _baca('FIREBASE_IOS_BUNDLE_ID', '');

  // --- Login sosial (Job 9) ---

  /// Client ID OAuth 2.0 tipe "iOS" dari Google Cloud Console.
  ///
  /// Dipakai google_sign_in di iOS. Buat client ID bertipe iOS dengan bundle
  /// ID aplikasi (`FIREBASE_IOS_BUNDLE_ID`).
  static String get googleClientId => _baca('GOOGLE_CLIENT_ID', '');

  /// Client ID OAuth 2.0 tipe "Web application" dari Google Cloud Console.
  ///
  /// Dipakai sebagai `serverClientId` di Android agar Google mengembalikan ID
  /// token yang bisa diverifikasi Firebase.
  static String get googleServerClientId =>
      _baca('GOOGLE_SERVER_CLIENT_ID', '');

  /// App ID Facebook (dari Meta for Developers) dan nama skema URL-nya.
  static String get facebookAppId => _baca('FACEBOOK_APP_ID', '');

  /// Client ID aplikasi X (Twitter) untuk OAuth 2.0.
  static String get xClientId => _baca('X_CLIENT_ID', '');

  /// Client secret X hanya dipakai bila PKCE belum aktif di aplikasi X.
  /// Untuk aplikasi "Native/Public" biarkan kosong.
  static String get xClientSecret => _baca('X_CLIENT_SECRET', '');

  /// Alamat callback OAuth X. Harus sama persis dengan yang didaftarkan di
  /// portal developer X.
  static String get xCallbackUrl =>
      _baca('X_CALLBACK_URL', 'https://$deepLinkHost/auth/x-callback');

  /// Service ID Sign in with Apple (bila memakai alur web di Android).
  static String get appleServiceId => _baca('APPLE_SERVICE_ID', '');

  /// ID dokumen demo yang dipakai saat mode tanpa Firebase aktif.
  static const String demoOwnerId = 'demo-owner';

  /// Nama koleksi Firestore (dipakai service, bukan UI).
  static const String usersCollection = 'users';
  static const String kosCollection = 'kos';
  static const String favoritesSubcollection = 'favorites';
}
