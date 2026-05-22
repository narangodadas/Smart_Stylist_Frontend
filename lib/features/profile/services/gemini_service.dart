import 'dart:io';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:path/path.dart' as path;
import 'package:flutter/foundation.dart';

class GeminiService {
  // Using the same working models as your outfit service
  static const List<Map<String, String>> _modelCandidates = [
    {'version': 'v1beta', 'model': 'gemini-2.5-flash'},
    {'version': 'v1', 'model': 'gemini-2.5-flash'},
    {'version': 'v1beta', 'model': 'gemini-2.5-pro'},
    {'version': 'v1', 'model': 'gemini-2.5-pro'},
    {'version': 'v1beta', 'model': 'gemini-2.0-flash'},
    {'version': 'v1', 'model': 'gemini-2.0-flash'},
  ];

  static const Duration _timeout = Duration(seconds: 60);
  static String? _workingEndpoint;
  static String? _workingModelName;

  String? _apiKey;
  bool _isInitialized = false;

  GeminiService() {
    _initApiKey();
  }

  Future<void> _initApiKey() async {
    try {
      // Check if dotenv is already loaded
      if (dotenv.isEveryDefined(['GEMINI_API_KEY'])) {
        _apiKey = dotenv.env['GEMINI_API_KEY'];
        _isInitialized = true;
        debugPrint('GeminiService (Profile): API key loaded from existing dotenv');
        return;
      }

      // Try to load if not already loaded
      await dotenv.load(fileName: 'assets/.env');
      _apiKey = dotenv.env['GEMINI_API_KEY'];
      _isInitialized = true;
      debugPrint('GeminiService (Profile): API key loaded successfully');
    } catch (e) {
      debugPrint('GeminiService (Profile): Error loading API key - $e');
      _apiKey = null;
      _isInitialized = true;
    }
  }

  Future<String?> detectSkinColor(File imageFile) async {
    try {
      // Ensure API key is loaded
      if (!_isInitialized) {
        await _initApiKey();
      }

      if (_apiKey == null || _apiKey!.isEmpty) {
        debugPrint('GeminiService (Profile): API key not found');
        return null;
      }

      // Check if image file exists
      if (!await imageFile.exists()) {
        debugPrint('GeminiService (Profile): Image file does not exist at path: ${imageFile.path}');
        return null;
      }

      // Read image as base64
      final bytes = await imageFile.readAsBytes();
      final base64Image = base64Encode(bytes);

      // Get file extension
      final fileExtension = path.extension(imageFile.path).replaceAll('.', '');
      final mimeType = _getMimeType(fileExtension);

      debugPrint('GeminiService (Profile): Analyzing image for skin color...');

      // Prepare the prompt for skin color detection
      final prompt = '''
Analyze this person's photo and identify their skin tone category. 
Choose one from: Fair, Light, Medium, Olive, Tan, Brown, Dark.
Return only the skin color name. If the person's face is not clearly visible or you cannot determine, return "UNKNOWN".
Do not include any additional text or explanation.
''';

      // Try multiple endpoints until one works
      final endpointsToTry = _workingEndpoint != null
          ? [_workingEndpoint!]
          : _modelCandidates
          .map((c) => 'https://generativelanguage.googleapis.com/${c['version']}/models/${c['model']}:generateContent')
          .toList();

      String? detectedColor;

      for (final endpoint in endpointsToTry) {
        try {
          debugPrint('📤 Trying profile endpoint: $endpoint');

          final result = await _tryEndpoint(
            endpoint: endpoint,
            apiKey: _apiKey!,
            prompt: prompt,
            base64Image: base64Image,
            mimeType: mimeType,
          );

          if (result != null) {
            detectedColor = result;
            _workingEndpoint = endpoint;
            final modelMatch = RegExp(r'models/([^:]+)').firstMatch(endpoint);
            _workingModelName = modelMatch?.group(1) ?? 'Gemini';
            debugPrint('✅ Profile service working with model: $_workingModelName');
            break;
          }
        } catch (e) {
          debugPrint('⚠️ Profile endpoint failed: $e');
          continue;
        }
      }

      if (detectedColor != null) {
        debugPrint('GeminiService (Profile): Raw detection result: $detectedColor');

        // Validate if detected color is in our list
        final validColors = ['Fair', 'Light', 'Medium', 'Olive', 'Tan', 'Brown', 'Dark'];

        if (validColors.contains(detectedColor)) {
          debugPrint('GeminiService (Profile): Valid color detected: $detectedColor');
          return detectedColor;
        } else if (detectedColor.contains('UNKNOWN')) {
          debugPrint('GeminiService (Profile): Could not detect skin color');
          return null;
        } else {
          // Try to map similar colors
          final mappedColor = _mapSimilarColor(detectedColor);
          if (mappedColor != null) {
            debugPrint('GeminiService (Profile): Mapped "$detectedColor" to "$mappedColor"');
          }
          return mappedColor;
        }
      }

      return null;
    } catch (e) {
      debugPrint('GeminiService (Profile): Error detecting skin color: $e');
      return null;
    }
  }

  Future<String?> _tryEndpoint({
    required String endpoint,
    required String apiKey,
    required String prompt,
    required String base64Image,
    required String mimeType,
  }) async {
    final requestBody = {
      'contents': [
        {
          'parts': [
            {'text': prompt},
            {
              'inlineData': {
                'mimeType': mimeType,
                'data': base64Image,
              }
            }
          ]
        }
      ],
      'generationConfig': {
        'temperature': 0.4,
        'maxOutputTokens': 50,
        'topP': 0.95,
        'topK': 40,
      }
    };

    try {
      final response = await http
          .post(
        Uri.parse('$endpoint?key=$apiKey'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(requestBody),
      )
          .timeout(_timeout);

      if (response.statusCode != 200) {
        if (response.statusCode == 404) {
          debugPrint('   Profile endpoint: Model not found (404)');
        } else if (response.statusCode == 429) {
          debugPrint('   Profile endpoint: Rate limited (429)');
        } else {
          debugPrint('   Profile endpoint: Error ${response.statusCode}');
        }
        return null;
      }

      final jsonResponse = jsonDecode(response.body);
      String? responseText;
      try {
        responseText = jsonResponse['candidates']?[0]?['content']?['parts']?[0]?['text'];
      } catch (e) {
        debugPrint('❌ Profile endpoint: Failed to parse response: $e');
        return null;
      }

      if (responseText == null || responseText.isEmpty) {
        debugPrint('❌ Profile endpoint: No text in response');
        return null;
      }

      return responseText.trim();
    } catch (e) {
      debugPrint('❌ Profile endpoint: Network error: $e');
      return null;
    }
  }

  String _getMimeType(String extension) {
    switch (extension.toLowerCase()) {
      case 'jpg':
      case 'jpeg':
        return 'image/jpeg';
      case 'png':
        return 'image/png';
      case 'webp':
        return 'image/webp';
      default:
        return 'image/jpeg';
    }
  }

  String? _mapSimilarColor(String detectedColor) {
    final lowerColor = detectedColor.toLowerCase();
    if (lowerColor.contains('fair') || lowerColor.contains('porcelain') || lowerColor.contains('ivory')) return 'Fair';
    if (lowerColor.contains('light') || lowerColor.contains('pale') || lowerColor.contains('cream')) return 'Light';
    if (lowerColor.contains('medium') || lowerColor.contains('beige') || lowerColor.contains('honey')) return 'Medium';
    if (lowerColor.contains('olive')) return 'Olive';
    if (lowerColor.contains('tan') || lowerColor.contains('golden') || lowerColor.contains('caramel')) return 'Tan';
    if (lowerColor.contains('brown') || lowerColor.contains('chestnut') || lowerColor.contains('cocoa')) return 'Brown';
    if (lowerColor.contains('dark') || lowerColor.contains('deep') || lowerColor.contains('black') || lowerColor.contains('ebony')) return 'Dark';
    return null;
  }
}