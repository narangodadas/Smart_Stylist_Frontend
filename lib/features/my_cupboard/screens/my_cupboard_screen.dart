// features/my_cupboard/screens/my_cupboard_screen.dart
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/services/local_auth_service.dart';
import '../services/cupboard_service.dart';
import '../services/default_items_service.dart';
import 'category_items_screen.dart';
import 'item_details_screen.dart';

class MyCupboardScreen extends StatefulWidget {
  const MyCupboardScreen({super.key});

  @override
  State<MyCupboardScreen> createState() => _MyCupboardScreenState();
}

class _MyCupboardScreenState extends State<MyCupboardScreen>
    with SingleTickerProviderStateMixin {
  final picker = ImagePicker();
  final CupboardService _service = CupboardService();
  final DefaultItemsService _defaultItemsService = DefaultItemsService();

  bool isLoading = false;
  bool _isInitializing = true;
  bool _isLoadingDefaults = false;
  String? statusMessage;
  Map<String, dynamic>? lastPrediction;
  Map<String, int> _categoryCounts = {};

  late final AnimationController _fadeController;
  late final Animation<double> _fadeAnim;

  final List<Map<String, dynamic>> _defaultCategories = [
    {'category': 'tops', 'icon': Icons.checkroom_rounded, 'name': 'Tops', 'color': AppColors.primary},
    {'category': 'dresses', 'icon': Icons.woman_rounded, 'name': 'Dresses', 'color': const Color(0xFF8E5BB5)},
    {'category': 'footwear', 'icon': Icons.directions_walk_rounded, 'name': 'Footwear', 'color': const Color(0xFFC9A227)},
    {'category': 'pants', 'icon': Icons.accessibility_new_rounded, 'name': 'Pants', 'color': const Color(0xFF3D7AB5)},
    {'category': 'sunglasses', 'icon': Icons.wb_sunny_rounded, 'name': 'Sunglasses', 'color': const Color(0xFFFF6F61)},
    {'category': 'headwear', 'icon': Icons.face_rounded, 'name': 'Headwear', 'color': const Color(0xFF5BB8B4)},
    {'category': 'scarf_tie', 'icon': Icons.style_rounded, 'name': 'Scarf & Tie', 'color': const Color(0xFF7B9E87)},
    {'category': 'shorts', 'icon': Icons.weekend_rounded, 'name': 'Shorts', 'color': const Color(0xFF1F5956)},
    {'category': 'skirt', 'icon': Icons.air_rounded, 'name': 'Skirt', 'color': const Color(0xFFB5555B)},
    {'category': 'belt', 'icon': Icons.link_rounded, 'name': 'Belt', 'color': const Color(0xFF6B7280)},
    {'category': 'others', 'icon': Icons.category_rounded, 'name': 'Others', 'color': const Color(0xFF9CA3AF)},
  ];

  @override
  void initState() {
    super.initState();
    _fadeController = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 500));
    _fadeAnim =
        CurvedAnimation(parent: _fadeController, curve: Curves.easeOut);
    _initializeUserCupboard();
  }

  @override
  void dispose() {
    _fadeController.dispose();
    super.dispose();
  }

  Future<void> _initializeUserCupboard() async {
    final user = LocalAuthService().currentUser;
    if (user == null) {
      setState(() => _isInitializing = false);
      return;
    }
    setState(() {
      _isInitializing = true;
      statusMessage = 'Setting up your cupboard...';
    });
    try {
      await _service.initializeUserCategories(user.uid);
      setState(() {
        statusMessage = 'Loading default items...';
        _isLoadingDefaults = true;
      });
      await _defaultItemsService.loadDefaultItemsForUser(user.uid);
      await _loadCategoryCounts(user.uid);
      _fadeController.forward();
    } catch (e) {
      if (mounted) {
        setState(() => statusMessage = 'Error: $e');
        _showSnack('Error loading cupboard: $e', isError: true);
      }
    } finally {
      if (mounted) {
        setState(() {
          _isInitializing = false;
          _isLoadingDefaults = false;
          statusMessage = null;
        });
      }
    }
  }

  Future<void> _loadCategoryCounts(String userId) async {
    _categoryCounts.clear();
    final folderMap = {
      'tops': 'Tops', 'dresses': 'Dress', 'footwear': 'Footwear',
      'pants': 'Pants', 'sunglasses': 'Sunglasses', 'headwear': 'Headwear',
      'scarf_tie': 'Scarf-Tie', 'shorts': 'Shorts', 'skirt': 'Skirt',
      'belt': 'Belt', 'others': 'others',
    };
    for (var entry in folderMap.entries) {
      final count = await _service.getItemCount(userId, entry.value);
      _categoryCounts[entry.key] = count;
    }
    if (mounted) setState(() {});
  }

  Future<void> _forceReloadDefaults() async {
    final user = LocalAuthService().currentUser;
    if (user == null) return;
    setState(() { _isLoadingDefaults = true; statusMessage = 'Reloading default items...'; });
    try {
      await _defaultItemsService.forceReloadDefaultItems(user.uid);
      await _loadCategoryCounts(user.uid);
      _showSnack('Default items reloaded');
    } catch (e) {
      _showSnack('Error: $e', isError: true);
    } finally {
      setState(() { _isLoadingDefaults = false; statusMessage = null; });
    }
  }

  Future<void> _refreshCounts() async {
    final user = LocalAuthService().currentUser;
    if (user != null) await _loadCategoryCounts(user.uid);
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      final pickedFile = await picker.pickImage(
          source: source, maxWidth: 1024, maxHeight: 1024, imageQuality: 70);
      if (pickedFile == null) return;

      setState(() {
        isLoading = true;
        statusMessage = 'Processing image...';
        lastPrediction = null;
      });

      final file = File(pickedFile.path);
      final user = LocalAuthService().currentUser;
      if (user == null) {
        setState(() { isLoading = false; statusMessage = null; });
        _showSnack('Please login first', isError: true);
        return;
      }

      setState(() => statusMessage = 'Analyzing clothing type...');
      final result = await _service.classifyCloth(file);

      if (result == null) {
        setState(() { isLoading = false; statusMessage = null; });
        _showSnack('Could not classify this image. Please try another.', isError: true);
        return;
      }

      setState(() {
        lastPrediction = result;
        statusMessage = 'Detected: ${result['clothing_type']}';
      });

      final savedItem = await _service.saveClothToLocal(
        imageFile: file,
        userId: user.uid,
        clothingType: result['clothing_type'],
        color: result['color'],
        pattern: result['pattern'],
        rawClothingType: result['raw_clothing_type'],
      );

      if (savedItem != null) {
        await _loadCategoryCounts(user.uid);
        if (mounted) {
          setState(() { isLoading = false; statusMessage = null; });
          _showSnack('Item saved! Adding details...');
          final detailsResult = await Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => ItemDetailsScreen(userId: user.uid, item: savedItem),
            ),
          );
          if (detailsResult == true) {
            await _loadCategoryCounts(user.uid);
            if (mounted) setState(() {});
            _showSnack('Item details saved successfully!');
          }
        }
      } else {
        setState(() { isLoading = false; statusMessage = null; });
        _showSnack('Image classified but failed to save', isError: true);
      }
    } catch (e) {
      setState(() { isLoading = false; statusMessage = null; });
      _showSnack('Error: ${e.toString()}', isError: true);
    }
  }

  Future<void> _viewCategory(String folderName) async {
    final user = LocalAuthService().currentUser;
    if (user == null) return;
    final folderMap = {
      'tops': ('Tops', 'Tops'), 'dresses': ('Dress', 'Dresses'),
      'footwear': ('Footwear', 'Footwear'), 'pants': ('Pants', 'Pants'),
      'sunglasses': ('Sunglasses', 'Sunglasses'), 'headwear': ('Headwear', 'Headwear'),
      'scarf_tie': ('Scarf-Tie', 'Scarf & Tie'), 'shorts': ('Shorts', 'Shorts'),
      'skirt': ('Skirt', 'Skirt'), 'belt': ('Belt', 'Belt'),
    };
    final entry = folderMap[folderName] ?? ('others', 'Others');
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => CategoryItemsScreen(
          userId: user.uid,
          category: entry.$1,
          categoryName: entry.$2,
        ),
      ),
    );
    if (result == true) {
      await _loadCategoryCounts(user.uid);
      if (mounted) setState(() {});
    }
  }

  void _showSnack(String msg, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg),
      backgroundColor: isError ? AppColors.error : AppColors.primary,
      behavior: SnackBarBehavior.floating,
      margin: const EdgeInsets.all(12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ));
  }

  void _showAddOptions() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => Container(
        decoration: BoxDecoration(
          color: isDark ? AppColors.darkSurface : AppColors.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        ),
        padding: const EdgeInsets.fromLTRB(24, 12, 24, 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: isDark ? AppColors.darkBorder : AppColors.border,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'Add Garment',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Capture or select a photo of your clothing',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 24),
            _SheetOption(
              icon: Icons.camera_alt_rounded,
              label: 'Capture Garment',
              subtitle: 'Take a photo with your camera',
              isDark: isDark,
              onTap: () {
                Navigator.pop(context);
                _pickImage(ImageSource.camera);
              },
            ),
            const SizedBox(height: 12),
            _SheetOption(
              icon: Icons.photo_library_rounded,
              label: 'Select from Gallery',
              subtitle: 'Choose from your photo library',
              isDark: isDark,
              isSecondary: true,
              onTap: () {
                Navigator.pop(context);
                _pickImage(ImageSource.gallery);
              },
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = LocalAuthService().currentUser;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? AppColors.darkBackground : AppColors.background,
      appBar: AppBar(
        backgroundColor: isDark ? AppColors.darkBackground : AppColors.background,
        elevation: 0,
        leading: IconButton(
          icon: Container(
            width: 36,
            height: 36,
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
        ),
        title: Text(
          'My Wardrobe',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
            letterSpacing: -0.3,
          ),
        ),
        actions: [
          if (user != null)
            IconButton(
              icon: Icon(Icons.refresh_rounded,
                  color: AppColors.primary, size: 22),
              onPressed: _refreshCounts,
              tooltip: 'Refresh',
            ),
          if (user != null && kDebugMode)
            IconButton(
              icon: Icon(Icons.restore_rounded,
                  color: AppColors.textSecondary, size: 22),
              onPressed: _forceReloadDefaults,
            ),
        ],
      ),
      floatingActionButton: (user != null && !_isInitializing && !_isLoadingDefaults)
          ? FloatingActionButton.extended(
        onPressed: isLoading ? null : _showAddOptions,
        backgroundColor: AppColors.primary,
        icon: const Icon(Icons.add_rounded, color: Colors.white),
        label: const Text(
          'Add Item',
          style: TextStyle(
              color: Colors.white, fontWeight: FontWeight.w600),
        ),
        elevation: 0,
      )
          : null,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Column(
            children: [
              // ── Loading State ────────────────────────────────────────────
              if (_isInitializing || _isLoadingDefaults)
                Expanded(
                  child: Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: 72,
                          height: 72,
                          decoration: BoxDecoration(
                            gradient: AppColors.primaryGradient,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: const Icon(Icons.inventory_2_rounded,
                              color: Colors.white, size: 36),
                        ),
                        const SizedBox(height: 20),
                        const CircularProgressIndicator(
                          color: AppColors.primary,
                          strokeWidth: 2.5,
                        ),
                        const SizedBox(height: 12),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: Text(
                            statusMessage ?? 'Setting up your cupboard...',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: isDark
                                  ? AppColors.darkTextSecondary
                                  : AppColors.textSecondary,
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                )

              // ── No User ──────────────────────────────────────────────────
              else if (user == null)
                const Expanded(
                  child: Center(
                    child: Text('Please login to view your cupboard'),
                  ),
                )

              // ── Main Grid ────────────────────────────────────────────────
              else ...[
                  if (lastPrediction != null && !isLoading)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: _LastPredictionBanner(
                        prediction: lastPrediction!,
                        isDark: isDark,
                      ),
                    ),

                  if (isLoading)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: _LoadingStatusBanner(
                        message: statusMessage ?? 'Processing...',
                        isDark: isDark,
                      ),
                    ),

                  Expanded(
                    child: FadeTransition(
                      opacity: _fadeAnim,
                      child: RefreshIndicator(
                        onRefresh: _refreshCounts,
                        color: AppColors.primary,
                        child: GridView.builder(
                          padding: const EdgeInsets.only(top: 12, bottom: 100),
                          gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            crossAxisSpacing: 14,
                            mainAxisSpacing: 14,
                            childAspectRatio: 1.0, // Changed from 1.1 to 1.0 for better fit
                          ),
                          itemCount: _defaultCategories.length,
                          itemBuilder: (context, index) {
                            final cat = _defaultCategories[index];
                            final count =
                                _categoryCounts[cat['category']] ?? 0;
                            return _CategoryCard(
                              title: cat['name'],
                              icon: cat['icon'],
                              accentColor: cat['color'],
                              count: count,
                              isDark: isDark,
                              onTap: () => _viewCategory(cat['category']),
                            );
                          },
                        ),
                      ),
                    ),
                  ),
                ],
            ],
          ),
        ),
      ),
    );
  }
}

// ── Category Card ──────────────────────────────────────────────────────────────
class _CategoryCard extends StatefulWidget {
  final String title;
  final IconData icon;
  final Color accentColor;
  final int count;
  final VoidCallback onTap;
  final bool isDark;

  const _CategoryCard({
    required this.title,
    required this.icon,
    required this.accentColor,
    required this.count,
    required this.onTap,
    required this.isDark,
  });

  @override
  State<_CategoryCard> createState() => _CategoryCardState();
}

class _CategoryCardState extends State<_CategoryCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 100),
        reverseDuration: const Duration(milliseconds: 200));
    _scale = Tween<double>(begin: 1, end: 0.96)
        .animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => _ctrl.forward(),
      onTapUp: (_) {
        _ctrl.reverse();
        widget.onTap();
      },
      onTapCancel: () => _ctrl.reverse(),
      child: ScaleTransition(
        scale: _scale,
        child: Container(
          decoration: BoxDecoration(
            color: widget.isDark ? AppColors.darkSurface : AppColors.surface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: widget.isDark ? AppColors.darkBorder : AppColors.border,
              width: 1,
            ),
            boxShadow: widget.isDark ? [] : AppColors.subtleShadow,
          ),
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min, // Added to prevent overflow
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: widget.accentColor.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(widget.icon,
                        size: 22, color: widget.accentColor),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: widget.count > 0
                          ? widget.accentColor
                          : (widget.isDark
                          ? AppColors.darkBorder
                          : AppColors.border),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      '${widget.count}',
                      style: TextStyle(
                        color: widget.count > 0
                            ? Colors.white
                            : (widget.isDark
                            ? AppColors.darkTextSecondary
                            : AppColors.textHint),
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8), // Reduced from Spacer()
              Text(
                widget.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: widget.isDark
                      ? AppColors.darkTextPrimary
                      : AppColors.textPrimary,
                  letterSpacing: -0.1,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                widget.count == 0
                    ? 'No items'
                    : '${widget.count} item${widget.count == 1 ? '' : 's'}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11,
                  color: widget.isDark
                      ? AppColors.darkTextSecondary
                      : AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Bottom Sheet Option ────────────────────────────────────────────────────────
class _SheetOption extends StatelessWidget {
  final IconData icon;
  final String label;
  final String subtitle;
  final VoidCallback onTap;
  final bool isDark;
  final bool isSecondary;

  const _SheetOption({
    required this.icon,
    required this.label,
    required this.subtitle,
    required this.onTap,
    required this.isDark,
    this.isSecondary = false,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isSecondary
              ? Colors.transparent
              : AppColors.primary,
          borderRadius: BorderRadius.circular(16),
          border: isSecondary
              ? Border.all(
              color: isDark ? AppColors.darkBorder : AppColors.border,
              width: 1.5)
              : null,
          boxShadow: isSecondary ? [] : AppColors.buttonShadow,
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: isSecondary
                    ? AppColors.primarySurface
                    : Colors.white.withOpacity(0.2),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                icon,
                color: isSecondary ? AppColors.primary : Colors.white,
                size: 22,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: isSecondary
                          ? (isDark
                          ? AppColors.darkTextPrimary
                          : AppColors.textPrimary)
                          : Colors.white,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 12,
                      color: isSecondary
                          ? (isDark
                          ? AppColors.darkTextSecondary
                          : AppColors.textSecondary)
                          : Colors.white.withOpacity(0.8),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Last Prediction Banner ─────────────────────────────────────────────────────
class _LastPredictionBanner extends StatelessWidget {
  final Map<String, dynamic> prediction;
  final bool isDark;

  const _LastPredictionBanner(
      {required this.prediction, required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.primarySurface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
            color: AppColors.primary.withOpacity(0.3), width: 1),
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: AppColors.primary.withOpacity(0.15),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.check_rounded,
                color: AppColors.primary, size: 18),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '${prediction['color']} ${prediction['pattern']} – ${prediction['clothing_type']}',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                    color: AppColors.primaryDark,
                  ),
                ),
                if (prediction.containsKey('confidence'))
                  Text(
                    'Confidence: ${(prediction['confidence'] * 100).toStringAsFixed(1)}%',
                    style: const TextStyle(
                        fontSize: 11, color: AppColors.primary),
                  ),
              ],
            ),
          ),
          Container(
            padding:
            const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: AppColors.primary,
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Text(
              'NEW',
              style: TextStyle(
                  color: Colors.white,
                  fontSize: 10,
                  fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Loading Status Banner ──────────────────────────────────────────────────────
class _LoadingStatusBanner extends StatelessWidget {
  final String message;
  final bool isDark;

  const _LoadingStatusBanner({required this.message, required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.gold.withOpacity(0.1),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.gold.withOpacity(0.4)),
      ),
      child: Row(
        children: [
          const SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(
              color: AppColors.gold,
              strokeWidth: 2,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              message,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: AppColors.gold,
              ),
            ),
          ),
        ],
      ),
    );
  }
}