import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';

/// Alat bantu OAuth 2.0 Authorization Code + PKCE (RFC 7636).
///
/// Dipakai login X (Twitter): aplikasi membuat `code_verifier` acak, lalu
/// mengirim `code_challenge` = BASE64URL(SHA256(verifier)) tanpa padding.
class OauthPkce {
  OauthPkce._();

  static const String _charset =
      'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-._~';

  /// Membuat `code_verifier` acak sepanjang 43-128 karakter.
  static String buatVerifier([int panjang = 64, Random? acak]) {
    final Random rng = acak ?? Random.secure();
    final int n = panjang.clamp(43, 128);
    return String.fromCharCodes(
      List<int>.generate(
        n,
        (_) => _charset.codeUnitAt(rng.nextInt(_charset.length)),
      ),
    );
  }

  /// `code_challenge` metode S256 dari [verifier].
  static String tantanganS256(String verifier) {
    final List<int> digest = sha256.convert(ascii.encode(verifier)).bytes;
    return base64Url.encode(digest).replaceAll('=', '');
  }

  /// Nilai acak untuk parameter `state` (anti-CSRF).
  static String buatState([Random? acak]) {
    final Random rng = acak ?? Random.secure();
    return base64Url
        .encode(List<int>.generate(24, (_) => rng.nextInt(256)))
        .replaceAll('=', '');
  }

  /// Mengambil parameter query dari URL callback (mis. `?code=...&state=...`).
  static Map<String, String> bacaQuery(String url) {
    try {
      final Uri uri = Uri.parse(url);
      return <String, String>{
        for (final MapEntry<String, String> e in uri.queryParameters.entries)
          e.key: e.value,
      };
    } on FormatException {
      return <String, String>{};
    }
  }
}
