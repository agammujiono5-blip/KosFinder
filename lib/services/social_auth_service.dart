import 'dart:async';
import 'dart:convert';

import 'package:app_links/app_links.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_facebook_auth/flutter_facebook_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:http/http.dart' as http;
import 'package:sign_in_with_apple/sign_in_with_apple.dart';
import 'package:url_launcher/url_launcher.dart';

import '../config/app_config.dart';
import '../config/firebase_config.dart';
import '../models/user_profile.dart';
import '../utils/oauth_pkce.dart';
import 'auth_service.dart';

/// Penyedia login sosial yang didukung.
enum ProviderSosial { google, facebook, x, apple }

/// Login sosial (Job 9) berbasis Firebase Auth:
/// - Google     : google_sign_in -> ID token -> signInWithCredential
/// - Facebook   : flutter_facebook_auth -> access token -> signInWithCredential
/// - X (Twitter): OAuth 2.0 + PKCE di browser -> kode -> token -> Firebase
/// - Apple      : sign_in_with_apple -> ID token -> signInWithCredential
class SocialAuthService {
  SocialAuthService({AuthService? authService})
    : _auth = authService ?? AuthService();

  final AuthService _auth;
  bool _googleSiap = false;

  FirebaseAuth get _firebase => FirebaseSetup.auth;

  /// Menjalankan login [provider]. Melempar error agar Provider dapat
  /// menerjemahkannya menjadi pesan pengguna.
  Future<void> login(ProviderSosial provider) async {
    if (!FirebaseSetup.siap) {
      throw StateError(
        'Firebase belum aktif. Periksa koneksi internet lalu buka ulang '
        'aplikasi.',
      );
    }

    switch (provider) {
      case ProviderSosial.google:
        await _googleLogin();
      case ProviderSosial.facebook:
        await _facebookLogin();
      case ProviderSosial.apple:
        await _appleLogin();
      case ProviderSosial.x:
        await _xLogin();
    }
  }

  // ---------------------------------------------------------------------
  // Google
  // ---------------------------------------------------------------------

  Future<void> _googleLogin() async {
    final GoogleSignIn google = GoogleSignIn.instance;
    if (!_googleSiap) {
      // iOS memakai client ID aplikasi; Android butuh server client ID
      // (client tipe Web) agar ID token diterima Firebase.
      final bool ios =
          defaultTargetPlatform == TargetPlatform.iOS ||
          defaultTargetPlatform == TargetPlatform.macOS;
      final String clientId = ios
          ? AppConfig.googleClientId
          : AppConfig.googleServerClientId;
      await google.initialize(
        clientId: ios && clientId.isEmpty ? null : clientId,
        serverClientId: ios ? null : clientId,
      );
      _googleSiap = true;
    }

    if (!google.supportsAuthenticate()) {
      throw StateError('Login Google tidak tersedia di perangkat ini.');
    }
    final GoogleSignInAccount akun = await google.authenticate();
    final String? idToken = akun.authentication.idToken;
    if (idToken == null || idToken.isEmpty) {
      throw StateError('Google tidak mengembalikan ID token.');
    }

    await _firebase.signInWithCredential(
      GoogleAuthProvider.credential(idToken: idToken),
    );
  }

  // ---------------------------------------------------------------------
  // Facebook
  // ---------------------------------------------------------------------

  Future<void> _facebookLogin() async {
    final LoginResult hasil = await FacebookAuth.instance.login(
      permissions: const <String>['email', 'public_profile'],
    );

    if (hasil.status != LoginStatus.success) {
      throw StateError(hasil.message ?? 'Login Facebook dibatalkan.');
    }
    final String? token = hasil.accessToken?.tokenString;
    if (token == null) {
      throw StateError('Facebook tidak mengembalikan access token.');
    }

    await _firebase.signInWithCredential(
      FacebookAuthProvider.credential(token),
    );
  }

  // ---------------------------------------------------------------------
  // Apple
  // ---------------------------------------------------------------------

  Future<void> _appleLogin() async {
    if (kIsWeb) {
      throw StateError('Login Apple belum didukung di web.');
    }

    final AuthorizationCredentialAppleID kredensial =
        await SignInWithApple.getAppleIDCredential(
          scopes: const <AppleIDAuthorizationScopes>[
            AppleIDAuthorizationScopes.email,
            AppleIDAuthorizationScopes.fullName,
          ],
        );

    await _firebase.signInWithCredential(
      OAuthProvider('apple.com').credential(
        idToken: kredensial.identityToken,
        accessToken: kredensial.authorizationCode,
      ),
    );
  }

  // ---------------------------------------------------------------------
  // X (Twitter) - OAuth 2.0 Authorization Code + PKCE
  // ---------------------------------------------------------------------

  Future<void> _xLogin() async {
    if (AppConfig.xClientId.isEmpty) {
      throw StateError(
        'Login X belum dikonfigurasi. Isi X_CLIENT_ID di file .env.',
      );
    }

    final String verifier = OauthPkce.buatVerifier();
    final String state = OauthPkce.buatState();
    final Uri otorisasi = Uri.https('twitter.com', '/i/oauth2/authorize', {
      'response_type': 'code',
      'client_id': AppConfig.xClientId,
      'redirect_uri': AppConfig.xCallbackUrl,
      'scope': 'users.read tweet.read offline.access',
      'state': state,
      'code_challenge': OauthPkce.tantanganS256(verifier),
      'code_challenge_method': 'S256',
    });

    final String? callback = await _bukaBrowser(otorisasi);
    if (callback == null) {
      throw StateError('Login X dibatalkan atau waktu habis.');
    }

    final Map<String, String> query = OauthPkce.bacaQuery(callback);
    if (query['error'] != null) {
      throw StateError('Login X dibatalkan (${query['error']}).');
    }
    if (query['state'] != state) {
      throw StateError('State OAuth X tidak cocok. Silakan coba lagi.');
    }
    final String? kode = query['code'];
    if (kode == null) {
      throw StateError('X tidak mengembalikan kode otorisasi.');
    }

    final String? accessToken = await _tukarKodeX(kode, verifier);
    if (accessToken == null) {
      throw StateError('Gagal menukar kode otorisasi X menjadi token.');
    }

    await _firebase.signInWithCredential(
      OAuthProvider('twitter.com').credential(accessToken: accessToken),
    );
  }

  /// Menukar `code` menjadi access token di endpoint token X.
  Future<String?> _tukarKodeX(String kode, String verifier) async {
    final Map<String, String> headers = <String, String>{
      'Content-Type': 'application/x-www-form-urlencoded',
    };
    if (AppConfig.xClientSecret.isNotEmpty) {
      headers['Authorization'] =
          'Basic ${base64.encode(utf8.encode('${AppConfig.xClientId}:${AppConfig.xClientSecret}'))}';
    }

    final http.Response resp = await http.post(
      Uri.https('api.twitter.com', '/2/oauth2/token'),
      headers: headers,
      body: <String, String>{
        'grant_type': 'authorization_code',
        'code': kode,
        'redirect_uri': AppConfig.xCallbackUrl,
        'client_id': AppConfig.xClientId,
        'code_verifier': verifier,
      },
    );
    if (resp.statusCode >= 400) {
      debugPrint('Tukar token X gagal: ${resp.statusCode} ${resp.body}');
      return null;
    }
    final Map<String, dynamic> json =
        jsonDecode(resp.body) as Map<String, dynamic>;
    return json['access_token'] as String?;
  }

  /// Membuka browser untuk otorisasi, lalu menunggu URL callback.
  Future<String?> _bukaBrowser(Uri url) async {
    final Uri callback = Uri.parse(AppConfig.xCallbackUrl);
    final AppLinks appLinks = AppLinks();
    StreamSubscription<Uri>? langganan;
    final Completer<String?> selesai = Completer<String?>();

    // Daftarkan listener lebih dulu agar callback yang cepat tidak terlewat.
    langganan = appLinks.uriLinkStream.listen((Uri uri) {
      if (!selesai.isCompleted && _cocok(uri, callback)) {
        selesai.complete(uri.toString());
      }
    }, onError: (Object error) => debugPrint('Callback X error: $error'));

    try {
      final Uri? awal = await appLinks.getInitialLink();
      if (awal != null && _cocok(awal, callback) && !selesai.isCompleted) {
        selesai.complete(awal.toString());
      }

      if (!selesai.isCompleted) {
        final bool dibuka = await launchUrl(
          url,
          mode: LaunchMode.externalApplication,
        );
        if (!dibuka) {
          throw StateError('Browser tidak dapat dibuka untuk login X.');
        }
      }

      return await selesai.future.timeout(
        const Duration(minutes: 5),
        onTimeout: () => null,
      );
    } finally {
      await langganan.cancel();
    }
  }

  /// Callback cocok bila skema & host (dan path bila ada) sama.
  bool _cocok(Uri uri, Uri callback) {
    if (uri.scheme != callback.scheme) return false;
    if (uri.host.toLowerCase() != callback.host.toLowerCase()) return false;
    if (callback.path.isNotEmpty && uri.path != callback.path) return false;
    return true;
  }

  // ---------------------------------------------------------------------
  // Profil
  // ---------------------------------------------------------------------

  /// Memastikan profil `users/{uid}` ada. Login sosial pertama kali tidak
  /// melewati form registrasi, jadi profil dibuat dari data akun Firebase.
  Future<UserProfile?> pastikanProfil() async {
    final User? user = _firebase.currentUser;
    if (user == null) return null;

    final UserProfile? ada = await _auth.ambilProfil(user.uid);
    if (ada != null) return ada;

    final String nama = (user.displayName ?? '').trim();
    final String email = (user.email ?? '').trim();
    final UserProfile profil = UserProfile(
      uid: user.uid,
      nama: nama.isNotEmpty ? nama : email.split('@').first,
      email: email,
      kampus: AppConfig.kampus,
      createdAt: DateTime.now(),
    );
    await _auth.simpanProfil(profil);
    return profil;
  }
}
