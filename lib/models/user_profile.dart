import 'package:cloud_firestore/cloud_firestore.dart';

/// Profil pengguna yang disimpan di `users/{uid}`.
class UserProfile {
  const UserProfile({
    required this.uid,
    required this.nama,
    required this.email,
    required this.kampus,
    required this.createdAt,
  });

  final String uid;
  final String nama;
  final String email;
  final String kampus;
  final DateTime createdAt;

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    return UserProfile(
      uid: (json['uid'] ?? '').toString(),
      nama: (json['nama'] ?? '').toString().trim(),
      email: (json['email'] ?? '').toString().trim(),
      kampus: (json['kampus'] ?? '').toString().trim(),
      createdAt: _keTanggal(json['createdAt']),
    );
  }

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'nama': nama,
      'email': email,
      'kampus': kampus,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }

  /// Huruf pertama nama untuk avatar inisial.
  String get inisial {
    final String bersih = nama.trim();
    if (bersih.isEmpty) return '?';
    return bersih.substring(0, 1).toUpperCase();
  }

  UserProfile copyWith({String? nama, String? kampus}) {
    return UserProfile(
      uid: uid,
      nama: nama ?? this.nama,
      email: email,
      kampus: kampus ?? this.kampus,
      createdAt: createdAt,
    );
  }
}

DateTime _keTanggal(Object? nilai) {
  if (nilai is Timestamp) return nilai.toDate();
  if (nilai is DateTime) return nilai;
  if (nilai is int) {
    return nilai < 1000000000000
        ? DateTime.fromMillisecondsSinceEpoch(nilai * 1000)
        : DateTime.fromMillisecondsSinceEpoch(nilai);
  }
  if (nilai is String) return DateTime.tryParse(nilai) ?? DateTime.now();
  return DateTime.now();
}
