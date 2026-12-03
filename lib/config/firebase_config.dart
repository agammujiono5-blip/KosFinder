import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

import '../firebase_options.dart';

/// Titik masuk tunggal ke Firebase.
///
/// Proyek Firebase yang dipakai memakai Firestore
/// Enterprise dengan ID database `default`, sehingga semua akses Firestore
/// harus lewat [firestore] dan tidak boleh memakai `FirebaseFirestore.instance`
/// (yang mengarah ke database `(default)`).
///
/// Jika nanti memakai proyek Firebase standar, ganti [databaseId] menjadi
/// `(default)`.
class FirebaseSetup {
  FirebaseSetup._();

  static const String databaseId = 'default';

  static bool _siap = false;

  /// Apakah Firebase berhasil diinisialisasi saat aplikasi dibuka.
  static bool get siap => _siap;

  /// Dipanggil sekali dari `main()`.
  ///
  /// Kegagalan tidak membuat aplikasi berhenti: layar tetap terbuka dan
  /// data kos dibaca dari cache sqflite.
  static Future<void> initialize() async {
    try {
      if (Firebase.apps.isEmpty) {
        await Firebase.initializeApp(
          options: DefaultFirebaseOptions.currentPlatform,
        );
      }
      _siap = true;
    } catch (error, stack) {
      _siap = false;
      debugPrint('Firebase gagal diinisialisasi: $error');
      debugPrintStack(stackTrace: stack);
    }
  }

  /// Instance Firebase Auth. Melempar [StateError] jika Firebase belum siap.
  static FirebaseAuth get auth {
    _pastikanSiap();
    return FirebaseAuth.instance;
  }

  /// Instance Firestore yang menunjuk ke database proyek ini.
  static FirebaseFirestore get firestore {
    _pastikanSiap();
    return FirebaseFirestore.instanceFor(
      app: Firebase.app(),
      databaseId: databaseId,
    );
  }

  static void _pastikanSiap() {
    if (!_siap) {
      throw StateError(
        'Firebase belum siap. Periksa koneksi internet lalu buka ulang aplikasi.',
      );
    }
  }
}
