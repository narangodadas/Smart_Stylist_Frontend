// lib/features/outfit/models/outfit_recommendation.dart
import 'outfit_item.dart';

class OutfitRecommendation {
  final String id;
  final String title;
  final String description;
  final OutfitItem top;          // Required unless dress is used
  final OutfitItem bottom;       // Required unless dress is used
  final OutfitItem? dress;       // Alternative to top+bottom
  final OutfitItem footwear;     // Always required
  final List<OutfitItem>? accessories; // Optional accessories
  final String source;           // 'Gemini' or 'Local Style'
  final double? confidence;
  final Map<String, dynamic> reasoning;

  OutfitRecommendation({
    required this.id,
    required this.title,
    required this.description,
    required this.top,
    required this.bottom,
    this.dress,
    required this.footwear,
    this.accessories,
    required this.source,
    this.confidence,
    required this.reasoning,
  });

  bool get isFromUserWardrobe =>
      top.clothingItemId != null ||
          bottom.clothingItemId != null ||
          (dress?.clothingItemId != null) ||
          footwear.clothingItemId != null;

  bool get isDressOutfit => dress != null;

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'description': description,
    'top': top.toJson(),
    'bottom': bottom.toJson(),
    if (dress != null) 'dress': dress!.toJson(),
    'footwear': footwear.toJson(),
    if (accessories != null) 'accessories': accessories!.map((a) => a.toJson()).toList(),
    'source': source,
    'confidence': confidence,
    'reasoning': reasoning,
  };

  factory OutfitRecommendation.fromJson(Map<String, dynamic> json) => OutfitRecommendation(
    id: json['id'],
    title: json['title'],
    description: json['description'],
    top: OutfitItem.fromJson(json['top']),
    bottom: OutfitItem.fromJson(json['bottom']),
    dress: json['dress'] != null ? OutfitItem.fromJson(json['dress']) : null,
    footwear: OutfitItem.fromJson(json['footwear']),
    accessories: json['accessories'] != null
        ? (json['accessories'] as List).map((a) => OutfitItem.fromJson(a)).toList()
        : null,
    source: json['source'],
    confidence: json['confidence'],
    reasoning: Map<String, dynamic>.from(json['reasoning']),
  );
}