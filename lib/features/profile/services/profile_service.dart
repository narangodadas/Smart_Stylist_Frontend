import 'dart:io';
import '../models/profile_model.dart';
import '../../../features/my_cupboard/services/local_storage_service.dart';
import 'gemini_service.dart';
import '../../../core/services/local_auth_service.dart';
import 'local_profile_store.dart';

class ProfileService {
  final LocalAuthService _auth = LocalAuthService();
  final LocalProfileStore _profileStore = LocalProfileStore();
  final LocalStorageService _storageService = LocalStorageService();
  final GeminiService _geminiService = GeminiService();

  // Fetch current user profile
  Future<ProfileModel?> getCurrentUserProfile() async {
    try {
      final user = _auth.currentUser;
      if (user == null) return null;

      final json = await _profileStore.readProfileJson(user.uid);
      if (json == null) return null;

      return ProfileModel.fromJson(json);
    } catch (e) {
      print('Error fetching profile: $e');
      rethrow;
    }
  }

  // Update user profile
  Future<void> updateProfile(ProfileModel profile) async {
    try {
      final user = _auth.currentUser;
      if (user == null) throw Exception('User not logged in');

      final updated = ProfileModel(
        uid: profile.uid,
        fullName: profile.fullName,
        email: profile.email,
        gender: profile.gender,
        age: profile.age,
        skinColor: profile.skinColor,
        profession: profile.profession,
        preferredOutfits: profile.preferredOutfits,
        preferredColors: profile.preferredColors,
        profileImagePath: profile.profileImagePath,
        createdAt: profile.createdAt,
        updatedAt: DateTime.now(),
      );

      await _profileStore.writeProfileJson(user.uid, updated.toJson());
      print('Profile updated successfully');
    } catch (e) {
      print('Error updating profile: $e');
      rethrow;
    }
  }

  // Save profile image locally and detect skin color
  Future<Map<String, dynamic>> saveProfileImageWithSkinDetection(
      File imageFile,
      String userId
      ) async {
    Map<String, dynamic> result = {
      'imagePath': null,
      'detectedSkinColor': null,
    };

    try {
      // Verify image file exists
      if (!await imageFile.exists()) {
        print('Image file does not exist at path: ${imageFile.path}');
        return result;
      }

      // Create a unique filename
      final fileName = 'profile_${DateTime.now().millisecondsSinceEpoch}.jpg';

      // Save to local storage
      final imagePath = await _storageService.saveProfileImage(
        imageFile: imageFile,
        userId: userId,
        fileName: fileName,
      );

      result['imagePath'] = imagePath;

      // Detect skin color using Gemini API
      try {
        // Wait a moment to ensure file is fully written
        await Future.delayed(const Duration(milliseconds: 500));

        final savedImage = File(imagePath);
        if (await savedImage.exists()) {
          final detectedSkinColor = await _geminiService.detectSkinColor(savedImage);
          result['detectedSkinColor'] = detectedSkinColor;
          print('Detected skin color: $detectedSkinColor');
        } else {
          print('Saved image file not found at: $imagePath');
        }
      } catch (e) {
        print('Error detecting skin color: $e');
      }

      return result;
    } catch (e) {
      print('Error saving profile image: $e');
      return result;
    }
  }

  // Get profile image
  Future<File?> getProfileImage(String userId) async {
    try {
      return await _storageService.getProfileImage(userId);
    } catch (e) {
      print('Error getting profile image: $e');
      return null;
    }
  }

  // Delete profile image
  Future<void> deleteProfileImage(String userId, String imagePath) async {
    try {
      await _storageService.deleteProfileImage(imagePath);

      // Also update local profile to remove the path reference
      final current = await _profileStore.readProfileJson(userId);
      if (current != null) {
        current['profileImagePath'] = null;
        current['updatedAt'] = DateTime.now().toIso8601String();
        await _profileStore.writeProfileJson(userId, current);
      }
    } catch (e) {
      print('Error deleting profile image: $e');
      rethrow;
    }
  }

  // Logout user
  Future<void> logout() async {
    try {
      await _auth.logout();
    } catch (e) {
      print('Error logging out: $e');
      rethrow;
    }
  }
}