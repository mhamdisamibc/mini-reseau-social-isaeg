import 'dart:convert';
import 'dart:typed_data';

import 'package:firebase_ai/firebase_ai.dart';
import 'package:flutter/foundation.dart';

import '../core/constants.dart';
import '../core/errors.dart';
import '../models/moderation_result.dart';

class ModerationService {
  final GenerativeModel _model;

  ModerationService({GenerativeModel? model})
      : _model = model ??
      FirebaseAI.googleAI().generativeModel(
        model: AppConstants.geminiModel,
        generationConfig: GenerationConfig(
          responseMimeType: 'application/json',
        ),
      );

  Future<ModerationResult> moderatePost({
    required String text,
    List<Uint8List> compressedImagesBytes = const [],
  }) async {
    final trimmedText = text.trim();
    if (trimmedText.isEmpty && compressedImagesBytes.isEmpty) {
      return const ModerationResult(
        allowed: false,
        reason: 'Le contenu du post est vide.',
        category: 'empty',
      );
    }

    const prompt = '''
Tu es un modérateur de contenu pour un mini réseau social universitaire.
Analyse le texte et les images fournies.
Détermine si le contenu est approprié (pas de harcèlement, discours de haine, violence explicite, contenu sexuel/NSFW, spam ou incitation illégale).
Réponds UNIQUEMENT avec un objet JSON valide respectant exactement ce schéma :
{
  "allowed": true ou false,
  "reason": "explication courte et claire en français",
  "category": "safe | harassment | hate_speech | violence | nsfw | spam | other"
}
''';

    final parts = <Part>[
      TextPart(prompt),
      if (trimmedText.isNotEmpty) TextPart('Texte du post :\n$trimmedText'),
      for (final imgBytes in compressedImagesBytes)
        InlineDataPart('image/jpeg', imgBytes),
    ];

    try {
      debugPrint(
        'AI REQUEST START model=${AppConstants.geminiModel} textLen=${trimmedText.length} imgs=${compressedImagesBytes.length}',
      );
      final response = await _model
          .generateContent([Content.multi(parts)])
          .timeout(AppConstants.aiTimeout);
      debugPrint('AI RESPONSE RECEIVED');

      final rawText = response.text?.trim() ?? '';
      if (rawText.isEmpty) {
        throw const AppException(
          'Réponse vide reçue du service de modération IA.',
        );
      }

      final cleanedJson = _extractJsonObject(rawText);
      final decoded = jsonDecode(cleanedJson);
      if (decoded is! Map<String, dynamic>) {
        throw const AppException(
          'Format de réponse IA invalide.',
        );
      }

      final result = ModerationResult.fromJson(decoded);
      if (result.reason.isEmpty) {
        return ModerationResult(
          allowed: result.allowed,
          reason: result.allowed
              ? 'Contenu approuvé par la modération automatique.'
              : 'Contenu signalé comme inapproprié par la modération automatique.',
          category: result.category.isEmpty ? 'general' : result.category,
        );
      }

      return result;
    } on AppException {
      rethrow;
    } catch (e, st) {
      debugPrint('AI MODERATION ERROR: $e');
      debugPrint('AI STACKTRACE: $st');
      throw AppException(
        'La vérification automatique du contenu a échoué : $e',
      );
    }
  }

  String _extractJsonObject(String input) {
    final withoutFences = input
        .replaceAll(RegExp(r'^```json\s*', caseSensitive: false), '')
        .replaceAll(RegExp(r'^```\s*'), '')
        .replaceAll(RegExp(r'\s*```$'), '')
        .trim();

    final start = withoutFences.indexOf('{');
    final end = withoutFences.lastIndexOf('}');
    if (start != -1 && end != -1 && end >= start) {
      return withoutFences.substring(start, end + 1);
    }
    return withoutFences;
  }
}