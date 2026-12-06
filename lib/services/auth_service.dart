import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../config/app_config.dart';
import '../config/firebase_config.dart';
import '../models/user_profile.dart';

/// Layanan autentikasi Firebase + profil di Cloud Firestore.
///
/// Isi:
/// - daftar, login, logout, reset kata sandi (Firebase Auth);
/// - simpan/baca profil di `users/{uid}` (Firestore);
/// - simpan favorit di `users/{uid}/favorites/{kosId}`.
class AuthService {
  FirebaseAuth get _auth => FirebaseSetup.auth;

  CollectionReference<Map<String, dynamic>> get _users =>
      FirebaseSetup.firestore.collection(AppConfig.usersCollection);

  /// Pengguna yang sedang login, atau null.
  User? get currentUser {
    if (!FirebaseSetup.siap) return null;
    return _auth.currentUser;
  }

  /// Stream status login untuk Provider.
  Stream<User?> get statusStream {
    if (!FirebaseSetup.siap) return const Stream<User?>.empty();
    return _auth.authStateChanges();
  }

  /// Mendaftarkan akun lalu menyimpan profil ke Firestore.
  ///
  /// Jika penulisan profil gagal, akun Auth dihapus lagi agar tidak ada
  /// akun "setengah jadi".
  Future<UserProfile> register({
    required String email,
    required String password,
    required String nama,
    required String kampus,
  }) async {
    final UserCredential credential = await _auth
        .createUserWithEmailAndPassword(
          email: email.trim(),
          password: password,
        );

    final User user = credential.user!;
    final UserProfile profil = UserProfile(
      uid: user.uid,
      nama: nama.trim(),
      email: email.trim(),
      kampus: kampus.trim().isEmpty ? AppConfig.kampus : kampus.trim(),
      createdAt: DateTime.now(),
    );

    try {
      await user.updateDisplayName(profil.nama);
      await _users.doc(user.uid).set(profil.toMap());
    } catch (error) {
      // Rollback: jangan tinggalkan akun tanpa profil.
      await user.delete().catchError((_) {});
      rethrow;
    }

    return profil;
  }

  Future<User> login({required String email, required String password}) async {
    final UserCredential credential = await _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    return credential.user!;
  }

  Future<void> logout() => _auth.signOut();

  Future<void> kirimResetPassword(String email) =>
      _auth.sendPasswordResetEmail(email: email.trim());

  /// Membaca profil dari Firestore. Null jika belum login / dokumen kosong.
  ///
  /// Dibatasi waktu tunggu: Firestore mengantre permintaan saat tidak ada
  /// koneksi dan baru menyelesaikannya setelah sinkron. Tanpa batas, status
  /// login bisa "menggantung" walau sesi Firebase Auth sudah aktif.
  Future<UserProfile?> ambilProfil([String? uid]) async {
    final String? id = uid ?? currentUser?.uid;
    if (id == null) return null;

    final DocumentSnapshot<Map<String, dynamic>> snapshot = await _users
        .doc(id)
        .get()
        .timeout(const Duration(seconds: 8));
    final Map<String, dynamic>? data = snapshot.data();
    if (data == null) return null;

    return UserProfile.fromJson(<String, dynamic>{'uid': id, ...data});
  }

  /// Menyimpan profil baru (dipakai login sosial saat dokumen belum ada).
  Future<void> simpanProfil(UserProfile profil) async {
    await _users.doc(profil.uid).set(profil.toMap());
    final User? user = currentUser;
    if (user != null && profil.nama.trim().isNotEmpty) {
      await user.updateDisplayName(profil.nama.trim()).catchError((_) {});
    }
  }

  /// Memperbarui nama dan kampus pengguna.
  Future<void> updateProfil({
    required String nama,
    required String kampus,
  }) async {
    final String? uid = currentUser?.uid;
    if (uid == null) {
      throw StateError('Pengguna belum login.');
    }

    await _users.doc(uid).update(<String, dynamic>{
      'nama': nama.trim(),
      'kampus': kampus.trim(),
    });
    await _auth.currentUser?.updateDisplayName(nama.trim());
  }

  // ---------------------------------------------------------------------
  // Favorit: disimpan sebagai subkoleksi users/{uid}/favorites/{kosId}
  // ---------------------------------------------------------------------

  CollectionReference<Map<String, dynamic>> _favorites(String uid) =>
      _users.doc(uid).collection(AppConfig.favoritesSubcollection);

  Future<void> tambahFavorit(String kosId) async {
    final String? uid = currentUser?.uid;
    if (uid == null) return;
    await _favorites(uid).doc(kosId).set(<String, dynamic>{
      'kosId': kosId,
      'dibuat': FieldValue.serverTimestamp(),
    });
  }

  Future<void> hapusFavorit(String kosId) async {
    final String? uid = currentUser?.uid;
    if (uid == null) return;
    await _favorites(uid).doc(kosId).delete();
  }

  Future<Set<String>> ambilFavorit() async {
    final String? uid = currentUser?.uid;
    if (uid == null) return <String>{};

    final QuerySnapshot<Map<String, dynamic>> snapshot = await _favorites(uid)
        .get();
    return snapshot.docs
        .map((QueryDocumentSnapshot<Map<String, dynamic>> doc) => doc.id)
        .toSet();
  }
}
