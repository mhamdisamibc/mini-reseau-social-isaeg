import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../core/constants.dart';
import '../core/errors.dart';

class StorageService {
  final http.Client _client;
  final String _supabaseUrl;
  final String _anonKey;
  final String _bucket;

  StorageService({
    http.Client? client,
    String? supabaseUrl,
    String? anonKey,
    String? bucket,
  })  : _client = client ?? http.Client(),
        _supabaseUrl = (supabaseUrl ?? AppConstants.supabaseUrl).trim(),
        _anonKey = (anonKey ?? AppConstants.supabaseAnonKey).trim(),
        _bucket = (bucket ?? AppConstants.supabasePostImagesBucket).trim();

  Future<String> uploadAvatar({
    required String uid,
    required File compressedImageFile,
  }) async {
    final ts = DateTime.now().millisecondsSinceEpoch;
    return _uploadFile(
      file: compressedImageFile,
      objectPath: '${AppConstants.usersStorageRoot}/$uid/avatar_$ts.jpg',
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

    final batchId = DateTime.now().millisecondsSinceEpoch;
    final urls = <String>[];
    for (var i = 0; i < compressedImageFiles.length; i++) {
      final url = await _uploadFile(
        file: compressedImageFiles[i],
        objectPath: '${AppConstants.usersStorageRoot}/$uid/posts/${batchId}_$i.jpg',
      );
      urls.add(url);
    }
    return urls;
  }

  Future<String> _uploadFile({
    required File file,
    required String objectPath,
  }) async {
    var etape = 'preparation';
    try {
      final existe = await file.exists();
      final length = existe ? await file.length() : -1;
      debugPrint('SUPABASE bucket=$_bucket path=$objectPath '
          'file=${file.path} exists=$existe bytes=$length');

      if (!existe) {
        throw const AppException('Le fichier image est introuvable.');
      }
      if (length > AppConstants.maxStorageImageBytes) {
        throw const AppException(
          'La taille d\'une image dépasse la limite autorisée de 2 Mo.',
        );
      }

      if (_supabaseUrl.isEmpty ||
          _supabaseUrl.contains('YOUR_PROJECT_REF') ||
          _anonKey.isEmpty ||
          _anonKey.contains('YOUR_SUPABASE_ANON_PUBLIC_KEY')) {
        throw const AppException(
          'Veuillez renseigner supabaseUrl et supabaseAnonKey dans AppConstants.',
        );
      }

      etape = 'upload';
      final bytes = await file.readAsBytes();
      final encodedPath = objectPath
          .split('/')
          .map(Uri.encodeComponent)
          .join('/');
      final baseUrl = _supabaseUrl.endsWith('/')
          ? _supabaseUrl.substring(0, _supabaseUrl.length - 1)
          : _supabaseUrl;
      final uploadUri =
      Uri.parse('$baseUrl/storage/v1/object/$_bucket/$encodedPath');

      final response = await _client.post(
        uploadUri,
        headers: {
          'Authorization': 'Bearer $_anonKey',
          'apikey': _anonKey,
          'Content-Type': 'image/jpeg',
          'x-upsert': 'true',
        },
        body: bytes,
      );

      if (response.statusCode < 200 || response.statusCode >= 300) {
        debugPrint('SUPABASE ERROR etape=$etape status=${response.statusCode} '
            'body=${response.body} path=$objectPath');
        throw AppException(
          kDebugMode
              ? 'Téléversement impossible [$etape / ${response.statusCode}] : ${response.body}'
              : 'Erreur lors du téléversement de l\'image.',
        );
      }

      etape = 'getPublicUrl';
      final publicUrl =
          '$baseUrl/storage/v1/object/public/$_bucket/$encodedPath';
      debugPrint('SUPABASE OK url=$publicUrl');
      return publicUrl;
    } on AppException {
      rethrow;
    } catch (e, st) {
      debugPrint('SUPABASE UNEXPECTED etape=$etape error=$e\n$st');
      throw const AppException(
        'Erreur inattendue lors du téléversement de l\'image.',
      );
    }
  }
}