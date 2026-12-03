import 'package:flutter/material.dart';

import '../routes.dart';
import 'deep_link_service.dart';

/// Membuka Detail Kos dari link masuk.
///
/// Dipakai oleh `main.dart` dengan `navigatorKey` global dan oleh test
/// widget dengan Navigator lokal, sehingga alur deep link bisa diuji.
///
/// Kunci layanan ini adalah [navigatorKey]: service tidak menyentuh
/// Navigator sebelum `MaterialApp` siap.
class DeepLinkHandler {
  DeepLinkHandler({
    required this.navigatorKey,
    required this.service,
    this.delay = const Duration(milliseconds: 2200),
  });

  /// Navigator Nav global aplikasi (dari main.dart).
  final GlobalKey<NavigatorState> navigatorKey;

  /// Service yang membaca initial link & stream link.
  final DeepLinkService service;

  /// Jeda sebelum membuka detail, agar tidak menimpa splash.
  final Duration delay;

  bool _aktif = false;

  /// Mulai mendengarkan:
  /// 1. link awal (aplikasi dibuka dari link),
  /// 2. link berikutnya saat aplikasi sudah berjalan.
  void mulai() {
    if (_aktif) return;
    _aktif = true;

    service.listen((String id) => _tunda(() => buka(id)));

    service.initialKosId().then((String? id) {
      if (id != null) _tunda(() => buka(id));
    });
  }

  /// Membuka route /detail-from-link dengan arguemnt id kos.
  void buka(String kosId) {
    final NavigatorState? navigator = navigatorKey.currentState;
    if (navigator == null) {
      debugPrint('Navigator belum siap, link $kosId diabaikan.');
      return;
    }
    navigator.pushNamed(AppRoutes.detailFromLink, arguments: kosId);
  }

  void _tunda(void Function() aksi) {
    Future<void>.delayed(delay, () {
      if (navigatorKey.currentState == null) return;
      aksi();
    });
  }

  void dispose() => service.dispose();
}
