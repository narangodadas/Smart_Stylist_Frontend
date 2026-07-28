// features/outfit/screens/generate_outfit.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/widgets/custom_button.dart';
import '../../../core/widgets/app_snackbar.dart';
import '../../../core/services/local_auth_service.dart';
import '../../my_cupboard/services/cupboard_service.dart';
import '../../my_cupboard/models/clothing_item.dart';
import '../../profile/services/profile_service.dart';
import '../../profile/models/profile_model.dart';
import '../services/outfit_generation_service.dart';
import '../models/outfit_recommendation.dart';
import 'widgets/outfit_card.dart';
import 'widgets/loading_animation.dart';

class GenerateOutfitScreen extends StatefulWidget {
  final bool showBackButton;
  final int refreshToken;

  const GenerateOutfitScreen({
    super.key,
    this.showBackButton = true,
    this.refreshToken = 0,
  });

  @override
  State<GenerateOutfitScreen> createState() => _GenerateOutfitScreenState();
}

class _GenerateOutfitScreenState extends State<GenerateOutfitScreen>
    with SingleTickerProviderStateMixin {
  final CupboardService _cupboardService = CupboardService();
  final OutfitGenerationService _outfitService = OutfitGenerationService();
  final ProfileService _profileService = ProfileService();

  String? selectedOccasion;
  String? selectedPlace;
  String? selectedWeather;
  String? selectedTime;
  final TextEditingController descriptionController = TextEditingController();

  bool _isGenerating = false;
  List<OutfitRecommendation> _recommendations = [];
  String? _userId;
  ProfileModel? _userProfile;

  late final AnimationController _fadeController;
  late final Animation<double> _fadeAnim;

  final List<String> occasions = [
    'Casual Day Out', 'Business Meeting', 'Wedding Guest', 'Date Night',
    'Beach Day', 'Job Interview', 'Birthday Party', 'Workout Session',
    'Family Gathering', 'Formal Event',
  ];
  final List<String> places = [
    'Indoor', 'Outdoor', 'Office', 'Restaurant', 'Beach', 'Park', 'Club', 'Home',
  ];
  final List<String> weatherConditions = [
    'Sunny', 'Cloudy', 'Rainy', 'Cold', 'Hot', 'Windy', 'Humid',
  ];
  final List<String> timesOfDay = [
    'Morning (6AM - 12PM)', 'Afternoon (12PM - 5PM)',
    'Evening (5PM - 8PM)', 'Night (8PM - 6AM)',
  ];

  @override
  void initState() {
    super.initState();
    _fadeController = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 600));
    _fadeAnim = CurvedAnimation(parent: _fadeController, curve: Curves.easeOut);
    _fadeController.forward();
    _loadUserData();
  }

  @override
  void dispose() {
    descriptionController.dispose();
    _fadeController.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(GenerateOutfitScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.refreshToken != oldWidget.refreshToken) {
      _loadUserData();
    }
  }

  Future<void> _loadUserData() async {
    final user = LocalAuthService().currentUser;
    if (user != null) {
      setState(() => _userId = user.uid);
      try {
        final profile = await _profileService.getCurrentUserProfile();
        if (profile != null && mounted) setState(() => _userProfile = profile);
      } catch (_) {}
    }
  }

  Future<void> _generateOutfits() async {
    if (selectedOccasion == null || selectedPlace == null ||
        selectedWeather == null || selectedTime == null) {
      _showSnack('Please fill in all required fields', isError: true);
      return;
    }
    if (_userId == null) {
      _showSnack('Please login first', isError: true);
      return;
    }

    setState(() { _isGenerating = true; _recommendations.clear(); });

    try {
      final allItems = await _fetchAllUserItems(_userId!);
      final filteredItems = _filterItemsByGender(allItems, _userProfile?.gender);

      if (filteredItems.isEmpty) {
        _showSnack(
            'Your cupboard has no matching items. Add some first!',
            isError: true);
        setState(() => _isGenerating = false);
        return;
      }

      final recommendations = await _outfitService.generateRecommendations(
        occasion: selectedOccasion!,
        location: selectedPlace!,
        weather: selectedWeather!,
        timeOfDay: selectedTime!,
        description: descriptionController.text.isNotEmpty
            ? descriptionController.text
            : null,
        availableItems: filteredItems,
        userGender: _userProfile?.gender,
      );

      if (mounted) {
        setState(() {
          _recommendations = recommendations;
          _isGenerating = false;
        });
        if (recommendations.isEmpty) {
          _showSnack('Could not generate outfits. Please try again.', isError: true);
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isGenerating = false);
        _showSnack('Error: ${e.toString()}', isError: true);
      }
    }
  }

  List<ClothingItem> _filterItemsByGender(List<ClothingItem> items, String? userGender) {
    if (userGender == null || userGender == 'Other') return items;
    return items.where((item) {
      final ig = item.gender;
      if (ig == null || ig.isEmpty) return true;
      return ig.toLowerCase() == userGender.toLowerCase();
    }).toList();
  }

  // ──────────────────────────────────────────────────────────────
  // OPTIMIZED: Parallel fetching of all categories (was sequential)
  // Logic is 100% identical – same items, same per-category error handling.
  // This removes the biggest in-app delay before Gemini calls start.
  // ──────────────────────────────────────────────────────────────
  Future<List<ClothingItem>> _fetchAllUserItems(String userId) async {
    final categories = [
      'Dress', 'Outerwear', 'Shirt', 'Suit', 'Sweater', 'Tank top', 'T-shirt',
      'Footwear', 'Pants', 'Sunglasses', 'Headwear', 'Scarf-Tie', 'Shorts',
      'Skirt', 'Belt', 'others',
    ];

    final itemFutures = categories.map((cat) async {
      try {
        return await _cupboardService.getItems(userId, cat);
      } catch (_) {
        return <ClothingItem>[];
      }
    }).toList();

    final allLists = await Future.wait(itemFutures);
    return allLists.expand((list) => list).toList();
  }

  void _showSnack(String msg, {bool isError = false}) {
    AppSnackbar.show(context, msg, isError: isError);
  }

  /// Tries multiple launch strategies in order of preference.
  /// Strategy 1: externalApplication (opens in default browser app)
  /// Strategy 2: inAppBrowserView (in-app browser, good fallback)
  /// Strategy 3: platformDefault (system decides)
  Future<void> _launchShoppingSite() async {
    final gender = _userProfile?.gender?.toLowerCase() ?? '';

    final String urlString;
    final String siteName;
    if (gender == 'female') {
      urlString = 'https://mimosaforever.com';
      siteName = 'Mimosa Forever';
    } else {
      urlString = 'https://signature.lk';
      siteName = 'Signature';
    }

    final Uri uri = Uri.parse(urlString);
    debugPrint('🛒 Attempting to open: $urlString');

    // Strategy 1: External browser
    try {
      final launched = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
      if (launched) {
        debugPrint('✅ Opened with externalApplication');
        return;
      }
      debugPrint('⚠️ externalApplication returned false, trying next...');
    } catch (e) {
      debugPrint('⚠️ externalApplication failed: $e');
    }

    // Strategy 2: In-app browser view (WebView inside app)
    try {
      final launched = await launchUrl(
        uri,
        mode: LaunchMode.inAppBrowserView,
        browserConfiguration: const BrowserConfiguration(showTitle: true),
      );
      if (launched) {
        debugPrint('✅ Opened with inAppBrowserView');
        return;
      }
      debugPrint('⚠️ inAppBrowserView returned false, trying next...');
    } catch (e) {
      debugPrint('⚠️ inAppBrowserView failed: $e');
    }

    // Strategy 3: Platform default (last resort)
    try {
      final launched = await launchUrl(
        uri,
        mode: LaunchMode.platformDefault,
      );
      if (launched) {
        debugPrint('✅ Opened with platformDefault');
        return;
      }
      debugPrint('❌ platformDefault also returned false');
    } catch (e) {
      debugPrint('❌ platformDefault failed: $e');
    }

    // All strategies failed — show a dialog with the URL so user can copy it
    if (mounted) {
      _showUrlFallbackDialog(urlString, siteName);
    }
  }

  /// Shown when no browser can be launched — lets the user copy the URL manually.
  void _showUrlFallbackDialog(String url, String siteName) {
    showDialog(
      context: context,
      builder: (ctx) {
        final isDark = Theme.of(ctx).brightness == Brightness.dark;
        return AlertDialog(
          backgroundColor: isDark ? AppColors.darkSurface : AppColors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: Row(
            children: [
              const Icon(Icons.shopping_bag_outlined,
                  color: AppColors.primary, size: 22),
              const SizedBox(width: 8),
              Text(
                'Open $siteName',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                ),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Could not open the browser automatically. Copy the link below and paste it in your browser:',
                style: TextStyle(
                  fontSize: 13,
                  color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: AppColors.primarySurface,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppColors.primary.withOpacity(0.3)),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        url,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.primary,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(
                'Cancel',
                style: TextStyle(
                  color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                ),
              ),
            ),
            ElevatedButton.icon(
              onPressed: () {
                // Copy URL to clipboard
                _copyToClipboard(url);
                Navigator.pop(ctx);
              },
              icon: const Icon(Icons.copy_rounded, size: 16),
              label: const Text('Copy Link'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  void _copyToClipboard(String text) {
    // Import 'package:flutter/services.dart' for Clipboard
    // This is a graceful no-op if import is missing; add it if needed.
    try {
      // ignore: deprecated_member_use
      Clipboard.setData(ClipboardData(text: text));
      _showSnack('Link copied to clipboard!');
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? AppColors.darkBackground : AppColors.background,
      appBar: AppBar(
        backgroundColor: isDark ? AppColors.darkBackground : AppColors.background,
        elevation: 0,
        leading: widget.showBackButton
            ? IconButton(
          icon: Container(
            width: 36, height: 36,
            decoration: BoxDecoration(
              color: isDark ? AppColors.darkSurfaceVariant : AppColors.surfaceVariant,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(Icons.arrow_back_rounded,
                color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                size: 18),
          ),
          onPressed: () => Navigator.pop(context),
          style: IconButton.styleFrom(padding: EdgeInsets.zero),
        )
            : null,
        title: Text(
          'Generate Outfit',
          style: TextStyle(
            fontSize: 20, fontWeight: FontWeight.w700,
            color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
            letterSpacing: -0.3,
          ),
        ),
      ),
      body: SafeArea(
        child: _isGenerating
            ? const Center(child: OutfitLoadingAnimation())
            : _recommendations.isEmpty
            ? _buildInputForm(isDark)
            : _buildResultsView(isDark),
      ),
    );
  }

  Widget _buildInputForm(bool isDark) {
    return FadeTransition(
      opacity: _fadeAnim,
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 8),

            // ── Header ─────────────────────────────────────────────────
            Text(
              'Tell us about\nyour occasion',
              style: TextStyle(
                fontSize: 26, fontWeight: FontWeight.w800,
                color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                letterSpacing: -0.5, height: 1.2,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              _userProfile?.gender != null
                  ? "AI will create the perfect ${_userProfile!.gender.toLowerCase()} outfit from your wardrobe"
                  : "AI will create the perfect outfit from your wardrobe",
              style: TextStyle(
                fontSize: 14,
                color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 28),

            // ── Form Card ──────────────────────────────────────────────
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: isDark ? AppColors.darkSurface : AppColors.surface,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                  color: isDark ? AppColors.darkBorder : AppColors.border,
                  width: 1,
                ),
                boxShadow: isDark ? [] : AppColors.cardShadow,
              ),
              child: Column(
                children: [
                  _OutfitDropdown(
                    label: 'Occasion',
                    icon: Icons.event_rounded,
                    value: selectedOccasion,
                    hint: 'Select occasion',
                    items: occasions,
                    isDark: isDark,
                    onChanged: _isGenerating ? null : (v) => setState(() => selectedOccasion = v),
                  ),
                  const SizedBox(height: 16),
                  _OutfitDropdown(
                    label: 'Location',
                    icon: Icons.place_rounded,
                    value: selectedPlace,
                    hint: 'Select location',
                    items: places,
                    isDark: isDark,
                    onChanged: _isGenerating ? null : (v) => setState(() => selectedPlace = v),
                  ),
                  const SizedBox(height: 16),
                  _OutfitDropdown(
                    label: 'Weather',
                    icon: Icons.wb_sunny_rounded,
                    value: selectedWeather,
                    hint: 'Select weather',
                    items: weatherConditions,
                    isDark: isDark,
                    onChanged: _isGenerating ? null : (v) => setState(() => selectedWeather = v),
                  ),
                  const SizedBox(height: 16),
                  _OutfitDropdown(
                    label: 'Time of Day',
                    icon: Icons.access_time_rounded,
                    value: selectedTime,
                    hint: 'Select time',
                    items: timesOfDay,
                    isDark: isDark,
                    onChanged: _isGenerating ? null : (v) => setState(() => selectedTime = v),
                  ),
                  const SizedBox(height: 16),

                  // Notes field
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.notes_rounded,
                              size: 16, color: AppColors.primary),
                          const SizedBox(width: 8),
                          Text(
                            'Additional Notes (Optional)',
                            style: TextStyle(
                              fontSize: 13, fontWeight: FontWeight.w600,
                              color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Container(
                        decoration: BoxDecoration(
                          color: isDark ? AppColors.darkSurfaceVariant : AppColors.surfaceVariant,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: isDark ? AppColors.darkBorder : AppColors.border,
                            width: 1.5,
                          ),
                        ),
                        child: TextField(
                          controller: descriptionController,
                          maxLines: 3,
                          style: TextStyle(
                            fontSize: 14,
                            color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                          ),
                          decoration: InputDecoration(
                            hintText: 'e.g., prefer blue tones, something colorful...',
                            hintStyle: TextStyle(
                              fontSize: 13,
                              color: isDark ? AppColors.darkTextSecondary : AppColors.textHint,
                            ),
                            border: InputBorder.none,
                            contentPadding: const EdgeInsets.all(16),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),

            // ── Generate Button ────────────────────────────────────────
            CustomButton(
              text: 'Generate Outfit',
              onPressed: _isGenerating ? null : _generateOutfits,
              trailingIcon: const Icon(Icons.auto_awesome_rounded),
            ),

            const SizedBox(height: 16),

            // ── Info Banner ────────────────────────────────────────────
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.primarySurface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                    color: AppColors.primary.withOpacity(0.2)),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.info_outline_rounded,
                      color: AppColors.primary, size: 18),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: const [
                        Text(
                          'How it works',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: AppColors.primaryDark,
                            fontSize: 13,
                          ),
                        ),
                        SizedBox(height: 4),
                        Text(
                          'Two AI models (Gemini & Local Style) each suggest an outfit based on your inputs and wardrobe, filtered by your gender preference.',
                          style: TextStyle(
                            fontSize: 12, height: 1.5,
                            color: AppColors.primary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            SizedBox(height: widget.showBackButton ? 40 : 120),
          ],
        ),
      ),
    );
  }

  Widget _buildResultsView(bool isDark) {
    final gender = _userProfile?.gender?.toLowerCase() ?? '';
    final shoppingSiteName = gender == 'female' ? 'Mimosa Forever' : 'Signature';

    return Column(
      children: [
        // Results header
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          decoration: BoxDecoration(
            color: isDark ? AppColors.darkSurface : AppColors.surface,
            border: Border(
              bottom: BorderSide(
                color: isDark ? AppColors.darkBorder : AppColors.border,
                width: 1,
              ),
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Your AI Styled Outfits',
                      style: TextStyle(
                        fontSize: 18, fontWeight: FontWeight.w700,
                        color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                      ),
                    ),
                    Text(
                      '${_recommendations.length} outfit${_recommendations.length == 1 ? '' : 's'} generated',
                      style: TextStyle(
                        fontSize: 12,
                        color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              GestureDetector(
                onTap: () => setState(() => _recommendations.clear()),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(
                    color: AppColors.primarySurface,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                        color: AppColors.primary.withOpacity(0.3)),
                  ),
                  child: Row(
                    children: const [
                      Icon(Icons.refresh_rounded, size: 16, color: AppColors.primary),
                      SizedBox(width: 4),
                      Text(
                        'Retry',
                        style: TextStyle(
                          fontSize: 13, fontWeight: FontWeight.w600,
                          color: AppColors.primary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),

        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: _recommendations.length,
            itemBuilder: (_, index) => OutfitCard(
              outfit: _recommendations[index],
              isPrimary: index == 0,
            ),
          ),
        ),

        // Shopping Button at bottom
        Container(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          decoration: BoxDecoration(
            color: isDark ? AppColors.darkSurface : AppColors.surface,
            border: Border(
              top: BorderSide(
                color: isDark ? AppColors.darkBorder : AppColors.border,
                width: 1,
              ),
            ),
          ),
          child: Column(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: AppColors.primary.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.shopping_bag_outlined,
                      size: 14,
                      color: AppColors.primary,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'Complete Your Look',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: AppColors.primary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'Missing some items from these outfits?',
                style: TextStyle(
                  fontSize: 13,
                  color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 12),
              GestureDetector(
                onTap: _launchShoppingSite,
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  decoration: BoxDecoration(
                    gradient: AppColors.primaryGradient,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: AppColors.buttonShadow,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(
                        Icons.shopping_cart_rounded,
                        color: Colors.white,
                        size: 18,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Shop at $shoppingSiteName',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.3,
                        ),
                      ),
                      const SizedBox(width: 8),
                      const Icon(
                        Icons.arrow_forward_rounded,
                        color: Colors.white,
                        size: 16,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// ── Outfit Dropdown ────────────────────────────────────────────────────────────
class _OutfitDropdown extends StatelessWidget {
  final String label;
  final IconData icon;
  final String? value;
  final String hint;
  final List<String> items;
  final ValueChanged<String?>? onChanged;
  final bool isDark;

  const _OutfitDropdown({
    required this.label,
    required this.icon,
    required this.value,
    required this.hint,
    required this.items,
    required this.onChanged,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 15, color: AppColors.primary),
            const SizedBox(width: 7),
            Text(
              label,
              style: TextStyle(
                fontSize: 13, fontWeight: FontWeight.w600,
                color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
              ),
            ),
          ],
        ),
        const SizedBox(height: 7),
        Container(
          decoration: BoxDecoration(
            color: isDark ? AppColors.darkSurfaceVariant : AppColors.surfaceVariant,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: isDark ? AppColors.darkBorder : AppColors.border,
              width: 1.5,
            ),
          ),
          child: DropdownButtonFormField<String>(
            value: value,
            hint: Text(hint,
                style: TextStyle(
                  fontSize: 14,
                  color: isDark ? AppColors.darkTextSecondary : AppColors.textHint,
                )),
            isExpanded: true,
            style: TextStyle(
              fontSize: 14, fontWeight: FontWeight.w500,
              color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
            ),
            dropdownColor: isDark ? AppColors.darkSurface : AppColors.surface,
            decoration: const InputDecoration(
              border: InputBorder.none,
              contentPadding:
              EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            ),
            items: items
                .map((item) => DropdownMenuItem(value: item, child: Text(item)))
                .toList(),
            onChanged: onChanged,
          ),
        ),
      ],
    );
  }
}