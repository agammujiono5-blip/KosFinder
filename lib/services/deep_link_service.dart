import 'dart:async';

import 'package:app_links/app_links.dart';
import 'package:flutter/foundation.dart';

import '../config/app_config.dart';

/// Job 7e: menerima implicit intent dari luar aplikasi.
///
/// Link yang ditangkap:
/// - `https://kosfinder.app/kos/{id}`  (didefinisikan di AndroidManifest)
/// - `kosfinder://kos/{id}`            (skema kustom untuk pengujian adb)
///
/// Hasil parsing berupa id dokumen kos: `kosfinder://kos/seed-01` -> `seed-01`.
class DeepLinkService {
  DeepLinkService({AppLinks? appLinks}) : _appLinks = appLinks ?? AppLinks();

  final AppLinks _appLinks;
  StreamSubscription<Uri>? _langganan;

  /// Dipanggil setiap kali link kos masuk.
  void listen(void Function(String kosId) onKosId) {
    _langganan?.cancel();
    _langganan = _appLinks.uriLinkStream.listen((Uri uri) {
      final String? id = kosIdDariUri(uri);
      if (id != null) {
        onKosId(id);
      } else {
        log('Link diabaikan (bukan /kos/<id>): $uri');
      }
    }, onError: (Object error) => log('Error: $error'));
  }

  /// Link yang membuka aplikasi dari kondisi mati (cold start).
  Future<String?> initialKosId() async {
    try {
      final Uri? uri = await _appLinks.getInitialLink();
      if (uri == null) return null;
      return kosIdDariUri(uri);
    } catch (error) {
      log('Gagal membaca initial link: $error');
      return null;
    }
  }

  void dispose() => _langganan?.cancel();

  /// Log sederhana yang bisa diabaikan/di-*override* saat test.
  @protected
  void log(String pesan) => debugPrint('[DeepLink] $pesan');

  /// Mengambil `<id>` dari path `/kos/<id>` untuk skema kustom maupun HTTPS.
  ///
  /// Contoh:
  /// - kosfinder://kos/seed-01          -> host=kos, path=/seed-01
  /// - https://kosfinder.app/kos/seed-01 -> host=kosfinder.app, path=/kos/seed-01
  static String? kosIdDariUri(Uri uri) {
    final bool skemaKustom = uri.scheme == AppConfig.deepLinkScheme;
    final bool hostResmi =
        uri.scheme == 'https' &&
        uri.host.toLowerCase() == AppConfig.deepLinkHost;

    if (!skemaKustom && !hostResmi) return null;

    final List<String> segmen = uri.pathSegments
        .where((String s) => s.trim().isNotEmpty)
        .toList();

    if (skemaKustom) {
      // Path skema kustom dibaca sebagai [id]; host adalah 'kos'.
      if (uri.host.isNotEmpty && uri.host != 'kos') return null;
      // Skema kustom: id wajib berada tepat setelah host 'kos'.
      // (Uri.parse() menormalkan '../', jadi segmen tunggal tetap aman.)
      if (segmen.length != 1) return null;
      return normalisasi(segmen.first);
    }

    // HTTPS: /kos/<id>
    if (segmen.length < 2) return null;
    if (segmen.first != AppConfig.deepLinkPathPrefix.replaceFirst('/', '')) {
      return null;
    }
    return normalisasi(segmen[1]);
  }

  /// Hanya izinkan karakter ID yang aman (huruf, angka, -, _).
  static String? normalisasi(String id) {
    final String bersih = id.trim();
    if (bersih.isEmpty) return null;
    if (!RegExp(r'^[A-Za-z0-9_-]+$').hasMatch(bersih)) return null;
    return bersih;
  }
}
