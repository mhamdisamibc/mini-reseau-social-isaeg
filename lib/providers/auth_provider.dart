import 'dart:async';
import 'dart:io';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../core/errors.dart';
import '../models/app_user.dart';
import '../repositories/auth_repository.dart';
import '../services/firestore_service.dart';
import '../services/storage_service.dart';
import '../utils/image_helper.dart';

class AuthProvider extends ChangeNotifier {
  final AuthRepository _authRepository;
  final FirestoreService _firestoreService;
  final StorageService _storageService;

  StreamSubscription<User?>? _authSub;
  StreamSubscription<AppUser?>? _profileSub;

  AppUser? _currentUser;
  bool _isLoading = false;
  bool _isInitializing = true;
  String? _errorMessage;

  AuthProvider({
    AuthRepository? authRepository,
    FirestoreService? firestoreService,
    StorageService? storageService,
  })  : _authRepository = authRepository ?? AuthRepository(),
        _firestoreService = firestoreService ?? FirestoreService(),
        _storageService = storageService ?? StorageService() {
    _listenToAuthChanges();
  }

  AppUser? get currentUser => _currentUser;
  bool get isAuthenticated => _authRepository.currentFirebaseUser != null;
  bool get isLoading => _isLoading;
  bool get isInitializing => _isInitializing;
  String? get errorMessage => _errorMessage;

  void _listenToAuthChanges() {
    _authSub = _authRepository.authStateChanges().listen((User? user) async {
      await _profileSub?.cancel();
      _profileSub = null;

      if (user == null) {
        _currentUser = null;
        _isInitializing = false;
        notifyListeners();
        return;
      }

      _profileSub = _firestoreService.watchUserById(user.uid).listen(
            (AppUser? profile) {
          _currentUser = profile;
          _isInitializing = false;
          notifyListeners();
        },
        onError: (_) {
          _isInitializing = false;
          notifyListeners();
        },
      );
    });
  }

  Future<bool> signIn({
    required String email,
    required String password,
  }) async {
    _setBusy(true);
    try {
      final profile = await _authRepository.signIn(
        email: email,
        password: password,
      );
      _currentUser = profile;
      _errorMessage = null;
      notifyListeners();
      return true;
    } on AppException catch (e) {
      _errorMessage = e.message;
      notifyListeners();
      return false;
    } catch (_) {
      _errorMessage = 'Une erreur inattendue est survenue lors de la connexion.';
      notifyListeners();
      return false;
    } finally {
      _setBusy(false);
    }
  }

  Future<bool> signUp({
    required String nom,
    required String email,
    required String password,
    String bio = '',
  }) async {
    _setBusy(true);
    try {
      final profile = await _authRepository.signUp(
        nom: nom,
        email: email,
        password: password,
        bio: bio,
      );
      _currentUser = profile;
      _errorMessage = null;
      notifyListeners();
      return true;
    } on AppException catch (e) {
      _errorMessage = e.message;
      notifyListeners();
      return false;
    } catch (_) {
      _errorMessage = 'Une erreur inattendue est survenue lors de l\'inscription.';
      notifyListeners();
      return false;
    } finally {
      _setBusy(false);
    }
  }

  Future<bool> updateProfile({
    required String nom,
    required String bio,
    File? newAvatarFile,
    bool clearPhoto = false,
  }) async {
    final user = _currentUser;
    if (user == null) return false;

    _setBusy(true);
    try {
      String? photoUrl = user.photoUrl;
      if (newAvatarFile != null) {
        final compressed = await ImageHelper.compressForUpload(newAvatarFile);
        photoUrl = await _storageService.uploadAvatar(
          uid: user.uid,
          compressedImageFile: compressed,
        );
      } else if (clearPhoto) {
        photoUrl = null;
      }

      await _firestoreService.updateUserProfile(
        uid: user.uid,
        nom: nom,
        bio: bio,
        photoUrl: photoUrl,
        clearPhoto: clearPhoto && newAvatarFile == null,
      );

      _currentUser = user.copyWith(
        nom: nom.trim(),
        bio: bio.trim(),
        photoUrl: photoUrl,
        clearPhoto: clearPhoto && newAvatarFile == null,
      );
      _errorMessage = null;
      notifyListeners();
      return true;
    } on AppException catch (e) {
      _errorMessage = e.message;
      notifyListeners();
      return false;
    } catch (_) {
      _errorMessage = 'Impossible de mettre à jour le profil.';
      notifyListeners();
      return false;
    } finally {
      _setBusy(false);
    }
  }

  Future<void> signOut() async {
    _setBusy(true);
    try {
      await _authRepository.signOut();
      _currentUser = null;
      _errorMessage = null;
    } on AppException catch (e) {
      _errorMessage = e.message;
    } finally {
      _setBusy(false);
    }
  }

  void clearError() {
    if (_errorMessage != null) {
      _errorMessage = null;
      notifyListeners();
    }
  }

  void _setBusy(bool value) {
    _isLoading = value;
    notifyListeners();
  }

  @override
  void dispose() {
    _authSub?.cancel();
    _profileSub?.cancel();
    super.dispose();
  }
}