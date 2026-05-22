import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';

class StoredUserRecord {
  final String uid;
  final String email;
  final String password; // NOTE: stored as plaintext (can be upgraded later)
  final Map<String, dynamic> profileSeed;

  const StoredUserRecord({
    required this.uid,
    required this.email,
    required this.password,
    required this.profileSeed,
  });

  Map<String, dynamic> toJson() => {
        'uid': uid,
        'email': email,
        'password': password,
        'profileSeed': profileSeed,
      };

  factory StoredUserRecord.fromJson(Map<String, dynamic> json) {
    return StoredUserRecord(
      uid: (json['uid'] ?? '').toString(),
      email: (json['email'] ?? '').toString(),
      password: (json['password'] ?? '').toString(),
      profileSeed: (json['profileSeed'] as Map?)?.cast<String, dynamic>() ?? const {},
    );
  }
}

class LocalAuthStore {
  static final LocalAuthStore _instance = LocalAuthStore._internal();
  factory LocalAuthStore() => _instance;
  LocalAuthStore._internal();

  Future<Directory> _getRootDir() async {
    final dir = await getApplicationDocumentsDirectory();
    return dir;
  }

  Future<File> _getUsersFile() async {
    final root = await _getRootDir();
    return File('${root.path}/local_auth_users.json');
  }

  Future<File> _getSessionFile() async {
    final root = await _getRootDir();
    return File('${root.path}/local_auth_session.json');
  }

  Future<List<StoredUserRecord>> _readUsers() async {
    final file = await _getUsersFile();
    if (!await file.exists()) return [];
    final raw = await file.readAsString();
    if (raw.trim().isEmpty) return [];
    final decoded = jsonDecode(raw);
    if (decoded is! List) return [];
    return decoded
        .whereType<Map>()
        .map((e) => StoredUserRecord.fromJson(e.cast<String, dynamic>()))
        .toList();
  }

  Future<void> _writeUsers(List<StoredUserRecord> users) async {
    final file = await _getUsersFile();
    await file.writeAsString(jsonEncode(users.map((u) => u.toJson()).toList()));
  }

  Future<StoredUserRecord?> findByEmail(String email) async {
    final users = await _readUsers();
    try {
      return users.firstWhere((u) => u.email.toLowerCase() == email.toLowerCase());
    } catch (_) {
      return null;
    }
  }

  Future<StoredUserRecord?> findByUid(String uid) async {
    final users = await _readUsers();
    try {
      return users.firstWhere((u) => u.uid == uid);
    } catch (_) {
      return null;
    }
  }

  Future<void> createUser({
    required String uid,
    required String email,
    required String password,
    required Map<String, dynamic> profileSeed,
  }) async {
    final existing = await findByEmail(email);
    if (existing != null) {
      throw Exception('An account already exists for that email.');
    }

    final users = await _readUsers();
    users.add(
      StoredUserRecord(
        uid: uid,
        email: email,
        password: password,
        profileSeed: profileSeed,
      ),
    );
    await _writeUsers(users);
  }

  Future<bool> verifyCredentials({required String email, required String password}) async {
    final record = await findByEmail(email);
    if (record == null) return false;
    return record.password == password;
  }

  Future<void> updatePasswordByEmail({required String email, required String newPassword}) async {
    final users = await _readUsers();
    final idx = users.indexWhere((u) => u.email.toLowerCase() == email.toLowerCase());
    if (idx == -1) {
      throw Exception('No account found for that email.');
    }

    final existing = users[idx];
    users[idx] = StoredUserRecord(
      uid: existing.uid,
      email: existing.email,
      password: newPassword,
      profileSeed: existing.profileSeed,
    );
    await _writeUsers(users);
  }

  Future<void> writeSessionUid(String? uid) async {
    final file = await _getSessionFile();
    if (uid == null) {
      if (await file.exists()) {
        await file.delete();
      }
      return;
    }
    await file.writeAsString(jsonEncode({'uid': uid}));
  }

  Future<String?> readSessionUid() async {
    final file = await _getSessionFile();
    if (!await file.exists()) return null;
    final raw = await file.readAsString();
    if (raw.trim().isEmpty) return null;
    final decoded = jsonDecode(raw);
    if (decoded is Map && decoded['uid'] != null) {
      return decoded['uid'].toString();
    }
    return null;
  }
}

