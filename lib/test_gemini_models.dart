// lib/test_gemini_models.dart
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:flutter/material.dart';
import 'core/services/api_key_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final apiKeyService = ApiKeyService();
  await apiKeyService.initializeKeys();

  final apiKey = await apiKeyService.getGeminiKey();

  if (apiKey == null) {
    print('❌ No Gemini API key found');
    return;
  }

  print('🔍 Fetching available Gemini models...');

  // Try both API versions
  final apiVersions = ['v1', 'v1beta'];

  for (final version in apiVersions) {
    try {
      final response = await http.get(
        Uri.parse('https://generativelanguage.googleapis.com/$version/models?key=$apiKey'),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final models = data['models'] as List;

        print('\n✅ Available models in $version:');
        for (var model in models) {
          print('   - ${model['name']}');
          print('     Display: ${model['displayName']}');
          print('     Methods: ${model['supportedGenerationMethods']}');
        }
      } else {
        print('❌ Error with $version: ${response.statusCode}');
      }
    } catch (e) {
      print('❌ Exception with $version: $e');
    }
  }

  runApp(Container());
}