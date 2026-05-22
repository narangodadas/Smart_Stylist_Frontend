// lib/features/outfit/services/outfit_generation_service.dart
import 'package:flutter/foundation.dart';
import '../../my_cupboard/models/clothing_item.dart';
import '../models/outfit_recommendation.dart';
import 'gemini_service.dart';
import 'local_outfit_logic_service.dart';

class OutfitGenerationService {
  final GeminiService _geminiService = GeminiService();
  final LocalOutfitLogicService _localLogicService = LocalOutfitLogicService();

  Future<List<OutfitRecommendation>> generateRecommendations({
    required String occasion,
    required String location,
    required String weather,
    required String timeOfDay,
    String? description,
    required List<ClothingItem> availableItems,
    String? userGender,
  }) async {
    debugPrint('🎨 Generating outfit recommendations...');
    debugPrint('   Items available: ${availableItems.length}');
    debugPrint('   Occasion: $occasion, Weather: $weather');
    debugPrint('   User Gender: ${userGender ?? "Not specified"}');

    final List<OutfitRecommendation> recommendations = [];

    try {
      // Generate TWO different recommendations using Gemini in parallel
      final results = await Future.wait([
        _callGeminiWithRetry(
          occasion: occasion,
          location: location,
          weather: weather,
          timeOfDay: timeOfDay,
          description: description,
          availableItems: availableItems,
          variationHint: 'primary',
          userGender: userGender,
        ),
        _callGeminiWithRetry(
          occasion: occasion,
          location: location,
          weather: weather,
          timeOfDay: timeOfDay,
          description: description,
          availableItems: availableItems,
          variationHint: 'alternative',
          userGender: userGender,
        ),
      ]);

      for (var result in results) {
        if (result != null) recommendations.add(result);
      }

      // Generate local logic recommendations
      final localRecommendations =
      await _localLogicService.generateOutfitRecommendations(
        occasion: occasion,
        location: location,
        weather: weather,
        timeOfDay: timeOfDay,
        description: description,
        availableItems: availableItems,
        userGender: userGender,
      );

      recommendations.addAll(localRecommendations);

      // Remove duplicates by ID
      final seen = <String>{};
      final uniqueRecommendations = recommendations
          .where((r) => seen.add(r.id))
          .toList();

      debugPrint(
          '✅ Generated ${uniqueRecommendations.length} recommendations');
      return uniqueRecommendations;
    } catch (e) {
      debugPrint('❌ Error generating recommendations: $e');
    }

    return recommendations;
  }

  Future<OutfitRecommendation?> _callGeminiWithRetry({
    required String occasion,
    required String location,
    required String weather,
    required String timeOfDay,
    String? description,
    required List<ClothingItem> availableItems,
    String? variationHint,
    String? userGender,
    int retryCount = 2,
  }) async {
    for (int i = 0; i < retryCount; i++) {
      try {
        final result = await _geminiService.generateOutfit(
          occasion: occasion,
          location: location,
          weather: weather,
          timeOfDay: timeOfDay,
          description: description,
          availableItems: availableItems,
          variationHint: variationHint,
          userGender: userGender,
        );

        if (result != null) return result;

        debugPrint('⚠️ Gemini attempt ${i + 1} failed, retrying...');
        await Future.delayed(const Duration(seconds: 2));
      } catch (e) {
        debugPrint('❌ Gemini attempt ${i + 1} error: $e');
        if (e.toString().contains('quota') ||
            e.toString().contains('RESOURCE_EXHAUSTED')) {
          break;
        }
      }
    }
    return null;
  }
}