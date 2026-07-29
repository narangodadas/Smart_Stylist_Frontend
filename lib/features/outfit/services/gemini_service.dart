// lib/features/outfit/services/gemini_service.dart
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter/foundation.dart';
import '../../../core/services/gemini_key_manager.dart';
import '../../my_cupboard/models/clothing_item.dart';
import '../models/outfit_recommendation.dart';
import '../models/outfit_item.dart';
import 'base_ai_service.dart';
import 'occasion_rules_service.dart';

class GeminiService extends BaseAIService {
  static const List<Map<String, String>> _modelCandidates = [
    {'version': 'v1',     'model': 'gemini-2.5-pro'},
    {'version': 'v1beta', 'model': 'gemini-2.5-pro'},
    {'version': 'v1',     'model': 'gemini-2.5-flash'},
    {'version': 'v1beta', 'model': 'gemini-2.5-flash'},
  ];

  static const Duration _timeout = Duration(seconds: 60);
  static String? _workingEndpoint;
  static String? _workingModelName;

  final GeminiKeyManager _keyManager = GeminiKeyManager();

  // ─── Category detection ───────────────────────────────────────────────────

  bool _isTop(ClothingItem item) {
    final type = item.clothingType.toLowerCase();
    return type.contains('shirt') || type.contains('t-shirt') ||
        type.contains('blouse') || type.contains('sweater') ||
        type.contains('hoodie') || type.contains('jacket') ||
        type.contains('top') || type.contains('outerwear');
  }

  bool _isBottom(ClothingItem item) {
    final type = item.clothingType.toLowerCase();
    return type.contains('pant') || type.contains('trouser') ||
        type.contains('jean') || type.contains('short') ||
        type.contains('skirt');
  }

  bool _isDress(ClothingItem item) =>
      item.clothingType.toLowerCase().contains('dress');

  bool _isFootwear(ClothingItem item) {
    final type = item.clothingType.toLowerCase();
    return type.contains('shoe') || type.contains('sneaker') ||
        type.contains('boot') || type.contains('sandal') ||
        type.contains('loafer') || type.contains('footwear');
  }

  bool _isAccessory(ClothingItem item) {
    final type = item.clothingType.toLowerCase();
    return type.contains('sunglass') || type.contains('headwear') ||
        type.contains('scarf') || type.contains('belt') ||
        type.contains('tie') || type.contains('bag');
  }

  // ─── Pre-filter items by occasion rules before sending to Gemini ─────────

  List<ClothingItem> _filterByOccasion(
      List<ClothingItem> items, String occasion) {
    return items.where((item) {
      if (OccasionRulesService.isTypeForbidden(item.clothingType, occasion)) {
        debugPrint(
            '🚫 Gemini pre-filter removed "${item.clothingType}" — forbidden for $occasion');
        return false;
      }
      if (OccasionRulesService.isPatternForbidden(item.pattern, occasion)) {
        debugPrint(
            '🚫 Gemini pre-filter removed "${item.pattern} ${item.clothingType}" — pattern forbidden for $occasion');
        return false;
      }
      return true;
    }).toList();
  }

  // ─── Main generation entry point ──────────────────────────────────────────

  @override
  Future<OutfitRecommendation?> generateOutfit({
    required String occasion,
    required String location,
    required String weather,
    required String timeOfDay,
    String? description,
    required List<ClothingItem> availableItems,
    String? variationHint,
    String? userGender,
  }) async {
    try {
      final keys = await _keyManager.getKeys();
      if (keys.isEmpty) {
        debugPrint('❌ Gemini: No API keys configured in .env');
        return null;
      }

      // Pre-filter items by occasion rules before building the prompt
      final filteredItems = _filterByOccasion(availableItems, occasion);
      debugPrint(
          '📊 Gemini pre-filter: ${availableItems.length} → ${filteredItems.length} items after occasion filter');

      final itemsMap = {for (var item in availableItems) item.id: item};

      final prompt = buildPrompt(
        occasion: occasion,
        location: location,
        weather: weather,
        timeOfDay: timeOfDay,
        description: description,
        availableItems: filteredItems, // use filtered list
        variationHint: variationHint,
        userGender: userGender,
      );

      OutfitRecommendation? recommendation;

      final candidatesToTry = _workingEndpoint != null
          ? [_workingEndpoint!]
          : _modelCandidates
          .map((c) =>
      'https://generativelanguage.googleapis.com/${c['version']}/models/${c['model']}:generateContent')
          .toList();

      debugPrint('🔍 Trying Gemini models with ${keys.length} key(s) available...');

      for (final endpoint in candidatesToTry) {
        try {
          debugPrint('📤 Trying endpoint: $endpoint');

          recommendation = await _tryEndpointWithKeyRotation(
            endpoint: endpoint,
            keys: keys,
            prompt: prompt,
            itemsMap: itemsMap,
            source: 'Gemini',
            variationHint: variationHint,
            userGender: userGender,
          );

          if (recommendation != null) {
            _workingEndpoint = endpoint;
            final modelMatch =
            RegExp(r'models/([^:]+)').firstMatch(endpoint);
            _workingModelName = modelMatch?.group(1) ?? 'Gemini';
            debugPrint('✅ Success! Using model: $_workingModelName');
            break;
          }
        } catch (e) {
          debugPrint('⚠️ Endpoint failed: $e');
          continue;
        }
      }

      return recommendation;
    } catch (e) {
      debugPrint('❌ Gemini service error: $e');
      return null;
    }
  }

  /// Tries a single endpoint, rotating through every available API key.
  /// Rotation starts from the last key that worked, so we spread load
  /// across the pool instead of always hitting key #1 first.
  ///
  /// - 429 (rate limited) or 403 (quota/permission) → move to next key.
  /// - Any other failure (network error, 5xx, timeout) → also try next key,
  ///   since it could still be key-specific (e.g. a suspended key).
  /// - 200 → parse and return immediately.
  Future<OutfitRecommendation?> _tryEndpointWithKeyRotation({
    required String endpoint,
    required List<String> keys,
    required String prompt,
    required Map<String, ClothingItem> itemsMap,
    required String source,
    String? variationHint,
    String? userGender,
  }) async {
    final requestBody = {
      'contents': [
        {
          'parts': [
            {'text': prompt}
          ]
        }
      ],
      'generationConfig': {
        'temperature': 0.7,
        'maxOutputTokens': 2048,
        'topP': 0.95,
        'topK': 40,
      }
    };

    final startIndex = _keyManager.lastGoodIndex;

    for (int offset = 0; offset < keys.length; offset++) {
      final keyIndex = (startIndex + offset) % keys.length;
      final apiKey = keys[keyIndex];
      final maskedKey = _keyManager.maskKey(apiKey);

      try {
        final response = await http
            .post(
          Uri.parse('$endpoint?key=$apiKey'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode(requestBody),
        )
            .timeout(_timeout);

        if (response.statusCode == 200) {
          final jsonResponse = jsonDecode(response.body);
          String? responseText;
          try {
            responseText = jsonResponse['candidates']?[0]?['content']
            ?['parts']?[0]?['text'];
          } catch (e) {
            debugPrint('❌ Failed to parse response: $e');
            return null;
          }

          if (responseText == null || responseText.isEmpty) {
            debugPrint('❌ No text in response (key $maskedKey)');
            continue; // try next key just in case
          }

          _keyManager.reportSuccess(keyIndex);
          debugPrint('✅ Key $maskedKey worked');

          return parseResponse(
            responseText,
            source,
            itemsMap,
            variationHint: variationHint,
            userGender: userGender,
          );
        }

        if (response.statusCode == 429) {
          debugPrint('   🔁 Key $maskedKey rate limited (429), trying next key...');
          continue;
        }

        if (response.statusCode == 403) {
          debugPrint('   🔁 Key $maskedKey quota/permission denied (403), trying next key...');
          continue;
        }

        if (response.statusCode == 404) {
          // Model/endpoint not found — not key-related, no point rotating
          // keys for this endpoint. Let the outer loop try the next model.
          debugPrint('   Model not found (404) on this endpoint');
          return null;
        }

        debugPrint('   Key $maskedKey error ${response.statusCode}, trying next key...');
        continue;
      } catch (e) {
        debugPrint('   ⚠️ Key $maskedKey network error: $e, trying next key...');
        continue;
      }
    }

    debugPrint('❌ All ${keys.length} key(s) failed for this endpoint');
    return null;
  }

  // ─── Prompt builder ───────────────────────────────────────────────────────

  @override
  String buildPrompt({
    required String occasion,
    required String location,
    required String weather,
    required String timeOfDay,
    String? description,
    required List<ClothingItem> availableItems,
    String? variationHint,
    String? userGender,
  }) {
    final tops        = <ClothingItem>[];
    final bottoms     = <ClothingItem>[];
    final dresses     = <ClothingItem>[];
    final footwear    = <ClothingItem>[];
    final accessories = <ClothingItem>[];

    for (var item in availableItems) {
      if (_isFootwear(item))      footwear.add(item);
      else if (_isDress(item))    dresses.add(item);
      else if (_isTop(item))      tops.add(item);
      else if (_isBottom(item))   bottoms.add(item);
      else if (_isAccessory(item)) accessories.add(item);
    }

    debugPrint('📊 Gemini Categorisation (post-filter):');
    debugPrint('   Tops: ${tops.length}');
    debugPrint('   Bottoms: ${bottoms.length}');
    debugPrint('   Dresses: ${dresses.length}');
    debugPrint('   Footwear: ${footwear.length}');
    debugPrint('   Accessories: ${accessories.length}');

    String formatItems(List<ClothingItem> items, String category) {
      if (items.isEmpty) return '  ❌ No $category available in wardrobe';
      return items.map((item) {
        final preferredMark = OccasionRulesService.isTypePreferred(
            item.clothingType, occasion)
            ? ' ⭐ PREFERRED FOR THIS OCCASION'
            : '';
        return '  - ✅ ${item.color} ${item.pattern} ${item.clothingType}'
            ' (ID: ${item.id}, Gender: ${item.gender ?? "Unisex"})$preferredMark';
      }).join('\n');
    }

    final styleHint = variationHint == 'alternative'
        ? 'Create a COMPLETELY DIFFERENT outfit. Use different colors and styles. '
        'Do NOT use the same items as the primary outfit.'
        : 'Create the primary outfit recommendation.';

    final genderHint = userGender != null && userGender != 'Other'
        ? 'CRITICAL: The user is ${userGender.toLowerCase()}. '
        'Only recommend ${userGender.toLowerCase()}\'s clothing items. '
        'Do NOT recommend opposite gender items.'
        : '';

    // Inject the central occasion rules into the prompt
    final occasionRules = OccasionRulesService.getOccasionRulesText(occasion);

    return '''
You are a professional fashion stylist. Create ONE complete outfit using ONLY items from the wardrobe below.

CONTEXT:
- User Gender: ${userGender ?? "Not specified"}
- Occasion: $occasion
- Location: $location
- Weather: $weather
- Time: $timeOfDay
- Preferences: ${description ?? 'Any style'}
- Note: $styleHint
$genderHint

$occasionRules

AVAILABLE ITEMS (use EXACT IDs):

TOPS:
${formatItems(tops, 'tops')}

BOTTOMS:
${formatItems(bottoms, 'bottoms')}

DRESSES:
${formatItems(dresses, 'dresses')}

FOOTWEAR:
${formatItems(footwear, 'footwear')}

ACCESSORIES (Optional):
${formatItems(accessories, 'accessories')}

REQUIREMENTS:
1. You MUST choose ONE of these combinations:
   - Option A: A top + a bottom + footwear
   - Option B: A dress + footwear
2. You MAY add up to 2 accessories (sunglasses, headwear, scarf-tie, belt) if they enhance the outfit
3. Use the exact IDs from the lists above — COPY them exactly
4. If a required category has NO items, use "missing" as the ID
5. Colors must complement each other (color theory)
6. Only one item should have a pattern (solid items for the rest)
7. Match belt color with footwear color if possible
8. Outfit MUST suit the occasion ($occasion) and weather ($weather)
9. CRITICAL: Respect the OCCASION RULES listed above — forbidden items must NEVER be selected
10. CRITICAL: Respect the user's gender — only use items marked with matching gender
11. Items marked ⭐ PREFERRED are the best choices for this occasion — prioritise them

CRITICAL OUTPUT:
- ALWAYS return complete, untruncated JSON
- Do NOT include markdown code blocks
- Dress can replace top+bottom combination

{
  "title": "Creative outfit name",
  "description": "Brief description why this works for the occasion",
  "top": {
    "id": "exact-item-id-or-missing",
    "name": "color pattern type"
  },
  "bottom": {
    "id": "exact-item-id-or-missing",
    "name": "color pattern type"
  },
  "dress": {
    "id": "exact-item-id-or-missing",
    "name": "color pattern type"
  },
  "footwear": {
    "id": "exact-item-id-or-missing",
    "name": "color pattern type"
  },
  "accessories": [
    {
      "id": "exact-item-id",
      "name": "color pattern type",
      "category": "sunglasses/headwear/scarf_tie/belt"
    }
  ]
}
''';
  }

  // ─── Response parser ──────────────────────────────────────────────────────

  @override
  OutfitRecommendation? parseResponse(
      String response,
      String source,
      Map<String, ClothingItem>? itemsMap, {
        String? variationHint,
        String? userGender,
      }) {
    String cleanResponse = response.trim();

    ClothingItem? findItem(String? id) {
      if (id == null || id == 'missing' || itemsMap == null) return null;
      return itemsMap[id];
    }

    try {
      final codeBlockRegex = RegExp(r'```(?:json)?\s*([\s\S]*?)\s*```');
      final match = codeBlockRegex.firstMatch(cleanResponse);
      if (match != null) {
        cleanResponse = match.group(1)!.trim();
        debugPrint('📦 Extracted JSON from code block');
      }

      cleanResponse =
          cleanResponse.replaceAll('```json', '').replaceAll('```', '').trim();

      final firstBrace = cleanResponse.indexOf('{');
      final lastBrace  = cleanResponse.lastIndexOf('}');

      if (firstBrace != -1 && lastBrace != -1 && lastBrace > firstBrace) {
        cleanResponse = cleanResponse.substring(firstBrace, lastBrace + 1);
      }

      debugPrint('📤 Parsing JSON: $cleanResponse');

      final Map<String, dynamic> json = jsonDecode(cleanResponse);

      final topItem      = findItem(json['top']?['id']);
      final bottomItem   = findItem(json['bottom']?['id']);
      final dressItem    = findItem(json['dress']?['id']);
      final footwearItem = findItem(json['footwear']?['id']);

      List<OutfitItem> accessoryItems = [];
      if (json['accessories'] != null) {
        for (var acc in json['accessories']) {
          final accItem = findItem(acc['id']);
          if (accItem != null) {
            accessoryItems.add(OutfitItem(
              id: accItem.id,
              name: '${accItem.color} ${accItem.pattern} ${accItem.clothingType}',
              category: acc['category'] ?? 'accessory',
              clothingItemId: accItem.id,
              imagePath: accItem.filePath,
              attributes: {
                'color': accItem.color,
                'pattern': accItem.pattern,
                'type': accItem.clothingType,
              },
            ));
          }
        }
      }

      final idSuffix  = variationHint == 'alternative' ? 'alt' : 'main';
      final timestamp = DateTime.now().millisecondsSinceEpoch;

      return OutfitRecommendation(
        id: 'gemini_${timestamp}_$idSuffix',
        title: json['title'] ?? 'Styled Outfit',
        description: json['description'] ?? 'AI-generated outfit',
        top: topItem != null
            ? OutfitItem.fromClothingItem(topItem)
            : OutfitItem(
          id: json['top']?['id'] ?? 'missing',
          name: json['top']?['name'] ?? 'Missing Top',
          category: 'top',
          clothingItemId: topItem?.id,
          imagePath: topItem?.filePath,
          attributes: {},
        ),
        bottom: bottomItem != null
            ? OutfitItem.fromClothingItem(bottomItem)
            : OutfitItem(
          id: json['bottom']?['id'] ?? 'missing',
          name: json['bottom']?['name'] ?? 'Missing Bottom',
          category: 'bottom',
          clothingItemId: bottomItem?.id,
          imagePath: bottomItem?.filePath,
          attributes: {},
        ),
        dress: dressItem != null
            ? OutfitItem.fromClothingItem(dressItem)
            : null,
        footwear: footwearItem != null
            ? OutfitItem.fromClothingItem(footwearItem)
            : OutfitItem(
          id: json['footwear']?['id'] ?? 'missing',
          name: json['footwear']?['name'] ?? 'Missing Footwear',
          category: 'footwear',
          clothingItemId: footwearItem?.id,
          imagePath: footwearItem?.filePath,
          attributes: {},
        ),
        accessories: accessoryItems,
        source: _workingModelName ?? source,
        confidence: 0.9,
        reasoning: {
          'colorHarmony':
          json['reasoning']?['colorHarmony'] ?? 'Colors work well together',
          'occasionMatch':
          json['reasoning']?['occasionMatch'] ?? 'Perfect for the occasion',
          'weatherSuitability':
          json['reasoning']?['weatherSuitability'] ?? 'Weather appropriate',
        },
      );
    } catch (e) {
      debugPrint('❌ Error parsing Gemini response: $e');
      debugPrint('Raw response: $response');
      return null;
    }
  }
}