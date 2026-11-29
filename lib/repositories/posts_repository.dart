import 'dart:io';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/constants.dart';
import '../core/errors.dart';
import '../models/moderation_result.dart';
import '../models/post.dart';
import '../services/firestore_service.dart';
import '../services/moderation_service.dart';
import '../services/storage_service.dart';
import '../utils/image_helper.dart';

class PostsRepository {
  final FirestoreService _firestoreService;
  final StorageService _storageService;
  final ModerationService _moderationService;

  PostsRepository({
    FirestoreService? firestoreService,
    StorageService? storageService,
    ModerationService? moderationService,
  })  : _firestoreService = firestoreService ?? FirestoreService(),
        _storageService = storageService ?? StorageService(),
        _moderationService = moderationService ?? ModerationService();

  Future<ModerationResult> checkPostModeration({
    required String text,
    List<File> imageFiles = const [],
  }) async {
    final aiImagesBytes = <Uint8List>[];
    for (final file in imageFiles.take(AppConstants.maxPostPhotos)) {
      final bytes = await ImageHelper.compressBytesForAi(file);
      aiImagesBytes.add(bytes);
    }

    return _moderationService.moderatePost(
      text: text,
      compressedImagesBytes: aiImagesBytes,
    );
  }

  Future<Post> createModeratedPost({
    required String auteurId,
    required String texte,
    List<File> imageFiles = const [],
  }) async {
    if (imageFiles.length > AppConstants.maxPostPhotos) {
      throw const AppException(
        'Vous pouvez joindre au maximum ${AppConstants.maxPostPhotos} photos.',
      );
    }

    final moderation = await checkPostModeration(
      text: texte,
      imageFiles: imageFiles,
    );

    if (!moderation.allowed) {
      throw AppException(
        moderation.reason.isNotEmpty
            ? 'Publication refusée : ${moderation.reason}'
            : 'Publication refusée par la modération automatique.',
      );
    }

    final compressedFiles = <File>[];
    for (final file in imageFiles) {
      compressedFiles.add(await ImageHelper.compressForUpload(file));
    }

    final uploadedUrls = compressedFiles.isEmpty
        ? const <String>[]
        : await _storageService.uploadPostImages(
      uid: auteurId,
      compressedImageFiles: compressedFiles,
    );

    final draftPost = Post(
      id: '',
      auteurId: auteurId,
      texte: texte.trim(),
      photosUrls: uploadedUrls,
      createdAt: DateTime.now(),
    );

    final createdId = await _firestoreService.createPost(draftPost);
    return draftPost.copyWith(id: createdId);
  }

  Future<void> deletePost(String postId) => _firestoreService.deletePost(postId);

  Future<List<Post>> fetchFeedPage({
    required List<String> allowedAuthorIds,
    required int limit,
    DocumentSnapshot>? startAfterDoc,
  }) =>
      _firestoreService.fetchFeedPostsPage(
        allowedAuthorIds: allowedAuthorIds,
        limit: limit,
        startAfterDoc: startAfterDoc,
      );

  Stream<List<Post>> watchUserPosts(String authorId) =>
      _firestoreService.watchUserPosts(authorId);

  Stream<bool> watchIsPostLiked({
    required String postId,
    required String userId,
  }) =>
      _firestoreService.watchIsPostLiked(postId: postId, userId: userId);

  Future<void> togglePostLike({
    required String postId,
    required String userId,
  }) =>
      _firestoreService.togglePostLike(postId: postId, userId: userId);

  Stream<QuerySnapshot>> watchPostComments(String postId) =>
      _firestoreService.watchPostComments(postId);

  Future<void> addPostComment({
    required String postId,
    required String auteurId,
    required String auteurNom,
    required String texte,
  }) =>
      _firestoreService.addPostComment(
        postId: postId,
        auteurId: auteurId,
        auteurNom: auteurNom,
        texte: texte,
      );
}