// lib/features/outfit/models/outfit_item.dart
import '../../my_cupboard/models/clothing_item.dart';

class OutfitItem {
  final String id;
  final String name;
  final String category; // top, bottom, dress, footwear, accessory
  final String? clothingItemId; // Reference to actual ClothingItem if exists
  final String? imagePath;
  final Map<String, dynamic> attributes; // color, pattern, type, etc.

  OutfitItem({
    required this.id,
    required this.name,
    required this.category,
    this.clothingItemId,
    this.imagePath,
    required this.attributes,
  });

  factory OutfitItem.fromClothingItem(ClothingItem item) {
    return OutfitItem(
      id: item.id,
      name: '${item.color} ${item.pattern} ${item.clothingType}',
      category: _getCategoryFromType(item.clothingType),
      clothingItemId: item.id,
      imagePath: item.filePath,
      attributes: {
        'color': item.color,
        'pattern': item.pattern,
        'type': item.clothingType,
        'temperature': item.temperature,
        'weather': item.weather,
        'gender': item.gender,
      },
    );
  }

  static String _getCategoryFromType(String type) {
    final lower = type.toLowerCase();

    if (lower.contains('dress')) return 'dress';
    if (lower.contains('shoe') || lower.contains('sneaker') ||
        lower.contains('boot') || lower.contains('footwear')) return 'footwear';
    if (lower.contains('pant') || lower.contains('trouser') ||
        lower.contains('short') || lower.contains('skirt')) return 'bottom';
    if (lower.contains('shirt') || lower.contains('t-shirt') ||
        lower.contains('blouse') || lower.contains('sweater') ||
        lower.contains('hoodie') || lower.contains('jacket') ||
        lower.contains('top')) return 'top';
    if (lower.contains('sunglass') || lower.contains('headwear') ||
        lower.contains('scarf') || lower.contains('belt')) return 'accessory';

    return 'accessory';
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'category': category,
    'clothingItemId': clothingItemId,
    'imagePath': imagePath,
    'attributes': attributes,
  };

  factory OutfitItem.fromJson(Map<String, dynamic> json) => OutfitItem(
    id: json['id'],
    name: json['name'],
    category: json['category'],
    clothingItemId: json['clothingItemId'],
    imagePath: json['imagePath'],
    attributes: Map<String, dynamic>.from(json['attributes']),
  );
}