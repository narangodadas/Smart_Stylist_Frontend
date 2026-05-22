// features/my_cupboard/screens/item_details_screen.dart
import 'package:flutter/material.dart';
import '../services/cupboard_service.dart';
import '../models/clothing_item.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/widgets/app_dialog.dart';

class ItemDetailsScreen extends StatefulWidget {
  final String userId;
  final ClothingItem item;

  const ItemDetailsScreen({super.key, required this.userId, required this.item});

  @override
  State<ItemDetailsScreen> createState() => _ItemDetailsScreenState();
}

class _ItemDetailsScreenState extends State<ItemDetailsScreen> {
  final CupboardService _service = CupboardService();
  late ClothingItem _currentItem;
  late TextEditingController _temperatureController;
  late TextEditingController _descriptionController;

  String? _selectedWeather;
  String? _selectedGender;
  String? _selectedClothingType;
  String? _selectedColor;
  String? _selectedPattern;
  bool _isSaving = false;

  static const Map<String, String> _categoryGenderMap = {
    'Tops': 'Male',
    'Dress': 'Female',
    'Footwear': 'Male',
    'Pants': 'Male',
    'Sunglasses': 'Male',
    'Headwear': 'Male',
    'Scarf-Tie': 'Female',
    'Shorts': 'Male',
    'Skirt': 'Female',
    'Belt': 'Male',
  };

  @override
  void initState() {
    super.initState();
    _currentItem = widget.item;
    _temperatureController = TextEditingController(text: _currentItem.temperature);
    _descriptionController = TextEditingController(text: _currentItem.description);
    _selectedWeather = _currentItem.weather;
    _selectedClothingType = _currentItem.clothingType;
    _selectedColor = _currentItem.color;
    _selectedPattern = _currentItem.pattern;
    // Set gender based on category mapping if available, otherwise fallback to item gender or 'Male'
    final mappedGender = _categoryGenderMap[_currentItem.clothingType];
    _selectedGender = mappedGender ?? _currentItem.gender ?? 'Male';
  }

  @override
  void dispose() {
    _temperatureController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _saveChanges() async {
    setState(() => _isSaving = true);
    try {
      final updatedItem = _currentItem.copyWith(
        clothingType: _selectedClothingType,
        color: _selectedColor,
        pattern: _selectedPattern,
        temperature: _temperatureController.text.isEmpty ? null : _temperatureController.text,
        weather: _selectedWeather,
        gender: _selectedGender,
        description: _descriptionController.text.isEmpty ? null : _descriptionController.text,
      );
      await _service.updateItem(userId: widget.userId, item: updatedItem);
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        await AppDialog.show(context,
            message: 'Error saving changes: $e', isError: true);
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _deleteItem() async {
    final confirmed = await showGeneralDialog<bool>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Dismiss',
      barrierColor: Colors.black54,
      transitionDuration: const Duration(milliseconds: 250),
      pageBuilder: (_, __, ___) => AppDialog(
        message: 'This action cannot be undone.',
        isError: true,
        title: 'Delete this item?',
        confirmLabel: 'Delete',
      ),
      transitionBuilder: (_, anim, __, child) => ScaleTransition(
        scale: CurvedAnimation(parent: anim, curve: Curves.easeOutBack),
        child: FadeTransition(opacity: anim, child: child),
      ),
    );

    if (confirmed == true || confirmed == null) {
      // AppDialog always pops true on confirm
      setState(() => _isSaving = true);
      try {
        await _service.deleteItem(
          userId: widget.userId,
          category: _currentItem.clothingType.toLowerCase(),
          itemId: _currentItem.id,
        );
        if (mounted) Navigator.pop(context, true);
      } catch (e) {
        if (mounted) {
          await AppDialog.show(context,
              message: 'Error deleting: $e', isError: true);
        }
      } finally {
        if (mounted) setState(() => _isSaving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? AppColors.darkBackground : AppColors.background,
      appBar: AppBar(
        backgroundColor: isDark ? AppColors.darkBackground : AppColors.background,
        elevation: 0,
        leading: IconButton(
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
        ),
        title: Text(
          'Item Details',
          style: TextStyle(
            fontSize: 20, fontWeight: FontWeight.w700,
            color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
            letterSpacing: -0.3,
          ),
        ),
        actions: [
          IconButton(
            icon: Container(
              width: 36, height: 36,
              decoration: BoxDecoration(
                color: AppColors.error.withOpacity(0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.delete_outline_rounded,
                  color: AppColors.error, size: 18),
            ),
            onPressed: _isSaving ? null : _deleteItem,
            style: IconButton.styleFrom(padding: EdgeInsets.zero),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: Stack(
        children: [
          SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 8),

                // ── Image ────────────────────────────────────────────────
                ClipRRect(
                  borderRadius: BorderRadius.circular(24),
                  child: Image.file(
                    _currentItem.imageFile,
                    height: 260,
                    width: double.infinity,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Container(
                      height: 260,
                      decoration: BoxDecoration(
                        color: AppColors.primarySurface,
                        borderRadius: BorderRadius.circular(24),
                      ),
                      child: const Center(
                        child: Icon(Icons.broken_image_outlined,
                            size: 56, color: AppColors.primary),
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 24),

                // ── Form Card ────────────────────────────────────────────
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
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Edit Details',
                        style: TextStyle(
                          fontSize: 16, fontWeight: FontWeight.w700,
                          color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 16),

                      _PremiumDropdown<String>(
                        label: 'Clothing Type',
                        icon: Icons.checkroom_outlined,
                        value: _selectedClothingType,
                        items: _service.getAvailableClothingClasses(),
                        isDark: isDark,
                        onChanged: _isSaving ? null : (v) => setState(() => _selectedClothingType = v),
                      ),
                      const SizedBox(height: 14),

                      _PremiumDropdown<String>(
                        label: 'Color',
                        icon: Icons.palette_outlined,
                        value: _selectedColor,
                        items: _service.getAvailableColorClasses(),
                        isDark: isDark,
                        onChanged: _isSaving ? null : (v) => setState(() => _selectedColor = v),
                      ),
                      const SizedBox(height: 14),

                      _PremiumDropdown<String>(
                        label: 'Pattern',
                        icon: Icons.texture_rounded,
                        value: _selectedPattern,
                        items: _service.getAvailablePatternClasses(),
                        isDark: isDark,
                        onChanged: _isSaving ? null : (v) => setState(() => _selectedPattern = v),
                      ),
                      const SizedBox(height: 14),

                      _PremiumDropdown<String>(
                        label: 'Gender',
                        icon: Icons.people_outline_rounded,
                        value: _selectedGender,
                        items: _service.getGenderOptions(),
                        isDark: isDark,
                        onChanged: _isSaving ? null : (v) => setState(() => _selectedGender = v),
                      ),
                      const SizedBox(height: 14),

                      // Temperature
                      _PremiumTextField(
                        controller: _temperatureController,
                        label: 'Temperature (°C)',
                        hint: 'e.g. 25',
                        icon: Icons.thermostat_outlined,
                        keyboardType: TextInputType.number,
                        enabled: !_isSaving,
                        isDark: isDark,
                      ),
                      const SizedBox(height: 14),

                      _PremiumDropdown<String>(
                        label: 'Weather',
                        icon: Icons.wb_sunny_outlined,
                        value: _selectedWeather,
                        items: CupboardService.weatherOptions,
                        isDark: isDark,
                        onChanged: _isSaving ? null : (v) => setState(() => _selectedWeather = v),
                      ),
                      const SizedBox(height: 14),

                      _PremiumTextField(
                        controller: _descriptionController,
                        label: 'Description (Optional)',
                        hint: 'Add notes about this item...',
                        icon: Icons.notes_rounded,
                        maxLines: 3,
                        enabled: !_isSaving,
                        isDark: isDark,
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 24),

                // ── Save Button ──────────────────────────────────────────
                GestureDetector(
                  onTap: _isSaving ? null : _saveChanges,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    height: 56,
                    decoration: BoxDecoration(
                      gradient: AppColors.primaryGradient,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: AppColors.buttonShadow,
                    ),
                    child: Center(
                      child: _isSaving
                          ? const SizedBox(
                        width: 22, height: 22,
                        child: CircularProgressIndicator(
                            color: Colors.white, strokeWidth: 2.5),
                      )
                          : const Text(
                        'Save Changes',
                        style: TextStyle(
                          fontSize: 16, fontWeight: FontWeight.w600,
                          color: Colors.white, letterSpacing: 0.2,
                        ),
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 40),
              ],
            ),
          ),

          // Saving overlay
          if (_isSaving)
            Container(
              color: Colors.black.withOpacity(0.15),
            ),
        ],
      ),
    );
  }
}

// ── Premium Dropdown ───────────────────────────────────────────────────────────
class _PremiumDropdown<T> extends StatelessWidget {
  final String label;
  final IconData icon;
  final T? value;
  final List<T> items;
  final ValueChanged<T?>? onChanged;
  final bool isDark;

  const _PremiumDropdown({
    required this.label,
    required this.icon,
    required this.value,
    required this.items,
    required this.onChanged,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    final uniqueItems = items.toSet().toList();
    final safeValue = uniqueItems.contains(value) ? value : null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 12, fontWeight: FontWeight.w600,
            color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
            letterSpacing: 0.2,
          ),
        ),
        const SizedBox(height: 6),
        Container(
          decoration: BoxDecoration(
            color: isDark ? AppColors.darkSurface : AppColors.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: isDark ? AppColors.darkBorder : AppColors.border,
              width: 1.5,
            ),
          ),
          child: DropdownButtonFormField<T>(
            value: safeValue,
            isExpanded: true,
            decoration: InputDecoration(
              border: InputBorder.none,
              contentPadding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              prefixIcon: Icon(icon, size: 18, color: AppColors.primary),
              prefixIconConstraints: const BoxConstraints(minWidth: 44),
            ),
            hint: Text(
              'Select $label',
              style: TextStyle(
                fontSize: 14,
                color: isDark ? AppColors.darkTextSecondary : AppColors.textHint,
              ),
            ),
            style: TextStyle(
              fontSize: 14, fontWeight: FontWeight.w500,
              color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
            ),
            dropdownColor: isDark ? AppColors.darkSurface : AppColors.surface,
            items: uniqueItems
                .map((item) => DropdownMenuItem<T>(
              value: item,
              child: Text(item.toString()),
            ))
                .toList(),
            onChanged: onChanged,
          ),
        ),
      ],
    );
  }
}

// ── Premium Text Field ─────────────────────────────────────────────────────────
class _PremiumTextField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final String hint;
  final IconData icon;
  final int maxLines;
  final TextInputType keyboardType;
  final bool enabled;
  final bool isDark;

  const _PremiumTextField({
    required this.controller,
    required this.label,
    required this.hint,
    required this.icon,
    this.maxLines = 1,
    this.keyboardType = TextInputType.text,
    this.enabled = true,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 12, fontWeight: FontWeight.w600,
            color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
            letterSpacing: 0.2,
          ),
        ),
        const SizedBox(height: 6),
        Container(
          decoration: BoxDecoration(
            color: isDark ? AppColors.darkSurface : AppColors.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: isDark ? AppColors.darkBorder : AppColors.border,
              width: 1.5,
            ),
          ),
          child: TextField(
            controller: controller,
            enabled: enabled,
            maxLines: maxLines,
            keyboardType: keyboardType,
            style: TextStyle(
              fontSize: 14, fontWeight: FontWeight.w500,
              color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
            ),
            decoration: InputDecoration(
              hintText: hint,
              hintStyle: TextStyle(
                fontSize: 14,
                color: isDark ? AppColors.darkTextSecondary : AppColors.textHint,
              ),
              border: InputBorder.none,
              contentPadding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              prefixIcon: Icon(icon, size: 18, color: AppColors.primary),
              prefixIconConstraints: const BoxConstraints(minWidth: 44),
            ),
          ),
        ),
      ],
    );
  }
}