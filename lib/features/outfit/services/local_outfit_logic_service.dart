// lib/features/outfit/services/local_outfit_logic_service.dart
import 'package:flutter/foundation.dart';
import '../../my_cupboard/models/clothing_item.dart';
import '../models/outfit_recommendation.dart';
import '../models/outfit_item.dart';
import 'occasion_rules_service.dart';

class LocalOutfitLogicService {
  final List<String> _neutralColors = ['Black', 'White', 'Gray', 'Beige', 'Navy Blue'];

  Future<List<OutfitRecommendation>> generateOutfitRecommendations({
    required String occasion,
    required String location,
    required String weather,
    required String timeOfDay,
    String? description,
    required List<ClothingItem> availableItems,
    String? userGender,
  }) async {
    debugPrint('🎨 Generating local outfit recommendations...');

    final List<OutfitRecommendation> recommendations = [];

    try {
      // Step 1: Filter by weather constraints
      final weatherFiltered = _filterByWeather(availableItems, weather);

      // Step 2: Filter by occasion constraints
      final occasionFiltered = _filterByOccasion(weatherFiltered, occasion);

      if (occasionFiltered.isEmpty) {
        debugPrint('⚠️ No items available after occasion + weather filtering');
        // Fallback: weather-only filtered so user still gets a result
        return _buildRecommendations(weatherFiltered, occasion, weather, location);
      }

      recommendations.addAll(
        _buildRecommendations(occasionFiltered, occasion, weather, location),
      );

      debugPrint('✅ Generated ${recommendations.length} local recommendations');
    } catch (e) {
      debugPrint('❌ Error generating local recommendations: $e');
    }

    return recommendations;
  }

  // ─── Build recommendations from a filtered item list ─────────────────────

  List<OutfitRecommendation> _buildRecommendations(
      List<ClothingItem> items,
      String occasion,
      String weather,
      String location,
      ) {
    final List<OutfitRecommendation> recommendations = [];

    final tops         = items.where((i) => _isTop(i.clothingType)).toList();
    final bottoms      = items.where((i) => _isBottom(i.clothingType)).toList();
    final dresses      = items.where((i) => _isDress(i.clothingType)).toList();
    final footwearList = items.where((i) => _isFootwear(i.clothingType)).toList();
    final accessories  = items.where((i) => _isAccessory(i.clothingType)).toList();

    debugPrint('📊 Local categories — Tops: ${tops.length}, Bottoms: ${bottoms.length}, '
        'Dresses: ${dresses.length}, Footwear: ${footwearList.length}, '
        'Accessories: ${accessories.length}');

    List<OutfitCombination> combinations = [];

    // Dress-based outfits
    for (var dress in dresses) {
      for (var shoe in footwearList) {
        final score = _calculateOutfitScore(
          top: null,
          bottom: null,
          dress: dress,
          footwear: shoe,
          occasion: occasion,
          weather: weather,
        );
        combinations.add(OutfitCombination(
          top: null,
          bottom: null,
          dress: dress,
          footwear: shoe,
          accessories: [],
          score: score,
        ));
      }
    }

    // Top + Bottom based outfits
    for (var top in tops) {
      for (var bottom in bottoms) {
        for (var shoe in footwearList) {
          final score = _calculateOutfitScore(
            top: top,
            bottom: bottom,
            dress: null,
            footwear: shoe,
            occasion: occasion,
            weather: weather,
          );
          combinations.add(OutfitCombination(
            top: top,
            bottom: bottom,
            dress: null,
            footwear: shoe,
            accessories: [],
            score: score,
          ));
        }
      }
    }

    // Sort by score descending, take top 3
    combinations.sort((a, b) => b.score.compareTo(a.score));
    final topCombinations = combinations.take(3).toList();

    for (int i = 0; i < topCombinations.length; i++) {
      final combo = topCombinations[i];
      recommendations.add(_createRecommendationFromCombination(
        combo,
        occasion,
        weather,
        i == 0 ? 'primary' : 'alternative',
      ));
    }

    return recommendations;
  }

  // ─── Weather filtering ────────────────────────────────────────────────────

  List<ClothingItem> _filterByWeather(List<ClothingItem> items, String weather) {
    return items.where((item) {
      final type = item.clothingType.toLowerCase();

      if (weather == 'Hot' || weather == 'Sunny') {
        if (type.contains('sweater') ||
            type.contains('outerwear') ||
            type.contains('jacket') ||
            type.contains('coat')) {
          return false;
        }
      }

      if (weather == 'Cold') {
        if (type.contains('tank top') ||
            type.contains('shorts') ||
            type.contains('sandal') ||
            type.contains('flip flop')) {
          return false;
        }
      }

      return true;
    }).toList();
  }

  // ─── Occasion filtering ───────────────────────────────────────────────────
  // Removes items whose clothing type or pattern is forbidden for the occasion.

  List<ClothingItem> _filterByOccasion(List<ClothingItem> items, String occasion) {
    return items.where((item) {
      if (OccasionRulesService.isTypeForbidden(item.clothingType, occasion)) {
        debugPrint('🚫 Removed "${item.clothingType}" — forbidden for $occasion');
        return false;
      }
      if (OccasionRulesService.isPatternForbidden(item.pattern, occasion)) {
        debugPrint('🚫 Removed "${item.pattern} ${item.clothingType}" — pattern forbidden for $occasion');
        return false;
      }
      return true;
    }).toList();
  }

  // ─── Score calculation ────────────────────────────────────────────────────

  double _calculateOutfitScore({
    ClothingItem? top,
    ClothingItem? bottom,
    ClothingItem? dress,
    required ClothingItem footwear,
    required String occasion,
    required String weather,
  }) {
    final items = [
      if (top != null) top,
      if (bottom != null) bottom,
      if (dress != null) dress,
      footwear,
    ];

    // Color harmony         — max 30 points
    final colorScore = _calculateColorHarmony(items) * 30;

    // Pattern clash         — max 10 points
    final patternScore = _calculatePatternScore(items) * 10;

    // Occasion suitability  — max 25 points
    final occasionScore = _calculateOccasionScore(items, occasion) * 25;

    // Weather suitability   — max 15 points
    final weatherScore = _calculateWeatherScore(items, weather) * 15;

    // Footwear compatibility — max 20 points (new)
    final footwearScore = _calculateFootwearCompatibilityScore(footwear, occasion) * 20;

    final total = colorScore + patternScore + occasionScore + weatherScore + footwearScore;

    debugPrint('👟 Footwear "${footwear.clothingType}" score for $occasion: '
        '${(footwearScore).toStringAsFixed(1)}/20 '
        '(tier: ${OccasionRulesService.getFootwearFormality(footwear.clothingType).name})');

    return total;
  }

  // ─── Footwear compatibility score (new) ──────────────────────────────────
  // Delegates to OccasionRulesService for the formality-vs-occasion matrix.

  double _calculateFootwearCompatibilityScore(
      ClothingItem footwear, String occasion) {
    return OccasionRulesService.getFootwearCompatibilityScore(
      footwear.clothingType,
      occasion,
    );
  }

  // ─── Color harmony ────────────────────────────────────────────────────────

  double _calculateColorHarmony(List<ClothingItem> items) {
    if (items.isEmpty) return 0.0;

    final colors = items.map((i) => i.color).toList();
    double harmonyScore = 0.0;

    final hasNeutral = colors.any((c) => _neutralColors.contains(c));
    if (hasNeutral) harmonyScore += 0.3;

    final uniqueColors = colors.toSet().length;
    if (uniqueColors <= 3) {
      harmonyScore += 0.2;
    } else if (uniqueColors > 4) {
      harmonyScore -= 0.2;
    }

    for (int i = 0; i < colors.length - 1; i++) {
      for (int j = i + 1; j < colors.length; j++) {
        if (_areComplementaryColors(colors[i], colors[j])) {
          harmonyScore += 0.1;
        }
      }
    }

    return harmonyScore.clamp(0.0, 1.0);
  }

  bool _areComplementaryColors(String color1, String color2) {
    const complementaryPairs = [
      ['Red', 'Green'],
      ['Blue', 'Orange'],
      ['Yellow', 'Purple'],
    ];
    for (var pair in complementaryPairs) {
      if ((color1 == pair[0] && color2 == pair[1]) ||
          (color1 == pair[1] && color2 == pair[0])) {
        return true;
      }
    }
    return false;
  }

  // ─── Pattern score ────────────────────────────────────────────────────────

  double _calculatePatternScore(List<ClothingItem> items) {
    final patterns = items.map((i) => i.pattern).toList();
    final patternedCount = patterns.where((p) => p != 'Solid').length;
    if (patternedCount == 0) return 1.0;
    if (patternedCount == 1) return 0.8;
    return 0.0; // Two or more patterned items — clash
  }

  // ─── Occasion score ───────────────────────────────────────────────────────

  double _calculateOccasionScore(List<ClothingItem> items, String occasion) {
    double score = 0.4; // base
    for (var item in items) {
      score += OccasionRulesService.getOccasionBonus(item.clothingType, occasion);
    }
    return score.clamp(0.0, 1.0);
  }

  // ─── Weather score ────────────────────────────────────────────────────────

  double _calculateWeatherScore(List<ClothingItem> items, String weather) {
    double score = 0.5;
    for (var item in items) {
      final type = item.clothingType.toLowerCase();
      if (weather == 'Hot' || weather == 'Sunny') {
        if (type.contains('shorts') || type.contains('tank top') || type.contains('t-shirt')) {
          score += 0.1;
        }
        if (type.contains('sweater') || type.contains('outerwear')) {
          score -= 0.2;
        }
      }
      if (weather == 'Cold') {
        if (type.contains('sweater') || type.contains('outerwear') || type.contains('jacket')) {
          score += 0.1;
        }
        if (type.contains('shorts') || type.contains('tank top')) {
          score -= 0.2;
        }
      }
    }
    return score.clamp(0.0, 1.0);
  }

  // ─── Recommendation builder ───────────────────────────────────────────────

  OutfitRecommendation _createRecommendationFromCombination(
      OutfitCombination combo,
      String occasion,
      String weather,
      String style,
      ) {
    final timestamp = DateTime.now().millisecondsSinceEpoch;

    return OutfitRecommendation(
      id: 'local_${style}_$timestamp',
      title: _getOutfitTitle(occasion, weather, style),
      description: _getOutfitDescription(combo, occasion, weather),
      top: combo.top != null
          ? OutfitItem.fromClothingItem(combo.top!)
          : OutfitItem(
        id: 'missing_top',
        name: 'Missing Top',
        category: 'top',
        clothingItemId: null,
        imagePath: null,
        attributes: {},
      ),
      bottom: combo.bottom != null
          ? OutfitItem.fromClothingItem(combo.bottom!)
          : OutfitItem(
        id: 'missing_bottom',
        name: 'Missing Bottom',
        category: 'bottom',
        clothingItemId: null,
        imagePath: null,
        attributes: {},
      ),
      dress:    combo.dress != null ? OutfitItem.fromClothingItem(combo.dress!) : null,
      footwear: OutfitItem.fromClothingItem(combo.footwear),
      accessories: [],
      source: 'Local Style',
      confidence: combo.score / 100,
      reasoning: {
        'colorHarmony':      _getColorHarmonyDescription(combo),
        'occasionMatch':     _getOccasionDescription(occasion),
        'weatherSuitability':_getWeatherDescription(weather),
        'footwearMatch':     _getFootwearDescription(combo.footwear, occasion),
      },
    );
  }

  String _getOutfitTitle(String occasion, String weather, String style) {
    const titles = {
      'Casual Day Out':   ['Weekend Casual',    'Everyday Comfort'],
      'Business Meeting': ['Professional Edge',  'Corporate Classic'],
      'Wedding Guest':    ['Elegant Attire',     'Celebration Style'],
      'Date Night':       ['Romantic Evening',   'Night Out'],
      'Beach Day':        ['Beach Ready',        'Coastal Vibes'],
      'Job Interview':    ['Interview Success',  'Professional Look'],
      'Birthday Party':   ['Party Perfect',      'Celebration Wear'],
      'Workout Session':  ['Active Comfort',     'Gym Ready'],
      'Family Gathering': ['Family Style',       'Casual Comfort'],
      'Formal Event':     ['Black Tie Ready',    'Formal Elegance'],
    };
    const defaultTitles = ['Smart Casual', 'Classic Style'];
    final occasionTitles = titles[occasion] ?? defaultTitles;
    return style == 'primary'
        ? occasionTitles[0]
        : occasionTitles[1 % occasionTitles.length];
  }

  String _getOutfitDescription(OutfitCombination combo, String occasion, String weather) {
    if (combo.dress != null) {
      return 'A stylish ${combo.dress!.color} ${combo.dress!.clothingType} '
          'paired with ${combo.footwear.color} ${combo.footwear.clothingType}. '
          'Perfect for $occasion in $weather weather.';
    } else if (combo.top != null && combo.bottom != null) {
      return 'A ${combo.top!.color} ${combo.top!.clothingType} paired with '
          '${combo.bottom!.color} ${combo.bottom!.clothingType} and '
          '${combo.footwear.color} ${combo.footwear.clothingType}. '
          'Great for $occasion in $weather weather.';
    }
    return 'A well-coordinated outfit for $occasion in $weather weather.';
  }

  String _getColorHarmonyDescription(OutfitCombination combo) =>
      'Colors are well-balanced and complement each other.';

  String _getOccasionDescription(String occasion) =>
      'Perfectly suited for $occasion.';

  String _getWeatherDescription(String weather) =>
      'Appropriate for $weather conditions.';

  String _getFootwearDescription(ClothingItem footwear, String occasion) {
    final score = OccasionRulesService.getFootwearCompatibilityScore(
        footwear.clothingType, occasion);
    if (score >= 0.8) return 'Footwear is an excellent match for $occasion.';
    if (score >= 0.5) return 'Footwear is acceptable for $occasion.';
    return 'Footwear is a compromise choice for $occasion.';
  }

  // ─── Category detection ───────────────────────────────────────────────────

  bool _isTop(String type) {
    final lower = type.toLowerCase();
    return lower.contains('shirt') || lower.contains('t-shirt') ||
        lower.contains('blouse') || lower.contains('sweater') ||
        lower.contains('hoodie') || lower.contains('jacket') ||
        lower.contains('top') || lower.contains('outerwear');
  }

  bool _isBottom(String type) {
    final lower = type.toLowerCase();
    return lower.contains('pant') || lower.contains('trouser') ||
        lower.contains('jean') || lower.contains('short') ||
        lower.contains('skirt');
  }

  bool _isDress(String type) => type.toLowerCase().contains('dress');

  bool _isFootwear(String type) {
    final lower = type.toLowerCase();
    return lower.contains('shoe') || lower.contains('sneaker') ||
        lower.contains('boot') || lower.contains('sandal') ||
        lower.contains('loafer') || lower.contains('footwear');
  }

  bool _isAccessory(String type) {
    final lower = type.toLowerCase();
    return lower.contains('sunglass') || lower.contains('headwear') ||
        lower.contains('scarf') || lower.contains('belt') ||
        lower.contains('tie') || lower.contains('bag');
  }
}

class OutfitCombination {
  final ClothingItem? top;
  final ClothingItem? bottom;
  final ClothingItem? dress;
  final ClothingItem footwear;
  final List<ClothingItem> accessories;
  final double score;

  OutfitCombination({
    this.top,
    this.bottom,
    this.dress,
    required this.footwear,
    required this.accessories,
    required this.score,
  });
}