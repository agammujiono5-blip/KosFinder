// Nilai FirebaseOptions dibaca dari file .env (lihat .env.example).
// Nilai asli berasal dari `flutterfire configure`.
// ignore_for_file: type=lint
import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

import 'config/app_config.dart';

/// Default [FirebaseOptions] for use with your Firebase apps.
///
/// Example:
/// ```dart
/// import 'firebase_options.dart';
/// // ...
/// await Firebase.initializeApp(
///   options: DefaultFirebaseOptions.currentPlatform,
/// );
/// ```
///
/// Wajib dipanggil setelah `AppConfig.load()` (sudah dilakukan di `main()`).
class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      throw UnsupportedError(
        'DefaultFirebaseOptions have not been configured for web - '
        'you can reconfigure this by running the FlutterFire CLI again.',
      );
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      case TargetPlatform.iOS:
        return ios;
      case TargetPlatform.macOS:
        throw UnsupportedError(
          'DefaultFirebaseOptions have not been configured for macos - '
          'you can reconfigure this by running the FlutterFire CLI again.',
        );
      case TargetPlatform.windows:
        throw UnsupportedError(
          'DefaultFirebaseOptions have not been configured for windows - '
          'you can reconfigure this by running the FlutterFire CLI again.',
        );
      case TargetPlatform.linux:
        throw UnsupportedError(
          'DefaultFirebaseOptions have not been configured for linux - '
          'you can reconfigure this by running the FlutterFire CLI again.',
        );
      default:
        throw UnsupportedError(
          'DefaultFirebaseOptions are not supported for this platform.',
        );
    }
  }

  static FirebaseOptions get android => FirebaseOptions(
    apiKey: _wajib('FIREBASE_ANDROID_API_KEY', AppConfig.firebaseAndroidApiKey),
    appId: _wajib('FIREBASE_ANDROID_APP_ID', AppConfig.firebaseAndroidAppId),
    messagingSenderId: _wajib(
      'FIREBASE_MESSAGING_SENDER_ID',
      AppConfig.firebaseMessagingSenderId,
    ),
    projectId: _wajib('FIREBASE_PROJECT_ID', AppConfig.firebaseProjectId),
    storageBucket: _wajib(
      'FIREBASE_STORAGE_BUCKET',
      AppConfig.firebaseStorageBucket,
    ),
  );

  static FirebaseOptions get ios => FirebaseOptions(
    apiKey: _wajib('FIREBASE_IOS_API_KEY', AppConfig.firebaseIosApiKey),
    appId: _wajib('FIREBASE_IOS_APP_ID', AppConfig.firebaseIosAppId),
    messagingSenderId: _wajib(
      'FIREBASE_MESSAGING_SENDER_ID',
      AppConfig.firebaseMessagingSenderId,
    ),
    projectId: _wajib('FIREBASE_PROJECT_ID', AppConfig.firebaseProjectId),
    storageBucket: _wajib(
      'FIREBASE_STORAGE_BUCKET',
      AppConfig.firebaseStorageBucket,
    ),
    iosBundleId: _wajib(
      'FIREBASE_IOS_BUNDLE_ID',
      AppConfig.firebaseIosBundleId,
    ),
  );

  /// Melempar error yang jelas bila kunci wajib belum diisi di `.env`.
  static String _wajib(String key, String value) {
    if (value.trim().isEmpty) {
      throw StateError(
        'Nilai $key kosong. Isi dulu di file .env (lihat .env.example).',
      );
    }
    return value;
  }
}
