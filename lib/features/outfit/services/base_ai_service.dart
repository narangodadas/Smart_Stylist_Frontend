// lib/features/outfit/services/base_ai_service.dart
import 'package:flutter/cupertino.dart';
import '../../my_cupboard/models/clothing_item.dart';
import '../models/outfit_recommendation.dart';

abstract class BaseAIService {
  Future<OutfitRecommendation?> generateOutfit({
    required String occasion,
    required String location,
    required String weather,
    required String timeOfDay,
    String? description,
    required List<ClothingItem> availableItems,
    String? variationHint,
  });

  @protected
  String buildPrompt({
    required String occasion,
    required String location,
    required String weather,
    required String timeOfDay,
    String? description,
    required List<ClothingItem> availableItems,
    String? variationHint,
  });

  @protected
  OutfitRecommendation? parseResponse(
      String response,
      String source,
      Map<String, ClothingItem>? itemsMap, {
        String? variationHint,  // Add this as named parameter
      });
}