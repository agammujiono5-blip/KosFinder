import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/kos.dart';
import '../utils/formatters.dart';
import 'intent_result.dart';

/// Job 7: implicit intent lewat Flutter.
///
/// - Telepon    -> URI `tel:<nomor>` (padanan ACTION_DIAL + URI tel)
/// - WhatsApp   -> `https://wa.me/<nomor>` (padanan ACTION_VIEW + URI http)
/// - Buka di Maps -> URI geo:lat,lng?q=nama (padanan "geo:0,0?q=")
/// - Bagikan    -> share_plus, teks biasa
///   (padanan ShareCompat.IntentBuilder)
///
/// Nomor kontak berasal dari data kos yang dikumpulkan lewat Google Maps.
/// Setiap intent keluar didahului pengecekan `canLaunchUrl()` sebagai
/// padanan `resolveActivity() != null`. Jika gagal, UI menampilkan SnackBar
/// dan log ditulis lewat [debugPrint].
class IntentService {
  IntentService({SharePlus? share}) : _share = share ?? SharePlus.instance;

  final SharePlus _share;

  // ---------------------------------------------------------------------
  // (a) Phone call
  // ---------------------------------------------------------------------

  /// URI `tel:` dari [Kos.telepon].
  ///
  /// Kosong bila nomor kosong/tidak valid supaya UI bisa menampilkan pesan
  /// "Nomor belum tersedia" tanpa memanggil intent yang salah.
  Uri? uriTelepon(Kos kos) {
    final String nomor = kos.teleponBersih;
    if (!kos.teleponValid) return null;
    return Uri(scheme: 'tel', path: nomor);
  }

  /// Membuka aplikasi telepon (ACTION_DIAL, bukan langsung menelepon).
  Future<IntentResult> bukaTelepon(Kos kos) async {
    final Uri? uri = uriTelepon(kos);
    if (uri == null) {
      return _gagal(
        'Telepon',
        kos.telepon.trim().isEmpty
            ? 'Nomor telepon kos ini belum tersedia.'
            : 'Nomor telepon tidak valid: ${kos.telepon}',
      );
    }

    if (!await canLaunchUrl(uri)) {
      return _gagal('Telepon', 'Tidak ada aplikasi telepon untuk $uri');
    }

    final bool ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    return ok
        ? IntentResult.sukses
        : _gagal('Telepon', 'Aplikasi telepon gagal dibuka.');
  }

  // ---------------------------------------------------------------------
  // (b) WhatsApp chat
  // ---------------------------------------------------------------------

  /// Link chat WhatsApp dengan pesan pembuka berisi nama kos.
  Uri? uriWhatsApp(Kos kos) {
    if (!kos.teleponValid) return null;
    final String teks =
        'Halo, saya melihat *${kos.nama}* di KosFinder. '
        'Apakah kamarnya masih tersedia?';
    return Uri.parse(
      'https://wa.me/${kos.nomorWhatsApp}?text=${Uri.encodeComponent(teks)}',
    );
  }

  Future<IntentResult> bukaWhatsApp(Kos kos) async {
    final Uri? uri = uriWhatsApp(kos);
    if (uri == null) {
      return _gagal(
        'WhatsApp',
        kos.telepon.trim().isEmpty
            ? 'Nomor WhatsApp kos ini belum tersedia.'
            : 'Nomor WhatsApp tidak valid: ${kos.telepon}',
      );
    }

    if (!await canLaunchUrl(uri)) {
      return _gagal(
        'WhatsApp',
        'WhatsApp atau browser tidak bisa membuka ${uri.host}.',
      );
    }

    final bool ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    return ok
        ? IntentResult.sukses
        : _gagal('WhatsApp', 'WhatsApp gagal dibuka.');
  }

  // ---------------------------------------------------------------------
  // (c) Open location (Google Maps)
  // ---------------------------------------------------------------------

  /// URI peta dengan koordinat hasil geocoding.
  ///
  /// Format persis seperti yang diminta lab sheet: `geo:lat,lng?q=nama kos`.
  Uri uriLokasi(Kos kos) {
    final String koordinat =
        '${kos.lat.toStringAsFixed(6)},${kos.lng.toStringAsFixed(6)}';
    // encodeComponent supaya nama ber-spasi & "&" aman di query.
    return Uri.parse('geo:$koordinat?q=${Uri.encodeComponent(kos.nama)}');
  }

  Future<IntentResult> bukaLokasi(Kos kos) async {
    final Uri geo = uriLokasi(kos);

    // canLaunchUrl() = padanan resolveActivity() != null.
    if (await canLaunchUrl(geo)) {
      try {
        // launchUrl membawa Intent(ACTION_VIEW, geo:...) ke aplikasi peta
        // apa pun yang terpasang (Google Maps, Waze, dsb.).
        await launchUrl(geo, mode: LaunchMode.externalApplication);
        return IntentResult.sukses;
      } catch (error) {
        debugPrint('[IntentService] launch geo: gagal: $error');
      }
    }

    // Fallback: Google Maps lewat HTTPS (tetap di daftar <queries>).
    final Uri web = Uri.parse(
      'https://www.google.com/maps/search/?api=1'
      '&query=${kos.lat},${kos.lng}',
    );

    if (!await canLaunchUrl(web)) {
      return _gagal(
        'Peta',
        'Tidak ada aplikasi peta atau browser untuk '
            'membuka ${kos.nama}.',
      );
    }

    final bool ok = await launchUrl(web, mode: LaunchMode.externalApplication);
    return ok
        ? IntentResult.sukses
        : _gagal('Peta', 'Aplikasi peta gagal dibuka.');
  }

  // ---------------------------------------------------------------------
  // (d) Share text
  // ---------------------------------------------------------------------

  /// Teks bagikan: nama kos, harga, alamat, nomor, dan link peta.
  String teksBagikan(Kos kos) {
    final String alamat = kos.alamat.trim().isEmpty ? '-' : kos.alamat.trim();
    final String peta =
        'https://www.google.com/maps/search/?api=1'
        '&query=${kos.lat},${kos.lng}';
    final String nomor = kos.telepon.trim().isEmpty ? '-' : kos.telepon.trim();

    return 'Cek kos ini di KosFinder!\n'
        '\n'
        '🏠 ${kos.nama}\n'
        '💰 ${Formatters.rupiah(kos.harga)} / bulan\n'
        '📍 $alamat\n'
        '📞 $nomor\n'
        '🗺️ Link peta: $peta';
  }

  Future<IntentResult> bagikan(Kos kos, {Rect? asalTombol}) async {
    try {
      // share_plus butuh sharePositionOrigin di iPad agar sheet muncul.
      await _share.share(
        ShareParams(
          text: teksBagikan(kos),
          subject: 'Rekomendasi kos: ${kos.nama}',
          sharePositionOrigin: asalTombol,
        ),
      );
      return IntentResult.sukses;
    } catch (error) {
      return _gagal('Bagikan', 'Gagal membuka menu bagikan: $error');
    }
  }

  // ---------------------------------------------------------------------

  /// Padanan `Log.w` + pesan untuk SnackBar.
  IntentResult _gagal(String aksi, String pesan) {
    debugPrint('[IntentService] $aksi gagal: $pesan');
    return IntentResult(false, pesan);
  }
}
