import 'package:flutter_test/flutter_test.dart';
import 'package:kosfinder/utils/oauth_pkce.dart';

void main() {
  group('OauthPkce (login X)', () {
    test('verifier punya panjang valid dan karakter aman', () {
      final String verifier = OauthPkce.buatVerifier();
      expect(verifier.length, greaterThanOrEqualTo(43));
      expect(verifier.length, lessThanOrEqualTo(128));
      expect(RegExp(r'^[A-Za-z0-9\-._~]+$').hasMatch(verifier), isTrue);
    });

    test('tantangan S256 sesuai contoh RFC 7636', () {
      // Contoh resmi RFC 7636 Lampiran B.
      const String verifier = 'dBjftJeZ4CVP-mB92K27uhbUJU1p1r_wW1gFWFOEjXk';
      const String tantangan = 'E9Melhoa2OwvFrEMTJguCHaoeK1t8URWbuGJSstw-cM';
      expect(OauthPkce.tantanganS256(verifier), tantangan);
    });

    test('state acak tidak kosong dan berbeda antar panggilan', () {
      final String a = OauthPkce.buatState();
      final String b = OauthPkce.buatState();
      expect(a, isNotEmpty);
      expect(a, isNot(b));
      expect(a.contains('='), isFalse);
    });

    test('bacaQuery mengambil code dan state dari callback', () {
      final Map<String, String> q = OauthPkce.bacaQuery(
        'https://kosfinder.app/auth/x-callback?state=abc&code=xyz',
      );
      expect(q['state'], 'abc');
      expect(q['code'], 'xyz');
    });

    test('bacaQuery aman untuk URL rusak', () {
      expect(OauthPkce.bacaQuery('bukan url sama sekali'), isEmpty);
    });
  });
}
