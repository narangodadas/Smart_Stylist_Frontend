import 'dart:io';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'package:path/path.dart' as path;
import 'package:flutter/foundation.dart';
import 'package:mime/mime.dart';
import 'package:image/image.dart' as img;
import '../models/clothing_item.dart';
import 'local_storage_service.dart';
import 'color_detection_service.dart';

class CupboardService {
  final LocalStorageService _localStorage = LocalStorageService();
  final ColorDetectionService _colorDetection = ColorDetectionService();

  // API Endpoints
  static const String _newModelApiUrl = 'https://sahannarangoda-smart-stylist-clothing-detection.hf.space/predict';
  static const String _patternApiUrl = 'https://SahanNarangoda-cloth-style-detector.hf.space/predict';
  static const Duration _timeout = Duration(seconds: 30);

  // YOLO model classes mapping to standardized types
  static const Map<String, String> yoloClassMapping = {
    // Tops category
    'top': 'Tops',
    't-shirt': 'Tops',
    'tshirt': 'Tops',
    'shirt': 'Tops',
    'suit': 'Tops',
    'sweater': 'Tops',
    'tank top': 'Tops',
    'tank_top': 'Tops',

    // Outerwear goes to Others
    'outerwear': 'Others',
    'outer': 'Others',
    'jacket': 'Others',
    'coat': 'Others',
    'hoodie': 'Others',

    // Other categories
    'dress': 'Dress',
    'footwear': 'Footwear',
    'pants': 'Pants',
    'sunglasses': 'Sunglasses',
    'headwear': 'Headwear',
    'scarf': 'Scarf-Tie',
    'belt': 'Belt',
    'shorts': 'Shorts',
    'skirt': 'Skirt',
  };

  static List<String>? modelClasses;

  // Available options
  static const List<String> clothingClasses = [
    'Tops', 'Dress', 'Footwear', 'Pants',
    'Sunglasses', 'Headwear', 'Scarf-Tie',
    'Shorts', 'Skirt', 'Belt', 'Others'
  ];

  static const List<String> colorClasses = [
    'Black', 'Blue', 'Brown', 'Cyan', 'Gray', 'Green',
    'More than 1 color', 'Orange', 'Pink', 'Purple', 'Red', 'White', 'Yellow'
  ];

  static const List<String> patternClasses = [
    'Floral', 'Graphics', 'Plaid', 'Solid', 'Spotted', 'Striped'
  ];

  static const List<String> weatherOptions = [
    'Sunny', 'Rainy', 'Cold', 'Hot', 'Windy', 'Snowy', 'Any'
  ];

  static const List<String> genderOptions = [
    'Male', 'Female', 'Other'
  ];

  // Get default gender for a clothing category
  static String getDefaultGenderForCategory(String category) {
    switch (category.toLowerCase()) {
      case 'tops':
      case 'footwear':
      case 'pants':
      case 'sunglasses':
      case 'headwear':
      case 'shorts':
      case 'belt':
        return 'Male';
      case 'dress':
      case 'scarf-tie':
      case 'skirt':
        return 'Female';
      default:
        return 'Other';
    }
  }

  // Get available clothing classes
  List<String> getAvailableClothingClasses() {
    return clothingClasses;
  }

  // Get available color classes
  List<String> getAvailableColorClasses() {
    return colorClasses;
  }

  // Get available pattern classes
  List<String> getAvailablePatternClasses() {
    return patternClasses;
  }

  // Get gender options
  List<String> getGenderOptions() {
    return genderOptions;
  }

  // Get display name for category
  String getCategoryDisplayName(String category) {
    switch (category) {
      case 'tops':
        return 'Tops';
      case 'dresses':
        return 'Dresses';
      case 'footwear':
        return 'Footwear';
      case 'pants':
        return 'Pants';
      case 'sunglasses':
        return 'Sunglasses';
      case 'headwear':
        return 'Headwear';
      case 'scarf_tie':
        return 'Scarf & Tie';
      case 'shorts':
        return 'Shorts';
      case 'skirt':
        return 'Skirt';
      case 'belt':
        return 'Belt';
      default:
        return 'Others';
    }
  }

  // Get display name from clothing type
  String getDisplayNameFromType(String clothingType) {
    switch (clothingType.toLowerCase()) {
      case 'tops':
        return 'Tops';
      case 'dress':
        return 'Dresses';
      case 'footwear':
        return 'Footwear';
      case 'pants':
        return 'Pants';
      case 'sunglasses':
        return 'Sunglasses';
      case 'headwear':
        return 'Headwear';
      case 'scarf-tie':
        return 'Scarf & Tie';
      case 'shorts':
        return 'Shorts';
      case 'skirt':
        return 'Skirt';
      case 'belt':
        return 'Belt';
      default:
        return 'Others';
    }
  }

  // Get icon for category
  IconData getCategoryIcon(String category) {
    switch (category) {
      case 'tops':
        return Icons.checkroom;
      case 'dresses':
        return Icons.woman;
      case 'footwear':
        return Icons.shopping_bag;
      case 'pants':
        return Icons.shopping_bag;
      case 'sunglasses':
        return Icons.shopping_bag;
      case 'headwear':
        return Icons.shopping_bag;
      case 'scarf_tie':
        return Icons.shopping_bag;
      case 'shorts':
        return Icons.shopping_bag;
      case 'skirt':
        return Icons.shopping_bag;
      case 'belt':
        return Icons.shopping_bag;
      default:
        return Icons.category;
    }
  }

  // Get folder name from clothing type
  String getFolderName(String clothingType) {
    switch (clothingType.toLowerCase()) {
    // All tops go to 'tops' folder
      case 'tops':
      case 't-shirt':
      case 'tshirt':
      case 'shirt':
      case 'suit':
      case 'sweater':
      case 'tank top':
        return 'tops';

    // Outerwear goes to others
      case 'outerwear':
      case 'others':
        return 'others';

    // Other categories
      case 'dress':
        return 'dresses';
      case 'footwear':
        return 'footwear';
      case 'pants':
        return 'pants';
      case 'sunglasses':
        return 'sunglasses';
      case 'headwear':
        return 'headwear';
      case 'scarf-tie':
        return 'scarf_tie';
      case 'shorts':
        return 'shorts';
      case 'skirt':
        return 'skirt';
      case 'belt':
        return 'belt';
      default:
        return 'others';
    }
  }

  // Map YOLO detection label to clothing type
  String mapYoloLabelToClothingType(String label) {
    final lowerLabel = label.toLowerCase();
    final mapped = yoloClassMapping[lowerLabel] ?? yoloClassMapping[label];

    if (mapped != null) {
      return mapped;
    }

    // Default to Others if unknown
    debugPrint('⚠️ Unknown label: $label, defaulting to Others');
    return 'Others';
  }

  // Get MIME type for file
  String _getMimeType(File file) {
    final mimeType = lookupMimeType(file.path);
    return mimeType ?? 'image/jpeg';
  }

  // Crop image using bounding box coordinates
  Future<File?> _cropImageToClothing(File imageFile, List<double> bbox) async {
    try {
      // bbox format: [x, y, width, height]
      if (bbox.length != 4) {
        debugPrint('⚠️ Invalid bounding box format: $bbox');
        return null;
      }

      double x = bbox[0];
      double y = bbox[1];
      double width = bbox[2];
      double height = bbox[3];

      // Read the image
      final bytes = await imageFile.readAsBytes();
      final originalImage = img.decodeImage(bytes);

      if (originalImage == null) {
        debugPrint('⚠️ Failed to decode image for cropping');
        return null;
      }

      // Calculate crop coordinates (ensure they are within image bounds)
      int cropX = x.toInt().clamp(0, originalImage.width - 1);
      int cropY = y.toInt().clamp(0, originalImage.height - 1);
      int cropWidth = width.toInt().clamp(1, originalImage.width - cropX);
      int cropHeight = height.toInt().clamp(1, originalImage.height - cropY);

      debugPrint('📐 Cropping image: original ${originalImage.width}x${originalImage.height}, crop area: ($cropX, $cropY) ${cropWidth}x${cropHeight}');

      // Crop the image
      final croppedImage = img.copyCrop(originalImage, x: cropX, y: cropY, width: cropWidth, height: cropHeight);

      // Save cropped image to temporary file
      final tempDir = Directory.systemTemp;
      final croppedFile = File('${tempDir.path}/cropped_${DateTime.now().millisecondsSinceEpoch}.jpg');
      await croppedFile.writeAsBytes(img.encodeJpg(croppedImage, quality: 90));

      debugPrint('✅ Image cropped successfully, saved to: ${croppedFile.path}');
      return croppedFile;

    } catch (e) {
      debugPrint('❌ Error cropping image: $e');
      return null;
    }
  }

  // Classify using new model for clothing type detection (with bounding box)
  Future<Map<String, dynamic>?> classifyWithNewModelWithBbox(File imageFile) async {
    try {
      debugPrint('📤 Sending image to CLOTHING TYPE model: $_newModelApiUrl');
      debugPrint('📁 File path: ${imageFile.path}');

      final mimeType = _getMimeType(imageFile);

      var request = http.MultipartRequest('POST', Uri.parse(_newModelApiUrl));

      final multipartFile = await http.MultipartFile.fromPath(
        'file',
        imageFile.path,
        contentType: MediaType.parse(mimeType),
      );
      request.files.add(multipartFile);

      var streamedResponse = await request.send().timeout(_timeout);
      var response = await http.Response.fromStream(streamedResponse);

      debugPrint('📥 Clothing type model response status: ${response.statusCode}');

      if (response.statusCode == 200) {
        var jsonResponse = jsonDecode(response.body);

        if (jsonResponse.containsKey('detections') && jsonResponse['detections'] is List) {
          final detections = jsonResponse['detections'] as List;

          debugPrint('🔍 Found ${detections.length} detections');

          if (detections.isNotEmpty) {
            for (var i = 0; i < detections.length; i++) {
              final det = detections[i];
              debugPrint('  Detection ${i + 1}: ${det['label']} (${(det['confidence'] * 100).toStringAsFixed(1)}%)');
              if (det.containsKey('bbox')) {
                debugPrint('     Bounding box: ${det['bbox']}');
              }
            }

            Map<String, dynamic> bestDetection = detections[0];
            double highestConfidence = 0.0;

            for (var detection in detections) {
              double conf = (detection['confidence'] ?? 0.0).toDouble();
              if (conf > highestConfidence) {
                highestConfidence = conf;
                bestDetection = detection;
              }
            }

            final detectedLabel = bestDetection['label'] ?? '';
            final confidence = bestDetection['confidence'] ?? 0.0;
            final bbox = bestDetection['bbox'] as List<dynamic>?;

            debugPrint('✅ Best detection: $detectedLabel with ${(confidence * 100).toStringAsFixed(1)}% confidence');
            if (bbox != null) {
              debugPrint('   Bounding box: $bbox');
            }

            if (detectedLabel.isNotEmpty && confidence > 0.3) {
              return {
                'clothing_type': detectedLabel,
                'confidence': confidence,
                'all_detections': detections,
                'best_bbox': bbox?.cast<double>(),
              };
            } else {
              debugPrint('⚠️ Detection confidence too low: $confidence');
              return null;
            }
          } else {
            debugPrint('⚠️ No detections found in image');
            return null;
          }
        } else {
          debugPrint('⚠️ Unexpected response format');
          return null;
        }
      } else {
        debugPrint('⚠️ Unexpected status code: ${response.statusCode}');
        return null;
      }

    } catch (e) {
      debugPrint('❌ Error classifying with clothing type model: $e');
      return null;
    }
  }

  // Classify pattern only (using existing model)
  Future<Map<String, dynamic>?> classifyPatternOnly(File imageFile) async {
    try {
      debugPrint('🎨 Sending image to PATTERN model only: $_patternApiUrl');

      final mimeType = _getMimeType(imageFile);

      var request = http.MultipartRequest('POST', Uri.parse(_patternApiUrl));

      final multipartFile = await http.MultipartFile.fromPath(
        'image',
        imageFile.path,
        contentType: MediaType.parse(mimeType),
      );
      request.files.add(multipartFile);

      var streamedResponse = await request.send().timeout(_timeout);
      var response = await http.Response.fromStream(streamedResponse);

      debugPrint('📥 Pattern model response status: ${response.statusCode}');

      if (response.statusCode == 200) {
        var jsonResponse = jsonDecode(response.body);

        if (jsonResponse['success'] == true) {
          return {
            'pattern': jsonResponse['predictions']?['pattern'] ?? 'Solid',
          };
        } else if (jsonResponse.containsKey('pattern')) {
          return {
            'pattern': jsonResponse['pattern'] ?? 'Solid',
          };
        } else if (jsonResponse.containsKey('predictions') &&
            jsonResponse['predictions'] is Map) {
          return {
            'pattern': jsonResponse['predictions']['pattern'] ?? 'Solid',
          };
        }
      }

      debugPrint('⚠️ Pattern model returned status ${response.statusCode}, using default');
      return {'pattern': 'Solid'};

    } catch (e) {
      debugPrint('❌ Error detecting pattern: $e');
      return {'pattern': 'Solid'};
    }
  }

  // Combined classification: Clothing type (API) + Color (OpenCV on cropped image) + Pattern (API)
  Future<Map<String, dynamic>?> classifyCloth(File imageFile) async {
    File? croppedImageFile;

    try {
      debugPrint('🔍 Starting combined classification with bounding box cropping...');

      // Step 1: Get clothing type detection with bounding box
      final clothingTypeResult = await classifyWithNewModelWithBbox(imageFile);

      if (clothingTypeResult == null) {
        debugPrint('⚠️ No clothing detected in image');
        return null;
      }

      // Map YOLO label to clothing type
      String rawDetectionLabel = clothingTypeResult['clothing_type'];
      String mappedClothingType = mapYoloLabelToClothingType(rawDetectionLabel);
      debugPrint('✅ Detected: $rawDetectionLabel → Mapped to: $mappedClothingType');

      // Step 2: Get bounding box and crop image
      File imageForColor = imageFile;
      final bbox = clothingTypeResult['best_bbox'];

      if (bbox != null && bbox.length == 4) {
        debugPrint('📦 Using bounding box to crop image for color detection');
        croppedImageFile = await _cropImageToClothing(imageFile, bbox);
        if (croppedImageFile != null) {
          imageForColor = croppedImageFile;
          debugPrint('✅ Using cropped image for color detection');
        } else {
          debugPrint('⚠️ Failed to crop image, using original for color detection');
        }
      } else {
        debugPrint('⚠️ No bounding box available, using original image for color detection');
      }

      // Step 3: Get color using OpenCV on cropped/original image
      debugPrint('🎨 Detecting color with OpenCV...');
      final colorResult = await _colorDetection.detectColorWithMultiFlag(imageForColor);
      final color = colorResult['color'];
      debugPrint('✅ OpenCV Color detected: $color');

      // Step 4: Get pattern from API (using original image for pattern detection)
      debugPrint('🎨 Detecting pattern...');
      final patternResult = await classifyPatternOnly(imageFile);
      String pattern = 'Solid';
      if (patternResult != null && patternResult['pattern'] != null) {
        pattern = patternResult['pattern'];
        debugPrint('✅ Pattern detected: $pattern');
      } else {
        debugPrint('⚠️ Using default pattern: Solid');
      }

      // Step 5: Get default gender based on clothing type
      String defaultGender = getDefaultGenderForCategory(mappedClothingType);
      debugPrint('👤 Default gender for $mappedClothingType: $defaultGender');

      final result = {
        'clothing_type': mappedClothingType,
        'raw_clothing_type': rawDetectionLabel,
        'color': color,
        'pattern': pattern,
        'confidence': clothingTypeResult['confidence'] ?? 0.0,
        'all_detections': clothingTypeResult['all_detections'],
        'used_cropped_image': croppedImageFile != null,
        'gender': defaultGender, // Add gender to result
      };

      debugPrint('📊 Final classification result:');
      debugPrint('   👕 Type: ${result['clothing_type']}');
      debugPrint('   🎨 Color: ${result['color']}');
      debugPrint('   📐 Pattern: ${result['pattern']}');
      debugPrint('   👤 Gender: ${result['gender']}');
      debugPrint('   📈 Confidence: ${(result['confidence'] * 100).toStringAsFixed(1)}%');
      debugPrint('   ✂️ Used cropped image: ${result['used_cropped_image']}');

      return result;

    } catch (e, stackTrace) {
      debugPrint('❌ Error in combined classification: $e');
      debugPrint('Stack trace: $stackTrace');
      return null;
    } finally {
      // Clean up temporary cropped image file
      if (croppedImageFile != null && await croppedImageFile.exists()) {
        try {
          await croppedImageFile.delete();
          debugPrint('🧹 Cleaned up temporary cropped image');
        } catch (e) {
          debugPrint('⚠️ Failed to delete temporary file: $e');
        }
      }
    }
  }

  // Save cloth to local storage
  Future<ClothingItem?> saveClothToLocal({
    required File imageFile,
    required String userId,
    required String clothingType,
    required String color,
    required String pattern,
    String? rawClothingType,
    String? gender,
  }) async {
    try {
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final fileName = '${timestamp}_${path.basename(imageFile.path)}';

      final savedPath = await _localStorage.saveImage(
        imageFile: imageFile,
        userId: userId,
        clothingType: clothingType,
        fileName: fileName,
      );

      final item = ClothingItem(
        id: '${timestamp}_$userId',
        fileName: fileName,
        filePath: savedPath,
        clothingType: clothingType,
        color: color,
        pattern: pattern,
        uploadedAt: DateTime.now(),
        gender: gender ?? getDefaultGenderForCategory(clothingType), // Use provided gender or default
      );

      await _localStorage.saveItemMetadata(
        userId: userId,
        item: item,
      );

      debugPrint('✅ Item saved: ${item.id} (Gender: ${item.gender})');
      return item;
    } catch (e) {
      debugPrint('❌ Error saving: $e');
      return null;
    }
  }

  // Get items
  Future<List<ClothingItem>> getItems(String userId, String clothingType) {
    return _localStorage.getItems(userId, clothingType);
  }

  // Get item count
  Future<int> getItemCount(String userId, String clothingType) {
    return _localStorage.getItemCount(userId, clothingType);
  }

  // Update item
  Future<void> updateItem({
    required String userId,
    required ClothingItem item,
  }) {
    return _localStorage.updateItem(
      userId: userId,
      updatedItem: item,
    );
  }

  // Delete item
  Future<void> deleteItem({
    required String userId,
    required String category,
    required String itemId,
  }) {
    return _localStorage.deleteItem(
      userId: userId,
      clothingType: category,
      itemId: itemId,
    );
  }

  // Initialize user categories
  Future<void> initializeUserCategories(String userId) async {
    return _localStorage.initializeUserCategories(userId);
  }

  Future<void> performOneTimeMigration(String userId) async {
    return _localStorage.performOneTimeMigration(userId);
  }

  // Test connection
  Future<bool> testFirestoreConnection() async {
    return true;
  }
}