// lib/core/services/gemini_key_manager.dart
import 'dart:collection';
import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

/// Manages a pool of Gemini API keys loaded from the .env file and rotates
/// between them automatically.
///
/// How it works:
/// - Reads GEMINI_API_KEY, GEMINI_API_KEY_1, GEMINI_API_KEY_2 ... up to
///   GEMINI_API_KEY_20 from the .env file (empty/missing ones are skipped).
/// - Every request starts from the "last known good" key so we don't always
///   hammer key #1 first.
/// - If a key returns 429 (rate limited) or 403 (quota/permission denied),
///   the manager moves on to the next key in the pool automatically.
/// - Any other error (400, 404, network error, etc.) is NOT a key problem,
///   so it's returned as-is instead of burning through every key for
///   nothing.
///
/// This is a singleton — both GeminiService classes (outfit + profile) can
/// share the same pool and the same "last good key" pointer.
class GeminiKeyManager {
  GeminiKeyManager._internal();
  static final GeminiKeyManager _instance = GeminiKeyManager._internal();
  factory GeminiKeyManager() => _instance;

  /// How many numbered keys (GEMINI_API_KEY_1 .. GEMINI_API_KEY_N) to scan
  /// for in the .env file. Bump this up if you ever add more than 20 keys.
  static const int _maxNumberedKeys = 20;

  List<String> _keys = [];
  bool _loaded = false;

  /// Index (in [_keys]) of the key that last succeeded.
  int _lastGoodIndex = 0;

  Future<void> _ensureLoaded() async {
    if (_loaded) return;

    try {
      if (!dotenv.isInitialized) {
        await dotenv.load(fileName: 'assets/.env');
      }
    } catch (e) {
      // Might already be loaded elsewhere in the app — that's fine.
      debugPrint('GeminiKeyManager: dotenv load skipped/failed: $e');
    }

    final found = <String>[];

    final single = dotenv.env['GEMINI_API_KEY'];
    if (single != null && single.trim().isNotEmpty) {
      found.add(single.trim());
    }

    for (int i = 1; i <= _maxNumberedKeys; i++) {
      final k = dotenv.env['GEMINI_API_KEY_$i'];
      if (k != null && k.trim().isNotEmpty) {
        found.add(k.trim());
      }
    }

    // Preserve order, remove accidental duplicates.
    _keys = LinkedHashSet<String>.from(found).toList();
    _loaded = true;

    debugPrint('🔑 GeminiKeyManager: loaded ${_keys.length} API key(s) from .env');

    if (_keys.isEmpty) {
      debugPrint('❌ GeminiKeyManager: NO Gemini API keys found in .env!');
    }
  }

  /// Returns all configured, non-empty keys.
  Future<List<String>> getKeys() async {
    await _ensureLoaded();
    return _keys;
  }

  /// Index to start rotation from on the next request.
  int get lastGoodIndex => _lastGoodIndex;

  /// Call this after a key succeeds so future requests start there first.
  void reportSuccess(int index) {
    if (_keys.isEmpty) return;
    _lastGoodIndex = index % _keys.length;
  }

  /// Masks a key for safe logging, e.g. "AIza...9kQ2".
  String maskKey(String key) {
    if (key.length <= 8) return '****';
    return '${key.substring(0, 4)}...${key.substring(key.length - 4)}';
  }
}