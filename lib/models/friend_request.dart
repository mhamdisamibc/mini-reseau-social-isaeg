import 'package:cloud_firestore/cloud_firestore.dart';

enum FriendRequestStatus {
  enAttente('en_attente'),
  acceptee('acceptee'),
  refusee('refusee');

  final String value;
  const FriendRequestStatus(this.value);

  static FriendRequestStatus fromString(String? raw) {
    switch (raw) {
      case 'acceptee':
        return FriendRequestStatus.acceptee;
      case 'refusee':
        return FriendRequestStatus.refusee;
      case 'en_attente':
      default:
        return FriendRequestStatus.enAttente;
    }
  }
}

class FriendRequest {
  final String id;
  final String demandeurId;
  final String receveurId;
  final FriendRequestStatus statut;
  final DateTime? createdAt;

  const FriendRequest({
    required this.id,
    required this.demandeurId,
    required this.receveurId,
    required this.statut,
    this.createdAt,
  });

  factory FriendRequest.fromMap(String id, Map<String, dynamic> map) {
    final rawCreatedAt = map['createdAt'];
    return FriendRequest(
      id: id,
      demandeurId: (map['demandeurId'] as String? ?? '').trim(),
      receveurId: (map['receveurId'] as String? ?? '').trim(),
      statut: FriendRequestStatus.fromString(map['statut'] as String?),
      createdAt: rawCreatedAt is Timestamp ? rawCreatedAt.toDate() : null,
    );
  }

  Map<String, dynamic> toMap({bool includeServerTimestamp = false}) {
    return {
      'demandeurId': demandeurId,
      'receveurId': receveurId,
      'statut': statut.value,
      if (includeServerTimestamp) 'createdAt': FieldValue.serverTimestamp(),
    };
  }
}