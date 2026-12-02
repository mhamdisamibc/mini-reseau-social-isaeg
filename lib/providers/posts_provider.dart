import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../core/constants.dart';
import '../core/errors.dart';
import '../models/post.dart';
import '../repositories/posts_repository.dart';

class PostsProvider extends ChangeNotifier {
  final PostsRepository _postsRepository;

  List<Post> _feedPosts = const [];
  DocumentSnapshot? _lastDoc;
  bool _hasMore = true;
  bool _isLoading = false;
  bool _isPublishing = false;
  String? _errorMessage;

  PostsProvider({PostsRepository? postsRepository})
      : _postsRepository = postsRepository ?? PostsRepository();

  List<Post> get feedPosts => _feedPosts;
  bool get hasMore => _hasMore;
  bool get isLoading => _isLoading;
  bool get isPublishing => _isPublishing;
  String? get errorMessage => _errorMessage;

  Future<void> loadFeed({
    required String currentUserId,
    required List<String> friendIds,
    bool refresh = false,
  }) async {
    debugPrint('FEED load refresh=$refresh uid=$currentUserId friends=${friendIds.length}');
    if (_isLoading) return;
    if (!refresh && !_hasMore) return;

    _isLoading = true;
    if (refresh) {
      _lastDoc = null;
      _hasMore = true;
    }
    notifyListeners();

    try {
      final allowedIds = <String>{currentUserId, ...friendIds}.toList();
      final page = await _postsRepository.fetchFeedPage(
        allowedAuthorIds: allowedIds,
        limit: AppConstants.feedPageSize,
        startAfterDoc: refresh ? null : _lastDoc,
      );
      debugPrint('FEED page size=${page.length}');

      if (refresh) {
        _feedPosts = page;
      } else {
        final existingIds = _feedPosts.map((p) => p.id).toSet();
        _feedPosts = [
          ..._feedPosts,
          ...page.where((p) => !existingIds.contains(p.id)),
        ];
      }

      if (page.length < AppConstants.feedPageSize) {
        _hasMore = false;
      }
      _errorMessage = null;
    } on AppException catch (e) {
      debugPrint('FEED AppException: ${e.message}');
      _errorMessage = e.message;
    } on FirebaseException catch (e) {
      // Le message contient le LIEN de création d'index si un index manque.
      debugPrint('FEED FirebaseException code=${e.code}\n${e.message}');
      _errorMessage = kDebugMode
          ? 'Fil : ${e.code}'
          : 'Impossible de charger les publications.';
    } catch (e, st) {
      debugPrint('FEED ERROR: $e\n$st');
      _errorMessage = 'Impossible de charger les publications.';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> publishPost({
    required String auteurId,
    required String texte,
    List<File> imageFiles = const [],
  }) async {
    debugPrint('PUBLISH START uid=$auteurId imgs=${imageFiles.length}');
    _isPublishing = true;
    notifyListeners();
    try {
      final created = await _postsRepository.createModeratedPost(
        auteurId: auteurId,
        texte: texte,
        imageFiles: imageFiles,
      );
      debugPrint('PUBLISH CREATED id=${created.id}');
      _feedPosts = [created, ..._feedPosts];
      _errorMessage = null;
      notifyListeners();
      return true;
    } on AppException catch (e) {
      debugPrint('PUBLISH AppException: ${e.message}');
      _errorMessage = e.message;
      notifyListeners();
      return false;
    } catch (e, st) {
      debugPrint('PUBLISH ERROR: $e\n$st');
      _errorMessage = 'Une erreur est survenue lors de la publication.';
      notifyListeners();
      return false;
    } finally {
      _isPublishing = false;
      notifyListeners();
    }
  }

  Future<bool> deletePost(String postId) async {
    try {
      await _postsRepository.deletePost(postId);
      _feedPosts = _feedPosts.where((p) => p.id != postId).toList();
      notifyListeners();
      return true;
    } on AppException catch (e) {
      _errorMessage = e.message;
      notifyListeners();
      return false;
    }
  }

  Stream<List<Post>> watchUserPosts(String authorId) =>
      _postsRepository.watchUserPosts(authorId);

  Stream<bool> watchIsPostLiked({
    required String postId,
    required String userId,
  }) =>
      _postsRepository.watchIsPostLiked(postId: postId, userId: userId);

  Future<void> toggleLike({
    required String postId,
    required String userId,
  }) async {
    try {
      await _postsRepository.togglePostLike(postId: postId, userId: userId);
    } on AppException catch (e) {
      _errorMessage = e.message;
      notifyListeners();
    }
  }

  Stream<QuerySnapshot> watchComments(String postId) =>
      _postsRepository.watchPostComments(postId);

  Future<bool> addComment({
    required String postId,
    required String auteurId,
    required String auteurNom,
    required String texte,
  }) async {
    try {
      await _postsRepository.addPostComment(
        postId: postId,
        auteurId: auteurId,
        auteurNom: auteurNom,
        texte: texte,
      );
      return true;
    } on AppException catch (e) {
      _errorMessage = e.message;
      notifyListeners();
      return false;
    }
  }

  void clearError() {
    if (_errorMessage != null) {
      _errorMessage = null;
      notifyListeners();
    }
  }
}