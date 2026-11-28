import '../core/constants.dart';

class Validators {
  Validators._();

  static final RegExp _emailRegex = RegExp(
    r'^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$',
  );

  static String? validateName(String? value) {
    final trimmed = (value ?? '').trim();
    if (trimmed.isEmpty) {
      return 'Veuillez saisir votre nom.';
    }
    if (trimmed.length < AppConstants.minNameLength ||
        trimmed.length > AppConstants.maxNameLength) {
      return 'Le nom doit contenir entre ${AppConstants.minNameLength} et ${AppConstants.maxNameLength} caractères.';
    }
    return null;
  }

  static String? validateEmail(String? value) {
    final trimmed = (value ?? '').trim();
    if (trimmed.isEmpty) {
      return 'Veuillez saisir votre adresse e-mail.';
    }
    if (!_emailRegex.hasMatch(trimmed)) {
      return 'Adresse e-mail invalide.';
    }
    return null;
  }

  static String? validatePassword(String? value) {
    final password = value ?? '';
    if (password.isEmpty) {
      return 'Veuillez saisir un mot de passe.';
    }
    if (password.length < 6) {
      return 'Le mot de passe doit contenir au moins 6 caractères.';
    }
    return null;
  }

  static String? validateBio(String? value) {
    final trimmed = (value ?? '').trim();
    if (trimmed.length > AppConstants.maxBioLength) {
      return 'La bio ne doit pas dépasser ${AppConstants.maxBioLength} caractères.';
    }
    return null;
  }

  static String? validatePostContent({
    required String text,
    required int photosCount,
  }) {
    final trimmed = text.trim();
    if (trimmed.isEmpty && photosCount == 0) {
      return 'Ajoutez un texte ou au moins une photo avant de publier.';
    }
    if (trimmed.length > AppConstants.maxPostTextLength) {
      return 'Le texte ne doit pas dépasser ${AppConstants.maxPostTextLength} caractères.';
    }
    if (photosCount > AppConstants.maxPostPhotos) {
      return 'Vous pouvez ajouter au maximum ${AppConstants.maxPostPhotos} photos.';
    }
    return null;
  }

  static String? validateComment(String? value) {
    final trimmed = (value ?? '').trim();
    if (trimmed.length < AppConstants.minCommentLength) {
      return 'Le commentaire ne peut pas être vide.';
    }
    if (trimmed.length > AppConstants.maxCommentLength) {
      return 'Le commentaire ne doit pas dépasser ${AppConstants.maxCommentLength} caractères.';
    }
    return null;
  }
}