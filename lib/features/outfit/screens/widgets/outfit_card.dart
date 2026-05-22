// features/outfit/screens/widgets/outfit_card.dart
import 'dart:io';
import 'package:flutter/material.dart';
import '../../../../../core/constants/app_colors.dart';
import '../../models/outfit_recommendation.dart';
import '../../models/outfit_item.dart';

class OutfitCard extends StatefulWidget {
  final OutfitRecommendation outfit;
  final bool isPrimary;

  const OutfitCard({super.key, required this.outfit, this.isPrimary = false});

  @override
  State<OutfitCard> createState() => _OutfitCardState();
}

class _OutfitCardState extends State<OutfitCard>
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
    _scale = Tween<double>(begin: 1, end: 0.98)
        .animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut));
  }

  @override
  void dispose() { _ctrl.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return GestureDetector(
      onTapDown: (_) => _ctrl.forward(),
      onTapUp: (_) { _ctrl.reverse(); _showOutfitDetails(context); },
      onTapCancel: () => _ctrl.reverse(),
      child: ScaleTransition(
        scale: _scale,
        child: Container(
          margin: const EdgeInsets.only(bottom: 16),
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
              // ── Header ──────────────────────────────────────────────
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  gradient: widget.isPrimary
                      ? AppColors.primaryGradient
                      : LinearGradient(colors: [
                    const Color(0xFF374151),
                    const Color(0xFF1F2937),
                  ]),
                  borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(24)),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (widget.isPrimary)
                            Container(
                              margin: const EdgeInsets.only(bottom: 6),
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: Colors.white.withOpacity(0.25),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Text(
                                '★ TOP PICK',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 0.8,
                                ),
                              ),
                            ),
                          Text(
                            widget.outfit.title,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                              letterSpacing: -0.2,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            widget.outfit.description,
                            style: TextStyle(
                              color: Colors.white.withOpacity(0.85),
                              fontSize: 12,
                              height: 1.4,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            widget.outfit.source == 'Gemini'
                                ? Icons.auto_awesome_rounded
                                : Icons.style_rounded,
                            color: Colors.white,
                            size: 13,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            widget.outfit.source,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              // ── Items grid ───────────────────────────────────────────
              Padding(
                padding: const EdgeInsets.all(16),
                child: Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    if (widget.outfit.isDressOutfit)
                      _buildItemWidget(context, title: 'DRESS',
                          item: widget.outfit.dress!, isDark: isDark),
                    if (!widget.outfit.isDressOutfit) ...[
                      _buildItemWidget(context, title: 'TOP',
                          item: widget.outfit.top, isDark: isDark),
                      _buildItemWidget(context, title: 'BOTTOM',
                          item: widget.outfit.bottom, isDark: isDark),
                    ],
                    _buildItemWidget(context, title: 'FOOTWEAR',
                        item: widget.outfit.footwear, isDark: isDark),
                    if (widget.outfit.accessories != null)
                      ...widget.outfit.accessories!.map((acc) =>
                          _buildItemWidget(context,
                              title: _getAccessoryTitle(acc.category),
                              item: acc, isDark: isDark)),
                  ],
                ),
              ),

              // ── Reasoning ────────────────────────────────────────────
              if (widget.outfit.reasoning.isNotEmpty)
                Container(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: isDark
                          ? AppColors.darkSurfaceVariant
                          : AppColors.surfaceVariant,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Column(
                      children: [
                        if (widget.outfit.reasoning['colorHarmony'] != null)
                          _buildReasoningItem(
                            Icons.color_lens_outlined,
                            'Color',
                            widget.outfit.reasoning['colorHarmony'],
                            isDark: isDark,
                          ),
                        if (widget.outfit.reasoning['occasionMatch'] != null)
                          _buildReasoningItem(
                            Icons.event_rounded,
                            'Occasion',
                            widget.outfit.reasoning['occasionMatch'],
                            isDark: isDark,
                          ),
                        if (widget.outfit.reasoning['weatherSuitability'] != null)
                          _buildReasoningItem(
                            Icons.wb_sunny_rounded,
                            'Weather',
                            widget.outfit.reasoning['weatherSuitability'],
                            isDark: isDark,
                          ),
                        if (widget.outfit.reasoning['note'] != null)
                          Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: Text(
                              widget.outfit.reasoning['note'],
                              style: TextStyle(
                                fontSize: 11,
                                color: isDark
                                    ? AppColors.darkTextSecondary
                                    : AppColors.textSecondary,
                                fontStyle: FontStyle.italic,
                                height: 1.4,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildItemWidget(
      BuildContext context, {
        required String title,
        required OutfitItem item,
        required bool isDark,
      }) {
    final isMissing =
        item.clothingItemId == null || item.id.startsWith('missing');
    final hasImage = item.imagePath != null && !isMissing;

    return SizedBox(
      width: 90,
      child: Column(
        children: [
          Container(
            width: 90,
            height: 90,
            decoration: BoxDecoration(
              color: isDark ? AppColors.darkSurfaceVariant : AppColors.surfaceVariant,
              borderRadius: BorderRadius.circular(16),
              border: isMissing
                  ? Border.all(color: AppColors.coral.withOpacity(0.6), width: 1.5)
                  : Border.all(
                  color: isDark ? AppColors.darkBorder : AppColors.border,
                  width: 1),
            ),
            child: isMissing
                ? Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.add_shopping_cart_rounded,
                    color: AppColors.coral, size: 22),
                const SizedBox(height: 4),
                Text(
                  'Missing',
                  style: TextStyle(
                    color: AppColors.coral,
                    fontSize: 9,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            )
                : hasImage
                ? ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: Image.file(
                File(item.imagePath!),
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => Icon(
                  Icons.image_not_supported_outlined,
                  color: isDark
                      ? AppColors.darkTextSecondary
                      : AppColors.textHint,
                  size: 28,
                ),
              ),
            )
                : Icon(
              Icons.image_outlined,
              color: isDark ? AppColors.darkTextSecondary : AppColors.textHint,
              size: 28,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            title,
            style: TextStyle(
              fontSize: 9,
              fontWeight: FontWeight.w700,
              color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            item.name,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w500,
              color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
            ),
            maxLines: 2,
            textAlign: TextAlign.center,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  String _getAccessoryTitle(String category) {
    const map = {
      'sunglasses': 'SHADES',
      'headwear': 'HAT',
      'scarf_tie': 'SCARF',
      'belt': 'BELT',
    };
    return map[category.toLowerCase()] ?? 'ACCESSORY';
  }

  Widget _buildReasoningItem(IconData icon, String label, String text,
      {required bool isDark}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 13,
              color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary),
          const SizedBox(width: 7),
          Expanded(
            child: RichText(
              text: TextSpan(
                style: TextStyle(
                  fontSize: 11, height: 1.4,
                  color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                ),
                children: [
                  TextSpan(
                    text: '$label: ',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  TextSpan(text: text),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showOutfitDetails(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => Container(
        decoration: BoxDecoration(
          color: isDark ? AppColors.darkSurface : AppColors.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: DraggableScrollableSheet(
          initialChildSize: 0.6,
          minChildSize: 0.4,
          maxChildSize: 0.95,
          expand: false,
          builder: (_, scrollController) => ListView(
            controller: scrollController,
            padding: const EdgeInsets.fromLTRB(24, 12, 24, 32),
            children: [
              Center(
                child: Container(
                  width: 36, height: 4,
                  decoration: BoxDecoration(
                    color: isDark ? AppColors.darkBorder : AppColors.border,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Text(
                widget.outfit.title,
                style: TextStyle(
                  fontSize: 22, fontWeight: FontWeight.w700,
                  color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                  letterSpacing: -0.3,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                widget.outfit.description,
                style: TextStyle(
                  fontSize: 14, height: 1.6,
                  color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }
}