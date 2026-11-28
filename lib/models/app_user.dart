import 'package:cloud_firestore/cloud_firestore.dart';

class AppUser {
  final String uid;
  final String nom;
  final String email;
  final String? photoUrl;
  final String bio;
  final DateTime? createdAt;

  const AppUser({
    required this.uid,
    required this.nom,
    required this.email,
    this.photoUrl,
    this.bio = '',
    this.createdAt,
  });

  factory AppUser.fromMap(String id, Map<String, dynamic> map) {
    final rawCreatedAt = map['createdAt'];
    return AppUser(
      uid: id,
      nom: (map['nom'] as String? ?? '').trim(),
      email: (map['email'] as String? ?? '').trim(),
      photoUrl: map['photoUrl'] as String?,
      bio: (map['bio'] as String? ?? '').trim(),
      createdAt: rawCreatedAt is Timestamp ? rawCreatedAt.toDate() : null,
    );
  }

  Map<String, dynamic> toMap({bool includeServerTimestamp = false}) {
    return {
      'nom': nom,
      'email': email,
      'photoUrl': photoUrl,
      'bio': bio,
      if (includeServerTimestamp) 'createdAt': FieldValue.serverTimestamp(),
    };
  }

  AppUser copyWith({
    String? nom,
    String? email,
    String? photoUrl,
    bool clearPhoto = false,
    String? bio,
    DateTime? createdAt,
  }) {
    return AppUser(
      uid: uid,
      nom: nom ?? this.nom,
      email: email ?? this.email,
      photoUrl: clearPhoto ? null : (photoUrl ?? this.photoUrl),
      bio: bio ?? this.bio,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}