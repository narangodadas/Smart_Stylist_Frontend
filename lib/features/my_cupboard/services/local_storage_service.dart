import 'dart:io';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as path;
import '../models/clothing_item.dart';

class LocalStorageService {
  static final LocalStorageService _instance = LocalStorageService._internal();
  factory LocalStorageService() => _instance;
  LocalStorageService._internal();

  // Track if migration has been run for this user
  final Set<String> _migratedUsers = {};

  // Map clothing type to folder name - UPDATED with simplified categories
  String _getFolderName(String clothingType) {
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

    // Outerwear goes to others folder
      case 'outerwear':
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

  // Get user's root directory
  Future<Directory> _getUserDirectory(String userId) async {
    final appDocDir = await getApplicationDocumentsDirectory();
    final userDir = Directory('${appDocDir.path}/users/$userId');
    if (!await userDir.exists()) {
      await userDir.create(recursive: true);
    }
    return userDir;
  }

  // Get category directory
  Future<Directory> _getCategoryDirectory(String userId, String clothingType) async {
    final userDir = await _getUserDirectory(userId);
    final folderName = _getFolderName(clothingType);
    final categoryDir = Directory('${userDir.path}/$folderName');
    if (!await categoryDir.exists()) {
      await categoryDir.create(recursive: true);
    }
    return categoryDir;
  }

  // Get metadata file path
  Future<String> _getMetadataPath(String userId, String clothingType) async {
    final categoryDir = await _getCategoryDirectory(userId, clothingType);
    return '${categoryDir.path}/metadata.json';
  }

  // Save image
  Future<String> saveImage({
    required File imageFile,
    required String userId,
    required String clothingType,
    required String fileName,
  }) async {
    try {
      final categoryDir = await _getCategoryDirectory(userId, clothingType);
      final newPath = '${categoryDir.path}/$fileName';
      await imageFile.copy(newPath);
      return newPath;
    } catch (e) {
      debugPrint('❌ Error saving image: $e');
      rethrow;
    }
  }

  // Save metadata
  Future<void> saveItemMetadata({
    required String userId,
    required ClothingItem item,
  }) async {
    try {
      final metadataPath = await _getMetadataPath(userId, item.clothingType);
      final metadataFile = File(metadataPath);

      List<ClothingItem> items = [];
      if (await metadataFile.exists()) {
        final content = await metadataFile.readAsString();
        if (content.isNotEmpty) {
          final List<dynamic> jsonList = jsonDecode(content);
          items = jsonList.map((json) => ClothingItem.fromJson(json)).toList();
        }
      }

      // Check for duplicate before adding
      final exists = items.any((existing) => existing.id == item.id);
      if (!exists) {
        items.add(item);
        final jsonList = items.map((i) => i.toJson()).toList();
        await metadataFile.writeAsString(jsonEncode(jsonList));
        debugPrint('✅ Metadata saved for ${item.clothingType} - Total: ${items.length} (Gender: ${item.gender ?? 'Not set'})');
      } else {
        debugPrint('⚠️ Item ${item.id} already exists in ${item.clothingType}, skipping');
      }
    } catch (e) {
      debugPrint('❌ Error saving metadata: $e');
      rethrow;
    }
  }

  // Get all items
  Future<List<ClothingItem>> getItems(String userId, String clothingType) async {
    try {
      final metadataPath = await _getMetadataPath(userId, clothingType);
      final metadataFile = File(metadataPath);

      if (!await metadataFile.exists()) {
        return [];
      }

      final content = await metadataFile.readAsString();
      if (content.isEmpty) {
        return [];
      }

      final List<dynamic> jsonList = jsonDecode(content);
      return jsonList.map((json) => ClothingItem.fromJson(json)).toList();

    } catch (e) {
      debugPrint('❌ Error getting items: $e');
      return [];
    }
  }

  // Get item by ID
  Future<ClothingItem?> getItemById(String userId, String clothingType, String itemId) async {
    final items = await getItems(userId, clothingType);
    try {
      return items.firstWhere((item) => item.id == itemId);
    } catch (e) {
      return null;
    }
  }

  // Get item count - Modified to handle Tops aggregation
  Future<int> getItemCount(String userId, String clothingType) async {
    final items = await getItems(userId, clothingType);
    return items.length;
  }

  // Helper method to migrate a single item
  Future<void> _migrateSingleItem(
      ClothingItem item,
      String userId,
      Directory oldDir,
      String oldFolder,
      String newClothingType,
      String newFolder,
      ) async {
    try {
      // Get the old image file path
      String oldImagePath = item.filePath;

      // If the path doesn't exist, try to construct it
      if (!await File(oldImagePath).exists()) {
        final fileName = path.basename(item.filePath);
        oldImagePath = '${oldDir.path}/$fileName';
      }

      final oldImageFile = File(oldImagePath);

      if (await oldImageFile.exists()) {
        // Check if item already exists in new folder to avoid duplicates
        final existingItems = await getItems(userId, newClothingType);
        final exists = existingItems.any((existing) => existing.id == item.id);

        if (!exists) {
          // Save to new location
          final newFileName = path.basename(item.filePath);
          final newPath = await saveImage(
            imageFile: oldImageFile,
            userId: userId,
            clothingType: newClothingType,
            fileName: newFileName,
          );

          // Create updated item with new path and clothing type (preserve gender)
          final updatedItem = item.copyWith(
            filePath: newPath,
            clothingType: newClothingType,
          );

          // Save to new metadata
          await saveItemMetadata(
            userId: userId,
            item: updatedItem,
          );

          // Delete old image file
          await oldImageFile.delete();

          debugPrint('  ✅ Migrated item: ${item.id} from $oldFolder to $newFolder (Gender: ${item.gender ?? 'Not set'})');
        } else {
          debugPrint('  ⏭️ Item ${item.id} already exists in $newFolder, skipping');
          // Delete the duplicate file
          await oldImageFile.delete();
        }
      } else {
        debugPrint('  ⚠️ Image file not found for item ${item.id}, skipping');
      }
    } catch (e) {
      debugPrint('  ❌ Error migrating item ${item.id}: $e');
    }
  }

  // Migrate existing items from old folders to new structure (runs only once per user)
  Future<void> migrateToNewFolderStructure(String userId) async {
    // Only run migration once per user
    if (_migratedUsers.contains(userId)) {
      debugPrint('⏭️ Migration already completed for user: $userId, skipping');
      return;
    }

    debugPrint('🔄 Starting migration to new folder structure for user: $userId');

    // Define old folder names to new clothing type mapping
    final migrationMap = {
      // Tops category items
      'tshirts': 'Tops',
      'shirts': 'Tops',
      'suits': 'Tops',
      'sweaters': 'Tops',
      'tank_tops': 'Tops',

      // Outerwear goes to others
      'outerwear': 'others',

      // Other categories
      'dresses': 'Dress',
      'footwear': 'Footwear',
      'pants': 'Pants',
      'sunglasses': 'Sunglasses',
      'headwear': 'Headwear',
      'scarf_tie': 'Scarf-Tie',
      'shorts': 'Shorts',
      'skirt': 'Skirt',
      'belt': 'Belt',
      'others': 'others',
    };

    int migratedCount = 0;
    final userDir = await _getUserDirectory(userId);

    for (var entry in migrationMap.entries) {
      final oldFolder = entry.key;
      final newClothingType = entry.value;
      final newFolder = _getFolderName(newClothingType);

      // Get the old directory path
      final oldDir = Directory('${userDir.path}/$oldFolder');

      // Check if old directory exists
      if (await oldDir.exists()) {
        debugPrint('📁 Found old folder: $oldFolder');

        // First, try to read metadata.json if it exists
        final oldMetadataPath = '${oldDir.path}/metadata.json';
        final oldMetadataFile = File(oldMetadataPath);

        if (await oldMetadataFile.exists()) {
          try {
            final content = await oldMetadataFile.readAsString();
            if (content.isNotEmpty) {
              final List<dynamic> jsonList = jsonDecode(content);
              final oldItems = jsonList.map((json) => ClothingItem.fromJson(json)).toList();

              if (oldItems.isNotEmpty) {
                debugPrint('📦 Found ${oldItems.length} items in metadata for $oldFolder');

                for (var item in oldItems) {
                  await _migrateSingleItem(item, userId, oldDir, oldFolder, newClothingType, newFolder);
                  migratedCount++;
                }
              }
            }
          } catch (e) {
            debugPrint('  ⚠️ Error reading metadata for $oldFolder: $e');
          }
        }

        // Also check for any image files that might not be in metadata
        final imageFiles = await oldDir.list().where((file) =>
        file is File && (file.path.endsWith('.jpg') || file.path.endsWith('.jpeg') || file.path.endsWith('.png'))
        ).toList();

        if (imageFiles.isNotEmpty) {
          debugPrint('📸 Found ${imageFiles.length} image files without metadata in $oldFolder');

          for (var imageFile in imageFiles) {
            if (imageFile is File) {
              final fileName = path.basename(imageFile.path);
              final id = 'migrated_${DateTime.now().millisecondsSinceEpoch}_$fileName';

              // Create a basic ClothingItem (gender will be set later by user)
              final item = ClothingItem(
                id: id,
                fileName: fileName,
                filePath: imageFile.path,
                clothingType: newClothingType == 'Tops' ? 'Tops' : newClothingType,
                color: 'Unknown',
                pattern: 'Unknown',
                uploadedAt: DateTime.now(),
                gender: null, // Will be set by user later
              );

              await _migrateSingleItem(item, userId, oldDir, oldFolder, newClothingType, newFolder);
              migratedCount++;
            }
          }
        }

        // Delete the entire old folder after migration
        try {
          await oldDir.delete(recursive: true);
          debugPrint('  🗑️ Deleted old folder: $oldFolder');
        } catch (e) {
          debugPrint('  ⚠️ Could not delete old folder $oldFolder: $e');
        }
      }
    }

    // Mark migration as completed for this user
    _migratedUsers.add(userId);
    debugPrint('✅ Migration complete! Migrated $migratedCount items');
  }

  // Clean up duplicate items in metadata
  Future<void> cleanupDuplicateItems(String userId) async {
    debugPrint('🧹 Cleaning up duplicate items for user: $userId');

    final categories = ['Tops', 'Dress', 'Footwear', 'Pants', 'Sunglasses', 'Headwear', 'Scarf-Tie', 'Shorts', 'Skirt', 'Belt', 'others'];

    for (var category in categories) {
      final items = await getItems(userId, category);
      if (items.length > 1) {
        // Check for duplicates by id
        final seen = <String>{};
        final uniqueItems = <ClothingItem>[];

        for (var item in items) {
          if (!seen.contains(item.id)) {
            seen.add(item.id);
            uniqueItems.add(item);
          } else {
            debugPrint('  🗑️ Removing duplicate item: ${item.id} from $category');
            // Delete the duplicate image file
            final imageFile = File(item.filePath);
            if (await imageFile.exists()) {
              await imageFile.delete();
            }
          }
        }

        if (uniqueItems.length != items.length) {
          // Save back unique items
          final metadataPath = await _getMetadataPath(userId, category);
          final metadataFile = File(metadataPath);
          final jsonList = uniqueItems.map((i) => i.toJson()).toList();
          await metadataFile.writeAsString(jsonEncode(jsonList));
          debugPrint('  ✅ Cleaned $category: removed ${items.length - uniqueItems.length} duplicates');
        }
      }
    }
  }

  // Update item with proper category change handling
  Future<void> updateItem({
    required String userId,
    required ClothingItem updatedItem,
  }) async {
    try {
      debugPrint('🔄 Updating item: ${updatedItem.id} (Gender: ${updatedItem.gender ?? 'Not set'})');

      // Try to find the item in all categories
      ClothingItem? originalItem;
      String? originalCategory;

      // Check all possible categories to find where this item currently exists
      final possibleTypes = [
        'Tops', 'Dress', 'Footwear', 'Pants',
        'Sunglasses', 'Headwear', 'Scarf-Tie',
        'Shorts', 'Skirt', 'Belt', 'others'
      ];

      for (var type in possibleTypes) {
        final items = await getItems(userId, type);
        try {
          final found = items.firstWhere((item) => item.id == updatedItem.id);
          originalItem = found;
          originalCategory = type;
          debugPrint('🔍 Found item in category: $type');
          break;
        } catch (e) {
          // Not found in this category
        }
      }

      if (originalItem != null && originalCategory != null) {
        // Check if clothing type changed
        if (originalItem.clothingType.toLowerCase() != updatedItem.clothingType.toLowerCase()) {
          debugPrint('🔄 Moving item from $originalCategory to ${updatedItem.clothingType}');

          // Move the image file to new category and get updated item
          final movedItem = await _moveImageToNewCategory(
            userId: userId,
            item: updatedItem,
            oldClothingType: originalCategory,
            newClothingType: updatedItem.clothingType,
          );

          // Remove from old category metadata
          await _removeItemFromCategory(userId, originalCategory, updatedItem.id);
          debugPrint('✅ Removed from old category: $originalCategory');

          // Add to new category metadata (using movedItem with correct path and gender)
          await saveItemMetadata(userId: userId, item: movedItem);
          debugPrint('✅ Added to new category: ${updatedItem.clothingType}');

        } else {
          // Category didn't change, just update metadata
          await _updateItemInSameCategory(userId, updatedItem);
        }
      } else {
        // Item not found anywhere, just save to new category
        debugPrint('⚠️ Original item not found, saving to new category only');
        await saveItemMetadata(userId: userId, item: updatedItem);
      }
    } catch (e) {
      debugPrint('❌ Error updating item: $e');
      rethrow;
    }
  }

  // Helper: Move image file to new category
  Future<ClothingItem> _moveImageToNewCategory({
    required String userId,
    required ClothingItem item,
    required String oldClothingType,
    required String newClothingType,
  }) async {
    try {
      // Get old and new directories
      final oldDir = await _getCategoryDirectory(userId, oldClothingType);
      final newDir = await _getCategoryDirectory(userId, newClothingType);

      // Get file paths
      final fileName = path.basename(item.filePath);
      final oldPath = '${oldDir.path}/$fileName';
      final newPath = '${newDir.path}/$fileName';

      debugPrint('📁 Moving from: $oldPath');
      debugPrint('📁 Moving to: $newPath');

      final oldFile = File(oldPath);
      if (await oldFile.exists()) {
        // Copy to new location
        await oldFile.copy(newPath);
        // Delete from old location
        await oldFile.delete();

        debugPrint('✅ Image moved successfully');

        // Return updated item with new path, clothing type, and preserve gender
        return item.copyWith(
          filePath: newPath,
          clothingType: newClothingType,
        );
      } else {
        debugPrint('⚠️ Image file not found at $oldPath');
        return item;
      }
    } catch (e) {
      debugPrint('❌ Error moving image: $e');
      rethrow;
    }
  }

  // Helper: Update item in same category
  Future<void> _updateItemInSameCategory(String userId, ClothingItem updatedItem) async {
    try {
      final metadataPath = await _getMetadataPath(userId, updatedItem.clothingType);
      final metadataFile = File(metadataPath);

      List<ClothingItem> items = await getItems(userId, updatedItem.clothingType);

      final index = items.indexWhere((item) => item.id == updatedItem.id);
      if (index != -1) {
        items[index] = updatedItem;
        final jsonList = items.map((i) => i.toJson()).toList();
        await metadataFile.writeAsString(jsonEncode(jsonList));
        debugPrint('✅ Item updated in same category (Gender: ${updatedItem.gender ?? 'Not set'})');
      }
    } catch (e) {
      debugPrint('❌ Error updating item in same category: $e');
      rethrow;
    }
  }

  // Helper: Remove item from category
  Future<void> _removeItemFromCategory(String userId, String clothingType, String itemId) async {
    try {
      final metadataPath = await _getMetadataPath(userId, clothingType);
      final metadataFile = File(metadataPath);

      if (await metadataFile.exists()) {
        // Get current items
        List<ClothingItem> items = await getItems(userId, clothingType);
        final beforeCount = items.length;

        // Remove the item
        items.removeWhere((item) => item.id == itemId);
        final afterCount = items.length;

        // Save back
        final jsonList = items.map((i) => i.toJson()).toList();
        await metadataFile.writeAsString(jsonEncode(jsonList));

        debugPrint('✅ Removed item from $clothingType category (Before: $beforeCount, After: $afterCount)');
      }
    } catch (e) {
      debugPrint('❌ Error removing item from category: $e');
      rethrow;
    }
  }

  // Delete item
  Future<void> deleteItem({
    required String userId,
    required String clothingType,
    required String itemId,
  }) async {
    try {
      final item = await getItemById(userId, clothingType, itemId);
      if (item != null) {
        // Delete image file
        final imageFile = File(item.filePath);
        if (await imageFile.exists()) {
          await imageFile.delete();
        }

        // Remove from metadata
        await _removeItemFromCategory(userId, clothingType, itemId);

        debugPrint('✅ Item deleted: $itemId');
      }
    } catch (e) {
      debugPrint('❌ Error deleting item: $e');
      rethrow;
    }
  }

  // Initialize default categories - ONLY creates metadata files, doesn't migrate
  Future<void> initializeUserCategories(String userId) async {
    debugPrint('📁 Initializing categories for user: $userId');

    // Create new metadata files (if they don't exist)
    final defaultTypes = [
      'Tops', 'Dress', 'Footwear', 'Pants',
      'Sunglasses', 'Headwear', 'Scarf-Tie',
      'Shorts', 'Skirt', 'Belt', 'others'
    ];

    for (var type in defaultTypes) {
      final metadataPath = await _getMetadataPath(userId, type);
      final metadataFile = File(metadataPath);
      if (!await metadataFile.exists()) {
        await metadataFile.writeAsString('[]');
        debugPrint('📁 Created metadata for $type');
      } else {
        // Count existing items
        final items = await getItems(userId, type);
        if (items.isNotEmpty) {
          debugPrint('📁 Found ${items.length} existing items in $type');
        }
      }
    }
  }

  // One-time migration - call this only once after app update
  Future<void> performOneTimeMigration(String userId) async {
    // Migrate existing items from old folders to new structure
    await migrateToNewFolderStructure(userId);

    // Clean up any duplicates
    await cleanupDuplicateItems(userId);
  }

  // ========== PROFILE IMAGE METHODS ==========

  // Save profile image
  Future<String> saveProfileImage({
    required File imageFile,
    required String userId,
    required String fileName,
  }) async {
    try {
      final userDir = await _getUserDirectory(userId);
      final profileDir = Directory('${userDir.path}/profile');

      if (!await profileDir.exists()) {
        await profileDir.create(recursive: true);
      }

      final newPath = '${profileDir.path}/$fileName';
      await imageFile.copy(newPath);

      debugPrint('✅ Profile image saved to: $newPath');
      return newPath;
    } catch (e) {
      debugPrint('❌ Error saving profile image: $e');
      rethrow;
    }
  }

  // Delete profile image
  Future<void> deleteProfileImage(String imagePath) async {
    try {
      final imageFile = File(imagePath);
      if (await imageFile.exists()) {
        await imageFile.delete();
        debugPrint('✅ Profile image deleted');
      }
    } catch (e) {
      debugPrint('❌ Error deleting profile image: $e');
      rethrow;
    }
  }

  // Get profile image
  Future<File?> getProfileImage(String userId) async {
    try {
      final userDir = await _getUserDirectory(userId);
      final profileDir = Directory('${userDir.path}/profile');

      if (!await profileDir.exists()) {
        return null;
      }

      final files = await profileDir.list().toList();
      if (files.isEmpty) {
        return null;
      }

      // Get the most recent profile image
      File? latestImage;
      DateTime? latestModified;

      for (var file in files) {
        if (file is File &&
            (file.path.endsWith('.jpg') ||
                file.path.endsWith('.jpeg') ||
                file.path.endsWith('.png'))) {
          final stat = await file.stat();
          if (latestModified == null || stat.modified.isAfter(latestModified)) {
            latestModified = stat.modified;
            latestImage = file;
          }
        }
      }

      return latestImage;
    } catch (e) {
      debugPrint('❌ Error getting profile image: $e');
      return null;
    }
  }

  // Get all profile images
  Future<List<File>> getAllProfileImages(String userId) async {
    try {
      final userDir = await _getUserDirectory(userId);
      final profileDir = Directory('${userDir.path}/profile');

      if (!await profileDir.exists()) {
        return [];
      }

      final files = await profileDir.list().toList();
      final imageFiles = <File>[];

      for (var file in files) {
        if (file is File &&
            (file.path.endsWith('.jpg') ||
                file.path.endsWith('.jpeg') ||
                file.path.endsWith('.png'))) {
          imageFiles.add(file);
        }
      }

      return imageFiles;
    } catch (e) {
      debugPrint('❌ Error getting all profile images: $e');
      return [];
    }
  }
}