import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:path_provider/path_provider.dart';

import '../core/constants.dart';
import '../core/errors.dart';

class ImageHelper {
  ImageHelper._();

  static Future<File> compressForUpload(
      File sourceFile, {
        int maxSide = AppConstants.uploadImageMaxSide,
        int quality = 82,
      }) async {
    final tempDir = await getTemporaryDirectory();
    final targetPath =
        '${tempDir.path}/upload_${DateTime.now().microsecondsSinceEpoch}.jpg';

    final compressed = await FlutterImageCompress.compressAndGetFile(
      sourceFile.absolute.path,
      targetPath,
      minWidth: maxSide,
      minHeight: maxSide,
      quality: quality,
      format: CompressFormat.jpeg,
    );

    final resultFile = compressed != null ? File(compressed.path) : sourceFile;
    final sizeInBytes = await resultFile.length();

    if (sizeInBytes > AppConstants.maxStorageImageBytes) {
      throw const AppException(
        'La taille de l\'image dépasse la limite autorisée de 2 Mo.',
      );
    }

    return resultFile;
  }

  static Future<Uint8List> compressBytesForAi(
      File sourceFile, {
        int maxSide = AppConstants.aiImageMaxSide,
        int quality = 75,
      }) async {
    final bytes = await FlutterImageCompress.compressWithFile(
      sourceFile.absolute.path,
      minWidth: maxSide,
      minHeight: maxSide,
      quality: quality,
      format: CompressFormat.jpeg,
    );

    if (bytes == null || bytes.isEmpty) {
      return sourceFile.readAsBytes();
    }

    return Uint8List.fromList(bytes);
  }
}