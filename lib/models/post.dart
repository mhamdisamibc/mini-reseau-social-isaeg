import 'package:cloud_firestore/cloud_firestore.dart';

class Post {
  final String id;
  final String auteurId;
  final String texte;
  final List<String> photosUrls;
  final int nbJaime;
  final int nbCommentaires;
  final DateTime? createdAt;

  const Post({
    required this.id,
    required this.auteurId,
    required this.texte,
    this.photosUrls = const [],
    this.nbJaime = 0,
    this.nbCommentaires = 0,
    this.createdAt,
  });

  factory Post.fromMap(String id, Map<String, dynamic> map) {
    final rawPhotos = map['photosUrls'];
    final rawCreatedAt = map['createdAt'];

    return Post(
      id: id,
      auteurId: (map['auteurId'] as String? ?? '').trim(),
      texte: (map['texte'] as String? ?? '').trim(),
      photosUrls: rawPhotos is List
          ? rawPhotos.map((e) => e.toString()).where((e) => e.isNotEmpty).toList()
          : const [],
      nbJaime: (map['nbJaime'] as num?)?.toInt() ?? 0,
      nbCommentaires: (map['nbCommentaires'] as num?)?.toInt() ?? 0,
      createdAt: rawCreatedAt is Timestamp ? rawCreatedAt.toDate() : null,
    );
  }

  Map<String, dynamic> toMap({bool includeServerTimestamp = false}) {
    return {
      'auteurId': auteurId,
      'texte': texte,
      'photosUrls': photosUrls,
      'nbJaime': nbJaime,
      'nbCommentaires': nbCommentaires,
      if (includeServerTimestamp) 'createdAt': FieldValue.serverTimestamp(),
    };
  }

  Post copyWith({
    String? id,
    String? texte,
    List<String>? photosUrls,
    int? nbJaime,
    int? nbCommentaires,
    DateTime? createdAt,
  }) {
    return Post(
      id: id ?? this.id,
      auteurId: auteurId,
      texte: texte ?? this.texte,
      photosUrls: photosUrls ?? this.photosUrls,
      nbJaime: nbJaime ?? this.nbJaime,
      nbCommentaires: nbCommentaires ?? this.nbCommentaires,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}