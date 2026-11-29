import 'package:firebase_auth/firebase_auth.dart';

import '../core/errors.dart';
import '../models/app_user.dart';
import '../services/auth_service.dart';
import '../services/firestore_service.dart';

class AuthRepository {
  final AuthService _authService;
  final FirestoreService _firestoreService;

  AuthRepository({
    AuthService? authService,
    FirestoreService? firestoreService,
  })  : _authService = authService ?? AuthService(),
        _firestoreService = firestoreService ?? FirestoreService();

  User? get currentFirebaseUser => _authService.currentUser;

  Stream<User?> authStateChanges() => _authService.authStateChanges();

  Future<AppUser> signIn({
    required String email,
    required String password,
  }) async {
    final credential = await _authService.signIn(
      email: email,
      password: password,
    );
    final uid = credential.user?.uid;
    if (uid == null) {
      throw const AppException('Utilisateur introuvable après connexion.');
    }

    final existingProfile = await _firestoreService.getUserById(uid);
    if (existingProfile != null) {
      return existingProfile;
    }

    final fallbackUser = AppUser(
      uid: uid,
      nom: email.split('@').first,
      email: email.trim(),
    );
    await _firestoreService.createUserProfile(fallbackUser);
    return fallbackUser;
  }

  Future<AppUser> signUp({
    required String nom,
    required String email,
    required String password,
    String bio = '',
  }) async {
    final credential = await _authService.signUp(
      email: email,
      password: password,
    );
    final uid = credential.user?.uid;
    if (uid == null) {
      throw const AppException('Impossible de créer le compte utilisateur.');
    }

    final newUser = AppUser(
      uid: uid,
      nom: nom.trim(),
      email: email.trim(),
      bio: bio.trim(),
    );

    await _firestoreService.createUserProfile(newUser);
    return newUser;
  }

  Future<void> signOut() => _authService.signOut();
}