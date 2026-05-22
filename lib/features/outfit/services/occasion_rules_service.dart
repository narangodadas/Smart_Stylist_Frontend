// lib/features/outfit/services/occasion_rules_service.dart

/// Formality levels for occasions
enum FormalityLevel {
  veryFormal,  // Wedding, Funeral, Black Tie
  formal,      // Business Meeting, Job Interview, Formal Event
  smartCasual, // Date Night, Birthday Party, Family Gathering, Restaurant
  casual,      // Casual Day Out, Park, Family Home
  sporty,      // Workout Session, Beach Day
}

/// Formality tier for a specific footwear type.
/// Used to score how well a shoe matches the occasion formality.
enum FootwearFormality {
  formal,      // Oxford, Derby, Loafer, Heel, Dress shoe
  smartCasual, // Chelsea boot, Ankle boot, Monk strap, Boat shoe
  casual,      // Sneaker, Trainer, Canvas shoe
  sporty,      // Running shoe, Gym shoe, Sport sneaker
  beach,       // Sandal, Flip flop, Slide
}

/// Central rule set for what clothing types are allowed or preferred per occasion.
/// Both GeminiService and LocalOutfitLogicService reference this.
class OccasionRulesService {

  // ─── Formality level per occasion ────────────────────────────────────────

  static FormalityLevel getFormalityLevel(String occasion) {
    switch (occasion) {
      case 'Wedding Guest':
      case 'Formal Event':
        return FormalityLevel.veryFormal;

      case 'Business Meeting':
      case 'Job Interview':
        return FormalityLevel.formal;

      case 'Date Night':
      case 'Birthday Party':
      case 'Family Gathering':
        return FormalityLevel.smartCasual;

      case 'Casual Day Out':
        return FormalityLevel.casual;

      case 'Workout Session':
      case 'Beach Day':
        return FormalityLevel.sporty;

      default:
        return FormalityLevel.casual;
    }
  }

  // ─── Forbidden clothing types per occasion ────────────────────────────────
  // These should NEVER appear in outfits for these occasions.

  static List<String> getForbiddenTypes(String occasion) {
    switch (occasion) {

      case 'Wedding Guest':
      case 'Formal Event':
        return [
          'shorts',
          'tank top',
          't-shirt',
          'hoodie',
          'sneaker',
          'flip flop',
          'sandal',
          'gym',
          'sportswear',
          'sweatpant',
          'jogger',
        ];

      case 'Business Meeting':
      case 'Job Interview':
        return [
          'shorts',
          'tank top',
          'hoodie',
          'flip flop',
          'sneaker',
          'sweatpant',
          'jogger',
          'gym',
          'sportswear',
        ];

      case 'Workout Session':
        return [
          'suit',
          'dress shirt',
          'blazer',
          'formal',
          'heel',
          'leather shoe',
          'loafer',
          'dress',
          'skirt',
        ];

      case 'Beach Day':
        return [
          'suit',
          'blazer',
          'formal',
          'leather shoe',
          'boot',
          'sweater',
          'outerwear',
          'coat',
        ];

      default:
        return [];
    }
  }

  // ─── Preferred clothing types per occasion ───────────────────────────────
  // Items matching these get a scoring bonus in local logic.

  static List<String> getPreferredTypes(String occasion) {
    switch (occasion) {

      case 'Wedding Guest':
      case 'Formal Event':
        return [
          'suit',
          'dress',
          'blazer',
          'dress shirt',
          'formal shirt',
          'trousers',
          'dress pants',
          'heel',
          'loafer',
          'oxford',
          'derby',
          'formal shoe',
        ];

      case 'Business Meeting':
      case 'Job Interview':
        return [
          'suit',
          'blazer',
          'dress shirt',
          'shirt',
          'formal shirt',
          'trousers',
          'dress pants',
          'chinos',
          'loafer',
          'oxford',
          'derby',
          'formal shoe',
        ];

      case 'Date Night':
        return [
          'shirt',
          'blouse',
          'dress',
          'chinos',
          'trousers',
          'loafer',
          'heel',
          'boot',
          'sneaker',
        ];

      case 'Birthday Party':
      case 'Family Gathering':
        return [
          'shirt',
          'blouse',
          'dress',
          'chinos',
          'jeans',
          'sneaker',
          'loafer',
          'boot',
        ];

      case 'Casual Day Out':
        return [
          't-shirt',
          'shirt',
          'jeans',
          'chinos',
          'shorts',
          'sneaker',
          'boot',
          'sandal',
        ];

      case 'Workout Session':
        return [
          'tank top',
          't-shirt',
          'shorts',
          'jogger',
          'sweatpant',
          'sneaker',
          'gym',
          'sportswear',
        ];

      case 'Beach Day':
        return [
          'tank top',
          't-shirt',
          'shorts',
          'swimwear',
          'sandal',
          'flip flop',
          'sneaker',
        ];

      default:
        return [];
    }
  }

  // ─── Forbidden patterns per occasion ─────────────────────────────────────

  static List<String> getForbiddenPatterns(String occasion) {
    switch (occasion) {
      case 'Wedding Guest':
      case 'Formal Event':
        return ['graphics', 'spotted'];

      case 'Business Meeting':
      case 'Job Interview':
        return ['graphics', 'spotted', 'floral'];

      default:
        return [];
    }
  }

  // ─── Footwear formality tier ──────────────────────────────────────────────
  // Classifies a footwear clothing type into its formality tier.

  static FootwearFormality getFootwearFormality(String clothingType) {
    final lower = clothingType.toLowerCase();

    // Formal footwear
    if (lower.contains('oxford') ||
        lower.contains('derby') ||
        lower.contains('brogue') ||
        lower.contains('loafer') ||
        lower.contains('heel') ||
        lower.contains('pump') ||
        lower.contains('formal shoe') ||
        lower.contains('dress shoe')) {
      return FootwearFormality.formal;
    }

    // Smart-casual footwear
    // Note: 'boot' alone is smart-casual; 'cowboy boot' also falls here
    if (lower.contains('chelsea') ||
        lower.contains('ankle boot') ||
        lower.contains('monk') ||
        lower.contains('boat shoe') ||
        lower.contains('leather sneaker') ||
        lower.contains('boot')) {
      return FootwearFormality.smartCasual;
    }

    // Beach / open footwear
    if (lower.contains('sandal') ||
        lower.contains('flip flop') ||
        lower.contains('slide') ||
        lower.contains('slipper')) {
      return FootwearFormality.beach;
    }

    // Sporty footwear
    if (lower.contains('running') ||
        lower.contains('gym shoe') ||
        lower.contains('sport')) {
      return FootwearFormality.sporty;
    }

    // Generic sneaker / trainer = casual
    if (lower.contains('sneaker') ||
        lower.contains('trainer') ||
        lower.contains('canvas')) {
      return FootwearFormality.casual;
    }

    // Catch-all
    return FootwearFormality.casual;
  }

  // ─── Footwear compatibility score ─────────────────────────────────────────
  // Returns 0.0–1.0: how well the footwear matches the occasion formality.
  // Score of 0.0 = completely incompatible (e.g. flip flops at a wedding).
  // Score of 1.0 = perfect match.

  static double getFootwearCompatibilityScore(
      String footwearType, String occasion) {
    final tier = getFootwearFormality(footwearType);
    final formality = getFormalityLevel(occasion);

    switch (formality) {

      case FormalityLevel.veryFormal:
        switch (tier) {
          case FootwearFormality.formal:      return 1.0;
          case FootwearFormality.smartCasual: return 0.4; // boots: borderline
          case FootwearFormality.casual:      return 0.0; // sneakers: never
          case FootwearFormality.sporty:      return 0.0;
          case FootwearFormality.beach:       return 0.0;
        }

      case FormalityLevel.formal:
        switch (tier) {
          case FootwearFormality.formal:      return 1.0;
          case FootwearFormality.smartCasual: return 0.6; // smart boots OK
          case FootwearFormality.casual:      return 0.1; // strong penalty
          case FootwearFormality.sporty:      return 0.0;
          case FootwearFormality.beach:       return 0.0;
        }

      case FormalityLevel.smartCasual:
        switch (tier) {
          case FootwearFormality.formal:      return 0.8; // slightly overdressed
          case FootwearFormality.smartCasual: return 1.0;
          case FootwearFormality.casual:      return 0.7; // clean sneakers work
          case FootwearFormality.sporty:      return 0.3;
          case FootwearFormality.beach:       return 0.2;
        }

      case FormalityLevel.casual:
        switch (tier) {
          case FootwearFormality.formal:      return 0.5; // overdressed
          case FootwearFormality.smartCasual: return 0.9;
          case FootwearFormality.casual:      return 1.0;
          case FootwearFormality.sporty:      return 0.8;
          case FootwearFormality.beach:       return 0.7;
        }

      case FormalityLevel.sporty:
        switch (tier) {
          case FootwearFormality.formal:      return 0.0;
          case FootwearFormality.smartCasual: return 0.4;
          case FootwearFormality.casual:      return 0.7;
          case FootwearFormality.sporty:      return 1.0;
          case FootwearFormality.beach:       return 0.8;
        }
    }
  }

  // ─── Occasion description for prompts ────────────────────────────────────

  static String getOccasionRulesText(String occasion) {
    final forbidden = getForbiddenTypes(occasion);
    final preferred = getPreferredTypes(occasion);
    final forbiddenPatterns = getForbiddenPatterns(occasion);
    final formality = getFormalityLevel(occasion);

    final formalityText = {
      FormalityLevel.veryFormal: 'VERY FORMAL — dress to impress, no casual wear whatsoever',
      FormalityLevel.formal:     'FORMAL — professional, polished, business-appropriate',
      FormalityLevel.smartCasual:'SMART CASUAL — neat and stylish but not overly formal',
      FormalityLevel.casual:     'CASUAL — relaxed and comfortable',
      FormalityLevel.sporty:     'SPORTY/ACTIVE — functional, comfortable activewear',
    }[formality] ?? 'CASUAL';

    // Footwear guidance injected into the Gemini prompt
    final footwearGuidance = {
      FormalityLevel.veryFormal:
      'FOOTWEAR RULE: Oxford, Derby, Loafer, Heel, or Dress shoe ONLY. '
          'Sneakers, sandals, flip flops, and sport shoes are STRICTLY forbidden.',
      FormalityLevel.formal:
      'FOOTWEAR RULE: Formal shoes (Oxford, Loafer, Derby, Heel) strongly preferred. '
          'Smart boots (Chelsea, Ankle boot) are acceptable. '
          'Sneakers, sandals, and flip flops are NOT acceptable.',
      FormalityLevel.smartCasual:
      'FOOTWEAR RULE: Loafers, boots, heels, or clean leather sneakers work well. '
          'Avoid running shoes, gym shoes, flip flops, and slides.',
      FormalityLevel.casual:
      'FOOTWEAR RULE: Sneakers, boots, loafers, and sandals all work well. '
          'Avoid overly formal dress shoes.',
      FormalityLevel.sporty:
      'FOOTWEAR RULE: Sneakers, running shoes, or gym shoes ONLY. '
          'Formal shoes, heels, and loafers are NOT appropriate.',
    }[formality] ?? '';

    final buffer = StringBuffer();
    buffer.writeln('OCCASION RULES for "$occasion":');
    buffer.writeln('- Formality: $formalityText');

    if (forbidden.isNotEmpty) {
      buffer.writeln('- STRICTLY FORBIDDEN clothing types: ${forbidden.join(', ')}');
      buffer.writeln('  (DO NOT select any item whose type contains these words)');
    }

    if (forbiddenPatterns.isNotEmpty) {
      buffer.writeln('- FORBIDDEN patterns: ${forbiddenPatterns.join(', ')}');
    }

    if (preferred.isNotEmpty) {
      buffer.writeln('- PREFERRED clothing types: ${preferred.join(', ')}');
      buffer.writeln('  (Prioritise items whose type contains these words)');
    }

    buffer.writeln('- $footwearGuidance');

    return buffer.toString();
  }

  // ─── Helpers ──────────────────────────────────────────────────────────────

  static bool isTypeForbidden(String clothingType, String occasion) {
    final lower = clothingType.toLowerCase();
    return getForbiddenTypes(occasion).any((f) => lower.contains(f));
  }

  static bool isPatternForbidden(String pattern, String occasion) {
    final lower = pattern.toLowerCase();
    return getForbiddenPatterns(occasion).any((f) => lower.contains(f));
  }

  static bool isTypePreferred(String clothingType, String occasion) {
    final lower = clothingType.toLowerCase();
    return getPreferredTypes(occasion).any((p) => lower.contains(p));
  }

  static double getOccasionBonus(String clothingType, String occasion) {
    if (isTypePreferred(clothingType, occasion)) return 0.15;
    return 0.0;
  }
}