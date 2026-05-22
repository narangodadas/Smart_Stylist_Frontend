import 'dart:io';
import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as path;
import '../models/clothing_item.dart';
import 'local_storage_service.dart';

class DefaultItemsService {
  final LocalStorageService _storageService = LocalStorageService();

  // Updated configuration for default items with all categories and gender
  final Map<String, List<Map<String, dynamic>>> _defaultItemsConfig = {
    'Tops': [
      {
        'id': 'default_tops_1',
        'assetName': 'assets/default_clothes/tshirts/tshirt_black.jpg',
        'fileName': 'tshirt_black.jpg',
        'clothingType': 'Tops',
        'color': 'Black',
        'pattern': 'Solid',
        'temperature': '30',
        'weather': 'Hot',
        'description': 'Basic black t-shirt, versatile and comfortable. 100% cotton for breathability.',
        'gender': 'Male',
      },
      {
        'id': 'default_tops_2',
        'assetName': 'assets/default_clothes/tshirts/tshirt_green.jpg',
        'fileName': 'tshirt_green.jpg',
        'clothingType': 'Tops',
        'color': 'Green',
        'pattern': 'Solid',
        'temperature': '28',
        'weather': 'Sunny',
        'description': 'Green t-shirt with subtle design. Perfect for casual outings.',
        'gender': 'Male',
      },
      {
        'id': 'default_tops_3',
        'assetName': 'assets/default_clothes/shirts/shirt_white.jpg',
        'fileName': 'shirt_white.jpg',
        'clothingType': 'Tops',
        'color': 'White',
        'pattern': 'Solid',
        'temperature': '28',
        'weather': 'Sunny',
        'description': 'Classic white shirt for formal occasions. Crisp and professional look.',
        'gender': 'Male',
      },
      {
        'id': 'default_tops_4',
        'assetName': 'assets/default_clothes/shirts/shirt_blue_striped.jpg',
        'fileName': 'shirt_blue_striped.jpg',
        'clothingType': 'Tops',
        'color': 'Blue',
        'pattern': 'Striped',
        'temperature': '26',
        'weather': 'Any',
        'description': 'Casual striped shirt perfect for everyday wear. Comfortable cotton material.',
        'gender': 'Male',
      },
      {
        'id': 'default_tops_5',
        'assetName': 'assets/default_clothes/sweaters/sweater_gray.jpg',
        'fileName': 'sweater_gray.jpg',
        'clothingType': 'Tops',
        'color': 'Gray',
        'pattern': 'Solid',
        'temperature': '18',
        'weather': 'Cold',
        'description': 'Cozy gray sweater for chilly days. Soft wool blend material.',
        'gender': 'Male',
      },
      {
        'id': 'default_tops_7',
        'assetName': 'assets/default_clothes/suits/suit_black.jpg',
        'fileName': 'suit_black.jpg',
        'clothingType': 'Tops',
        'color': 'Black',
        'pattern': 'Solid',
        'temperature': '20',
        'weather': 'Any',
        'description': 'Formal black suit for special occasions. Classic fit with modern style.',
        'gender': 'Male',
      },
    ],
    'Dress': [
      {
        'id': 'default_dress_1',
        'assetName': 'assets/default_clothes/dresses/dress_red_solid.jpg',
        'fileName': 'dress_red_solid.jpg',
        'clothingType': 'Dress',
        'color': 'Red',
        'pattern': 'Solid',
        'temperature': '25',
        'weather': 'Sunny',
        'description': 'Elegant red dress perfect for summer parties and casual outings.',
        'gender': 'Female',
      },
      {
        'id': 'default_dress_2',
        'assetName': 'assets/default_clothes/dresses/dress_blue_floral.jpg',
        'fileName': 'dress_blue_floral.jpg',
        'clothingType': 'Dress',
        'color': 'Blue',
        'pattern': 'Floral',
        'temperature': '22',
        'weather': 'Sunny',
        'description': 'Beautiful floral dress with blue accents. Great for daytime events.',
        'gender': 'Female',
      },
    ],
    'Footwear': [
      {
        'id': 'default_footwear_1',
        'assetName': 'assets/default_clothes/outerwear/jacket_black.jpg',
        'fileName': 'jacket_black.jpg',
        'clothingType': 'Footwear',
        'color': 'Black',
        'pattern': 'Solid',
        'temperature': '15',
        'weather': 'Cold',
        'description': 'Stylish black footwear for cool weather.',
        'gender': 'Male',
      },
      {
        'id': 'default_footwear_2',
        'assetName': 'assets/default_clothes/outerwear/coat_brown.jpg',
        'fileName': 'coat_brown.jpg',
        'clothingType': 'Footwear',
        'color': 'Brown',
        'pattern': 'Solid',
        'temperature': '10',
        'weather': 'Cold',
        'description': 'Warm brown footwear perfect for winter.',
        'gender': 'Male',
      },
    ],
    'Pants': [
      {
        'id': 'default_pants_1',
        'assetName': 'assets/default_clothes/tank_tops/tank_white.jpg',
        'fileName': 'tank_white.jpg',
        'clothingType': 'Pants',
        'color': 'White',
        'pattern': 'Solid',
        'temperature': '30',
        'weather': 'Hot',
        'description': 'Comfortable white pants for everyday wear.',
        'gender': 'Male',
      },
      {
        'id': 'default_pants_2',
        'assetName': 'assets/default_clothes/tank_tops/tank_black.jpg',
        'fileName': 'tank_black.jpg',
        'clothingType': 'Pants',
        'color': 'Black',
        'pattern': 'Solid',
        'temperature': '20',
        'weather': 'Any',
        'description': 'Stylish black pants for casual outings.',
        'gender': 'Male',
      },
    ],
    'Sunglasses': [
      {
        'id': 'default_sunglasses_1',
        'assetName': 'assets/default_clothes/Sunglasses/sunglasess_01.png',
        'fileName': 'sunglasess_01.png',
        'clothingType': 'Sunglasses',
        'color': 'Black',
        'pattern': 'Solid',
        'temperature': '20',
        'weather': 'Sunny',
        'description': 'Stylish sunglasses to protect your eyes.',
        'gender': 'Male',
      },
    ],
    'Headwear': [
      {
        'id': 'default_headwear_1',
        'assetName': 'assets/default_clothes/Headwear/cap.png',
        'fileName': 'cap.png',
        'clothingType': 'Headwear',
        'color': 'Black',
        'pattern': 'Solid',
        'temperature': '25',
        'weather': 'Sunny',
        'description': 'Comfortable cap for sunny days.',
        'gender': 'Male',
      },
    ],
    'Scarf-Tie': [
      {
        'id': 'default_scarf_1',
        'assetName': 'assets/default_clothes/others/scarf.jpg',
        'fileName': 'scarf.jpg',
        'clothingType': 'Scarf-Tie',
        'color': 'Multicolor',
        'pattern': 'Patterned',
        'temperature': '20',
        'weather': 'Any',
        'description': 'Versatile scarf that complements any outfit.',
        'gender': 'Female',
      },
    ],
    'Shorts': [
      {
        'id': 'default_shorts_1',
        'assetName': 'assets/default_clothes/Shorts/short.png',
        'fileName': 'short.png',
        'clothingType': 'Shorts',
        'color': 'Blue',
        'pattern': 'Solid',
        'temperature': '32',
        'weather': 'Hot',
        'description': 'Comfortable shorts for hot weather.',
        'gender': 'Male',
      },
    ],
    'Skirt': [
      {
        'id': 'default_skirt_1',
        'assetName': 'assets/default_clothes/Skirt/skirt.png',
        'fileName': 'skirt.png',
        'clothingType': 'Skirt',
        'color': 'Blue',
        'pattern': 'Solid',
        'temperature': '25',
        'weather': 'Sunny',
        'description': 'Elegant blue skirt perfect for summer.',
        'gender': 'Female',
      },
    ],
    'Belt': [
      {
        'id': 'default_belt_1',
        'assetName': 'assets/default_clothes/others/belt.jpg',
        'fileName': 'belt.jpg',
        'clothingType': 'Belt',
        'color': 'Brown',
        'pattern': 'Solid',
        'temperature': '25',
        'weather': 'Any',
        'description': 'Classic leather belt for a polished look.',
        'gender': 'Male',
      },
    ],
    'others': [
      // Optional: Add other default items if needed
    ],
  };

  // Check if a specific category has default items
  Future<bool> hasCategoryDefaultItems(String userId, String category) async {
    try {
      final items = await _storageService.getItems(userId, category);
      // Check if there are any items with default IDs
      final hasDefault = items.any((item) => item.id.startsWith('default_'));
      return hasDefault;
    } catch (e) {
      debugPrint('❌ Error checking default items for $category: $e');
      return false;
    }
  }

  // Load default items for a user (loads missing categories only)
  Future<void> loadDefaultItemsForUser(String userId) async {
    try {
      debugPrint('🔄 Loading default items for user: $userId');

      // Initialize categories first
      await _storageService.initializeUserCategories(userId);

      int totalLoaded = 0;

      // Load default items for each category if they don't exist
      for (var entry in _defaultItemsConfig.entries) {
        final category = entry.key;
        final items = entry.value;

        if (items.isEmpty) continue;

        // Check if this category already has default items
        final hasDefaults = await hasCategoryDefaultItems(userId, category);

        if (hasDefaults) {
          debugPrint('  ⏭️ $category already has default items, skipping');
          continue;
        }

        debugPrint('  📁 Loading ${items.length} default items for $category');

        for (var itemConfig in items) {
          final success = await _loadDefaultItem(
            userId: userId,
            itemConfig: itemConfig,
            clothingType: category,
          );
          if (success) {
            totalLoaded++;
          }
        }
      }

      // Set global flag only if we loaded any items
      if (totalLoaded > 0) {
        await _setDefaultItemsLoaded(userId);
      }
      debugPrint('✅ Loaded $totalLoaded default items successfully for user: $userId');

    } catch (e) {
      debugPrint('❌ Error loading default items: $e');
      rethrow;
    }
  }

  // Get file extension from asset path
  String _getFileExtension(String assetPath) {
    final extension = path.extension(assetPath);
    return extension.isNotEmpty ? extension : '.jpg';
  }

  // Load a single default item
  Future<bool> _loadDefaultItem({
    required String userId,
    required Map<String, dynamic> itemConfig,
    required String clothingType,
  }) async {
    try {
      // Check if asset exists
      final assetExists = await _assetExists(itemConfig['assetName']);
      if (!assetExists) {
        debugPrint('    ⚠️ Asset not found: ${itemConfig['assetName']} - Skipping this item');
        return false;
      }

      // Check if item already exists
      final existingItems = await _storageService.getItems(userId, clothingType);
      final exists = existingItems.any((item) => item.id == itemConfig['id']);

      if (exists) {
        debugPrint('    ⏭️ Item ${itemConfig['id']} already exists in $clothingType, skipping');
        return false;
      }

      // Load asset image
      final byteData = await rootBundle.load(itemConfig['assetName']);
      final tempDir = await getTemporaryDirectory();

      // Get the file extension from the asset path
      final fileExtension = _getFileExtension(itemConfig['assetName']);
      final tempFileName = '${itemConfig['fileName']}';
      final tempFile = File('${tempDir.path}/$tempFileName');
      await tempFile.writeAsBytes(byteData.buffer.asUint8List());

      // Check if file was saved correctly
      if (!await tempFile.exists()) {
        debugPrint('    ❌ Failed to create temp file for ${itemConfig['fileName']}');
        return false;
      }

      // Save image to local storage - preserve original extension
      final fileName = '${itemConfig['id']}_${DateTime.now().millisecondsSinceEpoch}$fileExtension';
      final savedPath = await _storageService.saveImage(
        imageFile: tempFile,
        userId: userId,
        clothingType: clothingType,
        fileName: fileName,
      );

      // Create clothing item with gender
      final item = ClothingItem(
        id: itemConfig['id'],
        fileName: fileName,
        filePath: savedPath,
        clothingType: itemConfig['clothingType'],
        color: itemConfig['color'],
        pattern: itemConfig['pattern'],
        uploadedAt: DateTime.now(),
        temperature: itemConfig['temperature'],
        weather: itemConfig['weather'],
        description: itemConfig['description'],
        gender: itemConfig['gender'], // Add gender from config
      );

      // Save metadata
      await _storageService.saveItemMetadata(
        userId: userId,
        item: item,
      );

      debugPrint('    ✅ Loaded: ${itemConfig['clothingType']} - ${itemConfig['color']} (${itemConfig['gender']})');

      // Clean up temp file
      await tempFile.delete();

      return true;

    } catch (e) {
      debugPrint('    ❌ Error loading default item ${itemConfig['id']}: $e');
      return false;
    }
  }

  Future<void> _setDefaultItemsLoaded(String userId) async {
    try {
      final userDir = await _getUserDefaultFlagDirectory(userId);
      final flagFile = File('${userDir.path}/default_items_loaded.txt');
      await flagFile.writeAsString('loaded_at: ${DateTime.now().toIso8601String()}');
      debugPrint('✅ Default items flag set for user: $userId');
    } catch (e) {
      debugPrint('❌ Error setting default items flag: $e');
    }
  }

  Future<Directory> _getUserDefaultFlagDirectory(String userId) async {
    final appDocDir = await getApplicationDocumentsDirectory();
    final userDir = Directory('${appDocDir.path}/users/$userId');
    if (!await userDir.exists()) {
      await userDir.create(recursive: true);
    }
    return userDir;
  }

  // Helper to check if asset exists
  Future<bool> _assetExists(String assetPath) async {
    try {
      await rootBundle.load(assetPath);
      return true;
    } catch (e) {
      return false;
    }
  }

  // Force reload default items (useful for debugging)
  Future<void> forceReloadDefaultItems(String userId) async {
    // Delete the flag file
    try {
      final userDir = await _getUserDefaultFlagDirectory(userId);
      final flagFile = File('${userDir.path}/default_items_loaded.txt');
      if (await flagFile.exists()) {
        await flagFile.delete();
        debugPrint('🗑️ Deleted default items flag for user: $userId');
      }

      // Also delete all default items from all categories
      for (var entry in _defaultItemsConfig.entries) {
        final category = entry.key;
        final items = await _storageService.getItems(userId, category);
        for (var item in items) {
          if (item.id.startsWith('default_')) {
            await _storageService.deleteItem(
              userId: userId,
              clothingType: category,
              itemId: item.id,
            );
          }
        }
      }
    } catch (e) {
      debugPrint('Error deleting flag: $e');
    }

    // Reload items
    await loadDefaultItemsForUser(userId);
  }

  // Get list of default items for debugging
  List<String> getDefaultItemList() {
    final List<String> items = [];
    for (var entry in _defaultItemsConfig.entries) {
      for (var item in entry.value) {
        items.add('${entry.key}: ${item['clothingType']} - ${item['color']} (${item['gender']})');
      }
    }
    return items;
  }
}