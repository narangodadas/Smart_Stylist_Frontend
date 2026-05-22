import 'package:shared_preferences/shared_preferences.dart';

import '../../my_cupboard/services/default_items_service.dart';
import '../../../core/services/local_auth_service.dart';
import '../../profile/models/profile_model.dart';
import '../../profile/services/local_profile_store.dart';
import '../../../core/models/local_user.dart';

class AuthService {
  final LocalAuthService _auth = LocalAuthService();
  final LocalProfileStore _profileStore = LocalProfileStore();

  Future<LocalUser> signUp({
    required String fullName,
    required String email,
    required String password,
    required String gender,
    required String age,
  }) async {
    try {
      final user = await _auth.signUp(
        fullName: fullName,
        email: email,
        password: password,
        gender: gender,
        age: age,
      );

      final now = DateTime.now();
      final profile = ProfileModel(
        uid: user.uid,
        fullName: fullName,
        email: email,
        gender: gender,
        age: age,
        skinColor: null,
        profession: null,
        preferredOutfits: const [],
        preferredColors: const [],
        profileImagePath: null,
        createdAt: now,
        updatedAt: now,
      );
      await _profileStore.writeProfileJson(user.uid, profile.toJson());

      final DefaultItemsService defaultItemsService = DefaultItemsService();
      await defaultItemsService.loadDefaultItemsForUser(user.uid);

      // Store a flag indicating this is a new signup
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      await prefs.setBool('new_signup_${user.uid}', true);

      return user;
    } catch (e) {
      throw Exception("Something went wrong: ${e.toString()}");
    }
  }

  Future<LocalUser> login({
    required String email,
    required String password,
  }) async {
    try {
      final user = await _auth.login(email: email, password: password);

      // Clear the new signup flag for this user when they log in
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      await prefs.remove('new_signup_${user.uid}');

      return user;
    } catch (e) {
      throw Exception("Something went wrong: ${e.toString()}");
    }
  }

  // Simple password reset - just update the password directly
  Future<void> resetPassword({required String email, required String newPassword}) async {
    try {
      await _auth.resetPasswordByEmail(email: email, newPassword: newPassword);
    } catch (e) {
      throw Exception(e.toString().replaceAll("Exception: ", ""));
    }
  }
}