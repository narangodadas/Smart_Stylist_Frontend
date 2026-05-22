// features/shops/screens/shop_details_screen.dart
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

import '../models/shop_model.dart';
import '../../../core/constants/app_colors.dart';

class ShopDetailsScreen extends StatefulWidget {
  final ShopModel shop;
  const ShopDetailsScreen({Key? key, required this.shop}) : super(key: key);

  @override
  State<ShopDetailsScreen> createState() => _ShopDetailsScreenState();
}

class _ShopDetailsScreenState extends State<ShopDetailsScreen> {
  Map<String, dynamic>? _placeDetails;
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _fetchPlaceDetails();
  }

  Future<void> _fetchPlaceDetails() async {
    const apiKey = 'AIzaSyD69PogBu9W2jCuaMc3p1XyMrVqdeEs1Ak';
    final url =
        'https://maps.googleapis.com/maps/api/place/details/json'
        '?place_id=${widget.shop.id}'
        '&fields=name,rating,formatted_address,formatted_phone_number,opening_hours,website,price_level,user_ratings_total,photos,reviews,types,utc_offset'
        '&key=$apiKey';
    try {
      final response = await http.get(Uri.parse(url));
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['status'] == 'OK') {
          setState(() { _placeDetails = data['result']; _isLoading = false; });
        } else {
          setState(() {
            _error = 'Failed to load shop details: ${data['status']}';
            _isLoading = false;
          });
        }
      } else {
        setState(() { _error = 'HTTP Error ${response.statusCode}'; _isLoading = false; });
      }
    } catch (e) {
      setState(() { _error = 'Error: $e'; _isLoading = false; });
    }
  }

  Future<void> _launchURL(String url) async {
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  Future<void> _makePhoneCall(String phoneNumber) async {
    final uri = Uri(scheme: 'tel', path: phoneNumber);
    if (await canLaunchUrl(uri)) await launchUrl(uri);
  }

  Future<void> _openInGoogleMaps() async {
    final url =
        'https://www.google.com/maps/search/?api=1&query=${widget.shop.latitude},${widget.shop.longitude}';
    await _launchURL(url);
  }

  String _getPriceLevel(int? level) {
    switch (level) {
      case 0: return 'Free';
      case 1: return 'Inexpensive (\$)';
      case 2: return 'Moderate (\$\$)';
      case 3: return 'Expensive (\$\$\$)';
      case 4: return 'Very Expensive (\$\$\$\$)';
      default: return 'Not specified';
    }
  }

  bool _isToday(String weekdayText) {
    const days = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
    return weekdayText.contains(days[DateTime.now().weekday - 1]);
  }

  String _formatDate(int timestamp) {
    final diff = DateTime.now().difference(
        DateTime.fromMillisecondsSinceEpoch(timestamp * 1000));
    if (diff.inDays > 365) return '${(diff.inDays / 365).floor()}y ago';
    if (diff.inDays > 30) return '${(diff.inDays / 30).floor()}mo ago';
    if (diff.inDays > 0) return '${diff.inDays}d ago';
    if (diff.inHours > 0) return '${diff.inHours}h ago';
    return 'Just now';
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
          widget.shop.name,
          style: TextStyle(
            fontSize: 18, fontWeight: FontWeight.w700,
            color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
            letterSpacing: -0.2,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ),
      body: _isLoading
          ? const Center(
          child: CircularProgressIndicator(
              color: AppColors.primary, strokeWidth: 2.5))
          : _error != null
          ? Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline_rounded,
                size: 56, color: AppColors.error),
            const SizedBox(height: 12),
            Text(_error!,
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppColors.error)),
            const SizedBox(height: 12),
            ElevatedButton(
              onPressed: () {
                setState(() { _isLoading = true; _error = null; });
                _fetchPlaceDetails();
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
              child: const Text('Retry',
                  style: TextStyle(color: Colors.white)),
            ),
          ],
        ),
      )
          : SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Hero Image ───────────────────────────────────
            _buildHeroImage(isDark),

            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ── Header ────────────────────────────────
                  _buildHeader(isDark),
                  const SizedBox(height: 16),

                  // ── Type Tags ─────────────────────────────
                  if (_placeDetails?['types'] != null)
                    _buildTypeTags(),

                  const SizedBox(height: 20),

                  // ── Info Sections ─────────────────────────
                  _SectionCard(
                    title: 'Contact',
                    icon: Icons.contact_phone_outlined,
                    isDark: isDark,
                    child: Column(children: [
                      if (_placeDetails?['formatted_phone_number'] != null)
                        _InfoTile(
                          icon: Icons.phone_outlined,
                          label: 'Phone',
                          value: _placeDetails!['formatted_phone_number'],
                          isDark: isDark,
                          onTap: () => _makePhoneCall(
                              _placeDetails!['formatted_phone_number']),
                          isLink: true,
                        ),
                      if (_placeDetails?['website'] != null)
                        _InfoTile(
                          icon: Icons.language_outlined,
                          label: 'Website',
                          value: _placeDetails!['website'],
                          isDark: isDark,
                          onTap: () => _launchURL(_placeDetails!['website']),
                          isLink: true,
                        ),
                      _InfoTile(
                        icon: Icons.location_on_outlined,
                        label: 'Address',
                        value: _placeDetails?['formatted_address'] ?? widget.shop.address,
                        isDark: isDark,
                        onTap: _openInGoogleMaps,
                        isLink: true,
                      ),
                    ]),
                  ),

                  const SizedBox(height: 14),

                  // ── Opening Hours ─────────────────────────
                  if (_placeDetails?['opening_hours'] != null)
                    _buildOpeningHours(isDark),

                  const SizedBox(height: 14),

                  // ── Reviews ───────────────────────────────
                  if (_placeDetails?['reviews'] != null &&
                      (_placeDetails!['reviews'] as List).isNotEmpty)
                    _buildReviews(isDark),

                  const SizedBox(height: 20),

                  // ── Action Buttons ────────────────────────
                  Row(children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _openInGoogleMaps,
                        icon: const Icon(Icons.map_outlined, size: 18),
                        label: const Text('View on Map'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.primary,
                          side: const BorderSide(
                              color: AppColors.primary, width: 1.5),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14)),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () => _launchURL(
                            'https://www.google.com/maps/dir/?api=1&destination=${widget.shop.latitude},${widget.shop.longitude}'),
                        icon: const Icon(Icons.directions_rounded, size: 18),
                        label: const Text('Directions'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14)),
                          shadowColor: AppColors.primary.withOpacity(0.3),
                        ),
                      ),
                    ),
                  ]),

                  const SizedBox(height: 32),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeroImage(bool isDark) {
    String? imageUrl;
    if (_placeDetails?['photos'] != null &&
        (_placeDetails!['photos'] as List).isNotEmpty) {
      final ref = _placeDetails!['photos'][0]['photo_reference'];
      imageUrl =
      'https://maps.googleapis.com/maps/api/place/photo?maxwidth=800&photo_reference=$ref&key=AIzaSyD69PogBu9W2jCuaMc3p1XyMrVqdeEs1Ak';
    } else if (widget.shop.imageUrl != null) {
      imageUrl = widget.shop.imageUrl;
    }

    return Container(
      height: 220,
      width: double.infinity,
      color: AppColors.primarySurface,
      child: imageUrl != null
          ? Image.network(imageUrl, fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => const Center(
            child: Icon(Icons.store_rounded, size: 60, color: AppColors.primary),
          ))
          : const Center(
        child: Icon(Icons.store_rounded, size: 60, color: AppColors.primary),
      ),
    );
  }

  Widget _buildHeader(bool isDark) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                widget.shop.name,
                style: TextStyle(
                  fontSize: 22, fontWeight: FontWeight.w800,
                  color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                  letterSpacing: -0.4,
                ),
              ),
              const SizedBox(height: 6),
              Row(children: [
                if (_placeDetails?['rating'] != null) ...[
                  const Icon(Icons.star_rounded, color: AppColors.gold, size: 16),
                  const SizedBox(width: 4),
                  Text(
                    _placeDetails!['rating'].toString(),
                    style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(width: 4),
                  Text(
                    '(${_placeDetails?['user_ratings_total'] ?? 0})',
                    style: TextStyle(
                      fontSize: 12,
                      color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                    ),
                  ),
                ] else if (widget.shop.rating != null) ...[
                  const Icon(Icons.star_rounded, color: AppColors.gold, size: 16),
                  const SizedBox(width: 4),
                  Text(widget.shop.rating!),
                ],
              ]),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: widget.shop.isOpen
                ? AppColors.primary.withOpacity(0.12)
                : AppColors.error.withOpacity(0.12),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            widget.shop.isOpen ? 'Open Now' : 'Closed',
            style: TextStyle(
              color: widget.shop.isOpen ? AppColors.primary : AppColors.error,
              fontSize: 12, fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildTypeTags() {
    final types = (_placeDetails!['types'] as List)
        .where((t) => t != 'point_of_interest' && t != 'establishment')
        .take(3)
        .map((t) => (t as String).replaceAll('_', ' ').toUpperCase())
        .toList();
    if (types.isEmpty) return const SizedBox.shrink();
    return Wrap(
      spacing: 8,
      children: types.map((t) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: AppColors.primarySurface,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(t,
            style: const TextStyle(
                fontSize: 10, fontWeight: FontWeight.w700,
                color: AppColors.primary, letterSpacing: 0.3)),
      )).toList(),
    );
  }

  Widget _buildOpeningHours(bool isDark) {
    final hours = _placeDetails!['opening_hours'];
    final weekdayText = hours['weekday_text'] as List;
    return _SectionCard(
      title: 'Opening Hours',
      icon: Icons.access_time_rounded,
      isDark: isDark,
      child: Column(children: [
        ...weekdayText.map((text) {
          final isToday = _isToday(text);
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Row(children: [
              Expanded(
                flex: 2,
                child: Text(
                  text.split(':')[0],
                  style: TextStyle(
                    fontWeight: isToday ? FontWeight.w700 : FontWeight.w500,
                    fontSize: 13,
                    color: isToday ? AppColors.primary
                        : (isDark ? AppColors.darkTextPrimary : AppColors.textPrimary),
                  ),
                ),
              ),
              Expanded(
                flex: 3,
                child: Text(
                  text.split(':').sublist(1).join(':').trim(),
                  style: TextStyle(
                    fontWeight: isToday ? FontWeight.w600 : FontWeight.w400,
                    fontSize: 13,
                    color: isToday ? AppColors.primary
                        : (isDark ? AppColors.darkTextSecondary : AppColors.textSecondary),
                  ),
                ),
              ),
            ]),
          );
        }).toList(),
        if (hours['open_now'] != null)
          Container(
            margin: const EdgeInsets.only(top: 10),
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: hours['open_now']
                  ? AppColors.primary.withOpacity(0.08)
                  : AppColors.error.withOpacity(0.08),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(children: [
              Icon(
                hours['open_now'] ? Icons.check_circle_outline_rounded
                    : Icons.cancel_outlined,
                size: 16,
                color: hours['open_now'] ? AppColors.primary : AppColors.error,
              ),
              const SizedBox(width: 8),
              Text(
                hours['open_now'] ? 'Currently Open' : 'Currently Closed',
                style: TextStyle(
                  fontSize: 13, fontWeight: FontWeight.w600,
                  color: hours['open_now'] ? AppColors.primary : AppColors.error,
                ),
              ),
            ]),
          ),
      ]),
    );
  }

  Widget _buildReviews(bool isDark) {
    final reviews = _placeDetails!['reviews'] as List;
    return _SectionCard(
      title: 'Reviews',
      icon: Icons.rate_review_outlined,
      isDark: isDark,
      child: Column(
        children: reviews.take(3).map((review) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  CircleAvatar(
                    radius: 18,
                    backgroundColor: AppColors.primarySurface,
                    backgroundImage: review['profile_photo_url'] != null
                        ? NetworkImage(review['profile_photo_url'])
                        : null,
                    child: review['profile_photo_url'] == null
                        ? Text(
                      review['author_name'][0].toUpperCase(),
                      style: const TextStyle(
                          color: AppColors.primary, fontWeight: FontWeight.w700),
                    )
                        : null,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(review['author_name'],
                          style: TextStyle(
                            fontWeight: FontWeight.w600, fontSize: 13,
                            color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                          )),
                      Row(children: [
                        ...List.generate(5, (i) => Icon(
                          i < (review['rating'] as int)
                              ? Icons.star_rounded
                              : Icons.star_outline_rounded,
                          size: 12, color: AppColors.gold,
                        )),
                        const SizedBox(width: 6),
                        Text(
                          _formatDate(review['time']),
                          style: TextStyle(
                            fontSize: 10,
                            color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                          ),
                        ),
                      ]),
                    ]),
                  ),
                ]),
                const SizedBox(height: 8),
                Text(
                  review['text'],
                  style: TextStyle(
                    fontSize: 12, height: 1.5,
                    color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                  ),
                ),
                if (reviews.indexOf(review) < reviews.take(3).length - 1)
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Divider(
                        color: isDark ? AppColors.darkBorder : AppColors.border,
                        height: 1),
                  ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }
}

// ── Section Card ───────────────────────────────────────────────────────────────
class _SectionCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final bool isDark;
  final Widget child;

  const _SectionCard({
    required this.title,
    required this.icon,
    required this.isDark,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurface : AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
            color: isDark ? AppColors.darkBorder : AppColors.border, width: 1),
        boxShadow: isDark ? [] : AppColors.subtleShadow,
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(icon, size: 16, color: AppColors.primary),
          const SizedBox(width: 8),
          Text(
            title,
            style: TextStyle(
              fontSize: 14, fontWeight: FontWeight.w700,
              color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
            ),
          ),
        ]),
        const SizedBox(height: 14),
        child,
      ]),
    );
  }
}

// ── Info Tile ──────────────────────────────────────────────────────────────────
class _InfoTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final VoidCallback? onTap;
  final bool isLink;
  final bool isDark;

  const _InfoTile({
    required this.icon,
    required this.label,
    required this.value,
    required this.isDark,
    this.onTap,
    this.isLink = false,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Row(children: [
          Container(
            width: 36, height: 36,
            decoration: BoxDecoration(
              color: AppColors.primarySurface,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 17, color: AppColors.primary),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(label,
                  style: TextStyle(
                    fontSize: 11,
                    color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                  )),
              const SizedBox(height: 2),
              Text(
                value,
                style: TextStyle(
                  fontSize: 13, fontWeight: FontWeight.w500,
                  color: isLink ? AppColors.primary
                      : (isDark ? AppColors.darkTextPrimary : AppColors.textPrimary),
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ]),
          ),
          if (onTap != null)
            Icon(Icons.arrow_forward_ios_rounded,
                size: 13,
                color: isDark ? AppColors.darkTextSecondary : AppColors.textHint),
        ]),
      ),
    );
  }
}