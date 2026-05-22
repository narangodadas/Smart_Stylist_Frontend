import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/local_user.dart';
import 'local_auth_store.dart';

class LocalAuthService {
  static final LocalAuthService _instance = LocalAuthService._internal();
  factory LocalAuthService() => _instance;
  LocalAuthService._internal();

  final LocalAuthStore _store = LocalAuthStore();
  final StreamController<LocalUser?> _authController = StreamController<LocalUser?>.broadcast();

  LocalUser? _currentUser;
  bool _initialized = false;

  LocalUser? get currentUser => _currentUser;
  Stream<LocalUser?> authStateChanges() => _authController.stream;

  bool get isInitialized => _initialized;
  LocalUser? getCurrentUser() => _currentUser;

  Future<void> initialize() async {
    if (_initialized) return;
    _initialized = true;

    final uid = await _store.readSessionUid();
    if (uid == null) {
      _setUser(null);
      return;
    }

    final record = await _store.findByUid(uid);
    if (record == null) {
      await _store.writeSessionUid(null);
      _setUser(null);
      return;
    }

    final seed = record.profileSeed;
    _setUser(
      LocalUser(
        uid: record.uid,
        email: record.email,
        fullName: (seed['fullName'] ?? '').toString(),
        gender: (seed['gender'] ?? '').toString(),
        age: (seed['age'] ?? '').toString(),
      ),
    );
  }

  Future<LocalUser> signUp({
    required String fullName,
    required String email,
    required String password,
    required String gender,
    required String age,
  }) async {
    final uid = DateTime.now().microsecondsSinceEpoch.toString();

    final profileSeed = <String, dynamic>{
      'uid': uid,
      'fullName': fullName,
      'email': email,
      'gender': gender,
      'age': age,
    };

    await _store.createUser(
      uid: uid,
      email: email,
      password: password,
      profileSeed: profileSeed,
    );

    final user = LocalUser(
      uid: uid,
      email: email,
      fullName: fullName,
      gender: gender,
      age: age,
    );

    await _store.writeSessionUid(uid);
    _setUser(user);

    // ✅ Set new signup flag for profile dialog
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('new_signup_$uid', true);
    debugPrint('✅ New signup flag set for user: $email (UID: $uid)');

    return user;
  }

  Future<LocalUser> login({required String email, required String password}) async {
    final ok = await _store.verifyCredentials(email: email, password: password);
    if (!ok) {
      throw Exception('Invalid email or password.');
    }

    final record = await _store.findByEmail(email);
    if (record == null) {
      throw Exception('Invalid email or password.');
    }

    final seed = record.profileSeed;
    final user = LocalUser(
      uid: record.uid,
      email: record.email,
      fullName: (seed['fullName'] ?? '').toString(),
      gender: (seed['gender'] ?? '').toString(),
      age: (seed['age'] ?? '').toString(),
    );

    await _store.writeSessionUid(record.uid);
    _setUser(user);

    return user;
  }

  Future<void> logout() async {
    await _store.writeSessionUid(null);
    _setUser(null);
  }

  Future<void> resetPasswordByEmail({
    required String email,
    required String newPassword,
  }) async {
    // ✅ Fixed: Use 'newPassword' parameter name to match local_auth_store.dart
    await _store.updatePasswordByEmail(email: email, newPassword: newPassword);
  }

  void _setUser(LocalUser? user) {
    _currentUser = user;
    _authController.add(user);
    debugPrint(user == null ? 'ℹ️ LocalAuth: logged out' : '✅ LocalAuth: logged in as ${user.email}');
  }

  @visibleForTesting
  void disposeForTests() {
    _authController.close();
  }
}