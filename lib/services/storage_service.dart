import 'dart:io';

import 'package:firebase_storage/firebase_storage.dart';

import '../core/constants.dart';
import '../core/errors.dart';

class StorageService {
  final FirebaseStorage _storage;

  StorageService({FirebaseStorage? storage})
      : _storage = storage ?? FirebaseStorage.instance;

  Future<String> uploadAvatar({
    required String uid,
    required File compressedImageFile,
  }) async {
    return _uploadFile(
      file: compressedImageFile,
      storagePath:
      '${AppConstants.usersStorageRoot}/$uid/avatar_${DateTime.now().millisecondsSinceEpoch}.jpg',
    );
  }

  Future<List<String>> uploadPostImages({
    required String uid,
    required List<File> compressedImageFiles,
  }) async {
    if (compressedImageFiles.isEmpty) return const [];
    if (compressedImageFiles.length > AppConstants.maxPostPhotos) {
      throw const AppException(
        'Vous pouvez publier au maximum ${AppConstants.maxPostPhotos} photos.',
      );
    }

    final urls = <String>[];
    for (var i = 0; i < compressedImageFiles.length; i++) {
      final url = await _uploadFile(
        file: compressedImageFiles[i],
        storagePath:
        '${AppConstants.usersStorageRoot}/$uid/posts/${DateTime.now().millisecondsSinceEpoch}_$i.jpg',
      );
      urls.add(url);
    }
    return urls;
  }

  Future<String> _uploadFile({
    required File file,
    required String storagePath,
  }) async {
    try {
      final length = await file.length();
      if (length > AppConstants.maxStorageImageBytes) {
        throw const AppException(
          'La taille d\'une image dépasse la limite autorisée de 2 Mo.',
        );
      }

      final ref = _storage.ref().child(storagePath);
      final metadata = SettableMetadata(contentType: 'image/jpeg');
      final taskSnapshot = await ref.putFile(file, metadata);
      return await taskSnapshot.ref.getDownloadURL();
    } on AppException {
      rethrow;
    } on FirebaseException catch (e) {
      throw AppException(
        e.message ?? 'Erreur lors du téléversement de l\'image.',
      );
    } catch (_) {
      throw const AppException(
        'Erreur inattendue lors du téléversement de l\'image.',
      );
    }
  }
}