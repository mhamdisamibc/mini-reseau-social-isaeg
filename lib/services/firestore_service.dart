import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../core/constants.dart';
import '../core/errors.dart';
import '../models/app_user.dart';
import '../models/friend_request.dart';
import '../models/post.dart';

class FirestoreService {
  final FirebaseFirestore _firestore;

  FirestoreService({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  CollectionReference get _usersRef =>
      _firestore.collection(AppConstants.usersCollection);

  CollectionReference get _requestsRef =>
      _firestore.collection(AppConstants.requestsCollection);

  CollectionReference get _postsRef =>
      _firestore.collection(AppConstants.postsCollection);

  // ---------------- USERS ----------------

  Future<void> createUserProfile(AppUser user) async {
    try {
      await _usersRef
          .doc(user.uid)
          .set(user.toMap(includeServerTimestamp: true));
    } on FirebaseException catch (e) {
      throw AppException(
        e.message ?? 'Erreur lors de la création du profil utilisateur.',
      );
    } catch (_) {
      throw const AppException(
        'Erreur inattendue lors de la création du profil.',
      );
    }
  }

  Future<AppUser?> getUserById(String uid) async {
    try {
      final doc = await _usersRef.doc(uid).get();
      if (!doc.exists || doc.data() == null) return null;
      return AppUser.fromMap(doc.id, doc.data()! as Map<String, dynamic>);
    } on FirebaseException catch (e) {
      throw AppException(
        e.message ?? 'Erreur lors de la récupération du profil.',
      );
    } catch (_) {
      throw const AppException(
        'Erreur inattendue lors de la lecture du profil.',
      );
    }
  }

  Stream<AppUser?> watchUserById(String uid) {
    return _usersRef.doc(uid).snapshots().map((doc) {
      if (!doc.exists || doc.data() == null) return null;
      return AppUser.fromMap(doc.id, doc.data()! as Map<String, dynamic>);
    });
  }

  Future<void> updateUserProfile({
    required String uid,
    String? nom,
    String? bio,
    String? photoUrl,
    bool clearPhoto = false,
  }) async {
    try {
      final updates = <String, dynamic>{};
      if (nom != null) updates['nom'] = nom.trim();
      if (bio != null) updates['bio'] = bio.trim();
      if (clearPhoto) {
        updates['photoUrl'] = null;
      } else if (photoUrl != null) {
        updates['photoUrl'] = photoUrl;
      }

      if (updates.isEmpty) return;
      await _usersRef.doc(uid).update(updates);
    } on FirebaseException catch (e) {
      throw AppException(
        e.message ?? 'Erreur lors de la mise à jour du profil.',
      );
    } catch (_) {
      throw const AppException(
        'Erreur inattendue lors de la mise à jour du profil.',
      );
    }
  }

  Future<List<AppUser>> getAllUsersExcept(String currentUserId) async {
    try {
      final snapshot = await _usersRef.get();
      return snapshot.docs
          .where((doc) => doc.id != currentUserId)
          .map(
            (doc) => AppUser.fromMap(doc.id, doc.data()! as Map<String, dynamic>),
      )
          .toList();
    } on FirebaseException catch (e) {
      throw AppException(
        e.message ?? 'Erreur lors du chargement des utilisateurs.',
      );
    } catch (_) {
      throw const AppException(
        'Erreur inattendue lors du chargement des utilisateurs.',
      );
    }
  }

  Future<List<AppUser>> getUsersByIds(List<String> ids) async {
    if (ids.isEmpty) return const [];
    try {
      final results = <AppUser>[];
      for (var i = 0; i < ids.length; i += AppConstants.whereInChunkSize) {
        final chunk = ids.sublist(
          i,
          (i + AppConstants.whereInChunkSize).clamp(0, ids.length),
        );
        final snapshot = await _usersRef
            .where(FieldPath.documentId, whereIn: chunk)
            .get();
        results.addAll(
          snapshot.docs.map(
                (doc) => AppUser.fromMap(doc.id, doc.data()! as Map<String, dynamic>),
          ),
        );
      }
      return results;
    } on FirebaseException catch (e) {
      throw AppException(
        e.message ?? 'Erreur lors du chargement des profils.',
      );
    } catch (_) {
      throw const AppException(
        'Erreur inattendue lors du chargement des profils.',
      );
    }
  }

  // ---------------- FRIENDS & REQUESTS ----------------

  Stream<List<String>> watchFriendIds(String uid) {
    return _usersRef
        .doc(uid)
        .collection(AppConstants.friendsSubcollection)
        .snapshots()
        .map((snap) => snap.docs.map((doc) => doc.id).toList());
  }

  Future<List<String>> getFriendIdsOnce(String uid) async {
    try {
      final snap = await _usersRef
          .doc(uid)
          .collection(AppConstants.friendsSubcollection)
          .get();
      return snap.docs.map((doc) => doc.id).toList();
    } on FirebaseException catch (e) {
      throw AppException(
        e.message ?? 'Erreur lors du chargement de la liste d\'amis.',
      );
    } catch (_) {
      throw const AppException(
        'Erreur inattendue lors du chargement des amis.',
      );
    }
  }

  Stream<List<FriendRequest>> watchIncomingRequests(String uid) {
    return _requestsRef
        .where('receveurId', isEqualTo: uid)
        .where('statut', isEqualTo: FriendRequestStatus.enAttente.value)
        .snapshots()
        .map(
          (snap) => snap.docs
          .map(
            (doc) => FriendRequest.fromMap(
          doc.id,
          doc.data()! as Map<String, dynamic>,
        ),
      )
          .toList(),
    );
  }

  Stream<List<FriendRequest>> watchOutgoingRequests(String uid) {
    return _requestsRef
        .where('demandeurId', isEqualTo: uid)
        .where('statut', isEqualTo: FriendRequestStatus.enAttente.value)
        .snapshots()
        .map(
          (snap) => snap.docs
          .map(
            (doc) => FriendRequest.fromMap(
          doc.id,
          doc.data()! as Map<String, dynamic>,
        ),
      )
          .toList(),
    );
  }

  Future<void> sendFriendRequest({
    required String demandeurId,
    required String receveurId,
  }) async {
    try {
      if (demandeurId == receveurId) {
        throw const AppException(
          'Vous ne pouvez pas vous envoyer une demande d\'ami.',
        );
      }

      final existing = await _requestsRef
          .where('demandeurId', isEqualTo: demandeurId)
          .where('receveurId', isEqualTo: receveurId)
          .where('statut', isEqualTo: FriendRequestStatus.enAttente.value)
          .get();

      if (existing.docs.isNotEmpty) {
        throw const AppException('Une demande d\'ami est déjà en attente.');
      }

      await _requestsRef.add({
        'demandeurId': demandeurId,
        'receveurId': receveurId,
        'statut': FriendRequestStatus.enAttente.value,
        'createdAt': FieldValue.serverTimestamp(),
      });
    } on AppException {
      rethrow;
    } on FirebaseException catch (e) {
      throw AppException(
        e.message ?? 'Erreur lors de l\'envoi de la demande d\'ami.',
      );
    } catch (_) {
      throw const AppException(
        'Erreur inattendue lors de l\'envoi de la demande.',
      );
    }
  }

  Future<void> acceptFriendRequest(FriendRequest request) async {
    try {
      final requestDocRef = _requestsRef.doc(request.id);
      final senderFriendRef = _usersRef
          .doc(request.demandeurId)
          .collection(AppConstants.friendsSubcollection)
          .doc(request.receveurId);
      final receiverFriendRef = _usersRef
          .doc(request.receveurId)
          .collection(AppConstants.friendsSubcollection)
          .doc(request.demandeurId);

      await _firestore.runTransaction((tx) async {
        final snap = await tx.get(requestDocRef);
        if (!snap.exists) {
          throw const AppException('Cette demande d\'ami n\'existe plus.');
        }

        tx.update(requestDocRef, {
          'statut': FriendRequestStatus.acceptee.value,
        });
        tx.set(senderFriendRef, {
          'since': FieldValue.serverTimestamp(),
        });
        tx.set(receiverFriendRef, {
          'since': FieldValue.serverTimestamp(),
        });
      });
    } on AppException {
      rethrow;
    } on FirebaseException catch (e) {
      throw AppException(
        e.message ?? 'Erreur lors de l\'acceptation de la demande.',
      );
    } catch (_) {
      throw const AppException(
        'Erreur inattendue lors de l\'acceptation de la demande.',
      );
    }
  }

  Future<void> declineFriendRequest(String requestId) async {
    try {
      await _requestsRef.doc(requestId).update({
        'statut': FriendRequestStatus.refusee.value,
      });
    } on FirebaseException catch (e) {
      throw AppException(
        e.message ?? 'Erreur lors du refus de la demande.',
      );
    } catch (_) {
      throw const AppException(
        'Erreur inattendue lors du refus de la demande.',
      );
    }
  }

  // ---------------- POSTS, LIKES & COMMENTS ----------------

  Future<String> createPost(Post post) async {
    try {
      final docRef = await _postsRef.add(
        post.toMap(includeServerTimestamp: true),
      );
      return docRef.id;
    } on FirebaseException catch (e) {
      throw AppException(
        e.message ?? 'Erreur lors de la publication du post.',
      );
    } catch (_) {
      throw const AppException(
        'Erreur inattendue lors de la publication du post.',
      );
    }
  }

  Future<void> deletePost(String postId) async {
    try {
      await _postsRef.doc(postId).delete();
    } on FirebaseException catch (e) {
      throw AppException(
        e.message ?? 'Erreur lors de la suppression du post.',
      );
    } catch (_) {
      throw const AppException(
        'Erreur inattendue lors de la suppression du post.',
      );
    }
  }

  Future<List<Post>> fetchFeedPostsPage({
    required List<String> allowedAuthorIds,
    required int limit,
    DocumentSnapshot? startAfterDoc,
  }) async {
    if (allowedAuthorIds.isEmpty) {
      debugPrint('FEED QUERY: allowedAuthorIds is empty');
      return const [];
    }
    try {
      final allPosts = <Post>[];
      for (var i = 0;
      i < allowedAuthorIds.length;
      i += AppConstants.whereInChunkSize) {
        final chunk = allowedAuthorIds.sublist(
          i,
          (i + AppConstants.whereInChunkSize).clamp(0, allowedAuthorIds.length),
        );

        Query query = _postsRef
            .where('auteurId', whereIn: chunk)
            .orderBy('createdAt', descending: true)
            .limit(limit);

        if (startAfterDoc != null) {
          query = query.startAfterDocument(startAfterDoc);
        }

        final snap = await query.get();
        debugPrint(
          'FEED CHUNK docs=${snap.docs.length} chunkSize=${chunk.length}',
        );
        allPosts.addAll(
          snap.docs.map(
                (doc) => Post.fromMap(doc.id, doc.data()! as Map<String, dynamic>),
          ),
        );
      }

      allPosts.sort((a, b) {
        final aTime = a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
        final bTime = b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
        return bTime.compareTo(aTime);
      });

      return allPosts.take(limit).toList();
    } on FirebaseException catch (e) {
      debugPrint(
        'FIRESTORE FEED ERROR code=${e.code} msg=${e.message}',
      );
      throw AppException(
        e.message ?? 'Erreur lors du chargement du fil d\'actualité.',
      );
    } catch (e, st) {
      debugPrint('FIRESTORE FEED UNEXPECTED ERROR: $e\n$st');
      throw const AppException(
        'Erreur inattendue lors du chargement des posts.',
      );
    }
  }

  Stream<List<Post>> watchUserPosts(String authorId) {
    return _postsRef
        .where('auteurId', isEqualTo: authorId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map(
          (snap) => snap.docs
          .map(
            (doc) => Post.fromMap(doc.id, doc.data()! as Map<String, dynamic>),
      )
          .toList(),
    );
  }

  Stream<bool> watchIsPostLiked({
    required String postId,
    required String userId,
  }) {
    return _postsRef
        .doc(postId)
        .collection(AppConstants.likesSubcollection)
        .doc(userId)
        .snapshots()
        .map((doc) => doc.exists);
  }

  Future<void> togglePostLike({
    required String postId,
    required String userId,
  }) async {
    try {
      final postRef = _postsRef.doc(postId);
      final likeRef =
      postRef.collection(AppConstants.likesSubcollection).doc(userId);

      await _firestore.runTransaction((tx) async {
        final likeSnap = await tx.get(likeRef);
        final postSnap = await tx.get(postRef);
        if (!postSnap.exists) return;

        final data = postSnap.data() as Map<String, dynamic>?;
        final currentCount = (data?['nbJaime'] as num?)?.toInt() ?? 0;

        if (likeSnap.exists) {
          tx.delete(likeRef);
          tx.update(postRef, {
            'nbJaime': currentCount > 0 ? currentCount - 1 : 0,
          });
        } else {
          tx.set(likeRef, {'createdAt': FieldValue.serverTimestamp()});
          tx.update(postRef, {'nbJaime': currentCount + 1});
        }
      });
    } on FirebaseException catch (e) {
      throw AppException(
        e.message ?? 'Erreur lors de la mise à jour du like.',
      );
    } catch (_) {
      throw const AppException(
        'Erreur inattendue lors de la mise à jour du like.',
      );
    }
  }

  Stream<QuerySnapshot> watchPostComments(String postId) {
    return _postsRef
        .doc(postId)
        .collection(AppConstants.commentsSubcollection)
        .orderBy('createdAt', descending: false)
        .snapshots();
  }

  Future<void> addPostComment({
    required String postId,
    required String auteurId,
    required String auteurNom,
    required String texte,
  }) async {
    try {
      final postRef = _postsRef.doc(postId);
      final commentRef =
      postRef.collection(AppConstants.commentsSubcollection).doc();

      await _firestore.runTransaction((tx) async {
        final postSnap = await tx.get(postRef);
        if (!postSnap.exists) {
          throw const AppException('Ce post n\'existe plus.');
        }
        final data = postSnap.data() as Map<String, dynamic>?;
        final currentCount = (data?['nbCommentaires'] as num?)?.toInt() ?? 0;

        tx.set(commentRef, {
          'auteurId': auteurId,
          'auteurNom': auteurNom,
          'texte': texte.trim(),
          'createdAt': FieldValue.serverTimestamp(),
        });
        tx.update(postRef, {'nbCommentaires': currentCount + 1});
      });
    } on AppException {
      rethrow;
    } on FirebaseException catch (e) {
      throw AppException(
        e.message ?? 'Erreur lors de l\'ajout du commentaire.',
      );
    } catch (_) {
      throw const AppException(
        'Erreur inattendue lors de l\'ajout du commentaire.',
      );
    }
  }
}