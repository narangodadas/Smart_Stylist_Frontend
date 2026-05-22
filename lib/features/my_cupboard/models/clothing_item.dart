import 'dart:io';

class ClothingItem {
  final String id;
  final String fileName;
  final String filePath; // Local file path
  final String clothingType;
  final String color;
  final String pattern;
  final DateTime uploadedAt;
  String? temperature; // User input
  String? weather; // User input
  String? description; // User input
  String? gender; // User input (male, female, other)

  ClothingItem({
    required this.id,
    required this.fileName,
    required this.filePath,
    required this.clothingType,
    required this.color,
    required this.pattern,
    required this.uploadedAt,
    this.temperature,
    this.weather,
    this.description,
    this.gender,
  });

  // Get image file
  File get imageFile => File(filePath);

  // Convert to Map for storage
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'fileName': fileName,
      'filePath': filePath,
      'clothingType': clothingType,
      'color': color,
      'pattern': pattern,
      'uploadedAt': uploadedAt.toIso8601String(),
      'temperature': temperature,
      'weather': weather,
      'description': description,
      'gender': gender,
    };
  }

  // Create from Map
  factory ClothingItem.fromJson(Map<String, dynamic> json) {
    return ClothingItem(
      id: json['id'],
      fileName: json['fileName'],
      filePath: json['filePath'],
      clothingType: json['clothingType'],
      color: json['color'],
      pattern: json['pattern'],
      uploadedAt: DateTime.parse(json['uploadedAt']),
      temperature: json['temperature'],
      weather: json['weather'],
      description: json['description'],
      gender: json['gender'],
    );
  }

  // CopyWith method with gender
  ClothingItem copyWith({
    String? id,
    String? fileName,
    String? filePath,
    String? clothingType,
    String? color,
    String? pattern,
    DateTime? uploadedAt,
    String? temperature,
    String? weather,
    String? description,
    String? gender,
  }) {
    return ClothingItem(
      id: id ?? this.id,
      fileName: fileName ?? this.fileName,
      filePath: filePath ?? this.filePath,
      clothingType: clothingType ?? this.clothingType,
      color: color ?? this.color,
      pattern: pattern ?? this.pattern,
      uploadedAt: uploadedAt ?? this.uploadedAt,
      temperature: temperature ?? this.temperature,
      weather: weather ?? this.weather,
      description: description ?? this.description,
      gender: gender ?? this.gender,
    );
  }
}