import 'package:firebase_auth/firebase_auth.dart' hide AuthProvider;
import 'package:flutter_test/flutter_test.dart';
import 'package:kosfinder/models/user_profile.dart';
import 'package:kosfinder/providers/auth_provider.dart';
import 'package:kosfinder/services/auth_service.dart';
import 'package:kosfinder/services/social_auth_service.dart';

/// Regresi: `AuthProvider.uid` harus tersedia segera setelah sesi login
/// terbentuk, **tanpa** menunggu dokumen profil di Firestore.
///
/// Bug yang dijaga: dulu `uid` hanya berasal dari `_profil`. Saat pembacaan
/// profil lambat/gagal (offline, aturan Firestore menolak, dll.), pengguna
/// yang sudah login tetap dianggap belum masuk sehingga tombol booking
/// menolak dengan "Masuk dulu…".
class _AuthPalsu extends AuthService {
  _AuthPalsu({this.profil, this.error});

  final UserProfile? profil;
  final Object? error;

  @override
  Future<UserProfile?> ambilProfil([String? uid]) async {
    final Object? e = error;
    if (e != null) throw e;
    return profil;
  }

  @override
  User? get currentUser => null;
}

void main() {
  final UserProfile profil = UserProfile(
    uid: 'uid-uji',
    nama: 'Pengguna Uji',
    email: 'uji@kosfinder.app',
    kampus: 'UNY',
    createdAt: DateTime(2026, 1, 1),
  );

  test(
    'uid tetap tersedia walau profil gagal dibaca (permission-denied)',
    () async {
      final AuthProvider auth = AuthProvider(
        service: _AuthPalsu(
          error: FirebaseException(
            plugin: 'cloud_firestore',
            code: 'permission-denied',
          ),
        ),
        socialService: SocialAuthService(),
      );

      await auth.muatSesiUntukUji('uid-uji');

      // Pengguna dianggap login, dan uid tetap bisa dipakai untuk booking.
      expect(auth.sudahLogin, isTrue);
      expect(auth.uid, 'uid-uji');
      // Disebutkan agar masalah terbaca saat demo.
      expect(auth.pesanError, contains('akses Firestore ditolak'));
    },
  );

  test('uid tersedia walau profil lambat dimuat', () async {
    final AuthProvider auth = AuthProvider(
      service: _AuthPalsu(profil: profil),
      socialService: SocialAuthService(),
    );

    await auth.muatSesiUntukUji('uid-uji');

    expect(auth.uid, 'uid-uji');
    expect(auth.profil?.nama, 'Pengguna Uji');
  });

  test('AuthProvider baru belum login dan uid null', () {
    final AuthProvider auth = AuthProvider(
      service: _AuthPalsu(profil: profil),
      socialService: SocialAuthService(),
    );
    expect(auth.sudahLogin, isFalse);
    expect(auth.uid, isNull);
  });
}
