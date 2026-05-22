// lib/core/services/api_key_service.dart
import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class ApiKeyService {
  static final ApiKeyService _instance = ApiKeyService._internal();
  factory ApiKeyService() => _instance;
  ApiKeyService._internal();

  final _secureStorage = const FlutterSecureStorage();

  static const String _geminiKeyKey = 'gemini_api_key';

  // Load keys from .env and store securely
  Future<void> initializeKeys() async {
    try {
      // Check if .env is loaded
      bool hasEnvVars = dotenv.isEveryDefined(['GEMINI_API_KEY']);

      if (!hasEnvVars) {
        debugPrint('⚠️ .env file not properly loaded or missing keys');
        debugPrint('⚠️ Please check your .env file in the project root');
        debugPrint('⚠️ Expected format:');
        debugPrint('   GEMINI_API_KEY=your-key-here');
        return;
      }

      // Load from .env
      final geminiKey = dotenv.env['GEMINI_API_KEY'];

      if (geminiKey != null && geminiKey.isNotEmpty && geminiKey != 'your-gemini-api-key-here') {
        await _secureStorage.write(key: _geminiKeyKey, value: geminiKey);
        debugPrint('✅ Gemini API key stored securely');
      } else {
        debugPrint('⚠️ Gemini API key not found or using placeholder in .env');
      }
    } catch (e) {
      debugPrint('❌ Error initializing API keys: $e');
    }
  }

  // Get Gemini key
  Future<String?> getGeminiKey() async {
    try {
      return await _secureStorage.read(key: _geminiKeyKey);
    } catch (e) {
      debugPrint('❌ Error reading Gemini key: $e');
      return null;
    }
  }

  // Check if key is available
  Future<bool> hasGeminiKey() async {
    final key = await getGeminiKey();
    return key != null && key.isNotEmpty;
  }

  // Clear all keys (useful for logout)
  Future<void> clearKeys() async {
    try {
      await _secureStorage.delete(key: _geminiKeyKey);
      debugPrint('✅ API keys cleared');
    } catch (e) {
      debugPrint('❌ Error clearing keys: $e');
    }
  }
}