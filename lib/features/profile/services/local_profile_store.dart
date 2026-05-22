import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';

class LocalProfileStore {
  static final LocalProfileStore _instance = LocalProfileStore._internal();
  factory LocalProfileStore() => _instance;
  LocalProfileStore._internal();

  Future<Directory> _getUserDir(String userId) async {
    final root = await getApplicationDocumentsDirectory();
    final dir = Directory('${root.path}/users/$userId');
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  Future<File> _getProfileFile(String userId) async {
    final userDir = await _getUserDir(userId);
    return File('${userDir.path}/profile.json');
  }

  Future<Map<String, dynamic>?> readProfileJson(String userId) async {
    final file = await _getProfileFile(userId);
    if (!await file.exists()) return null;
    final raw = await file.readAsString();
    if (raw.trim().isEmpty) return null;
    final decoded = jsonDecode(raw);
    if (decoded is Map) return decoded.cast<String, dynamic>();
    return null;
  }

  Future<void> writeProfileJson(String userId, Map<String, dynamic> json) async {
    final file = await _getProfileFile(userId);
    await file.writeAsString(jsonEncode(json));
  }
}

