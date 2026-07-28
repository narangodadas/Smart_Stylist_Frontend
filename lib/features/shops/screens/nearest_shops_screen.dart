// features/shops/screens/nearest_shops_screen.dart
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

import '../models/shop_model.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/widgets/app_snackbar.dart';
import '../services/location_service.dart';
import 'shop_details_screen.dart';

class NearestShopsScreen extends StatefulWidget {
  const NearestShopsScreen({super.key});

  @override
  State<NearestShopsScreen> createState() => _NearestShopsScreenState();
}

class _NearestShopsScreenState extends State<NearestShopsScreen>
    with SingleTickerProviderStateMixin {
  GoogleMapController? _mapController;
  LatLng? _currentPosition;
  List<ShopModel> _nearbyShops = [];
  bool _isLoading = true;
  bool _isLoadingDialogShowing = false;
  final TextEditingController _searchController = TextEditingController();
  Set<Marker> _markers = {};
  bool _isRetrying = false;

  late final AnimationController _fadeController;
  late final Animation<double> _fadeAnim;

  static const CameraPosition _initialCameraPosition = CameraPosition(
    target: LatLng(6.9271, 79.8612),
    zoom: 14,
  );

  @override
  void initState() {
    super.initState();
    _fadeController = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 500));
    _fadeAnim = CurvedAnimation(parent: _fadeController, curve: Curves.easeOut);

    // ✅ Defer any context-dependent calls to after the first frame
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _initializeLocation();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    _mapController?.dispose();
    _fadeController.dispose();
    super.dispose();
  }

  Future<void> _initializeLocation() async {
    if (!mounted) return;
    _showLoadingDialog();
    try {
      final hasPermission = await _checkAndRequestPermissions();
      if (hasPermission) await _getCurrentLocation();
    } catch (e) {
      _dismissLoadingDialog();
      if (mounted) _showErrorDialog('Error', e.toString());
    }
  }

  // ── Dialog helpers ──────────────────────────────────────────────────────────

  void _showLoadingDialog() {
    if (!mounted || _isLoadingDialogShowing) return;
    _isLoadingDialogShowing = true;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => PopScope(
        canPop: false,
        child: Dialog(
          backgroundColor: Theme.of(context).brightness == Brightness.dark
              ? AppColors.darkSurface
              : AppColors.surface,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const CircularProgressIndicator(
                    color: AppColors.primary, strokeWidth: 2.5),
                const SizedBox(height: 16),
                Text(
                  'Finding your location...\nThis may take a moment',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w500,
                    color: Theme.of(context).brightness == Brightness.dark
                        ? AppColors.darkTextPrimary
                        : AppColors.textPrimary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _dismissLoadingDialog() {
    if (_isLoadingDialogShowing && mounted) {
      Navigator.of(context, rootNavigator: true).pop();
      _isLoadingDialogShowing = false;
    }
  }

  // ── Permissions ─────────────────────────────────────────────────────────────

  Future<bool> _checkAndRequestPermissions() async {
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      _dismissLoadingDialog();
      if (!mounted) return false;
      final should = await _showSettingsDialog(
        'Location Services Required',
        'Location services are disabled. Please enable them to find nearby shops.',
      );
      if (should == true) {
        await Geolocator.openLocationSettings();
        if (mounted) await _initializeLocation();
      } else {
        if (mounted) setState(() => _isLoading = false);
      }
      return false;
    }

    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        _dismissLoadingDialog();
        if (mounted) {
          _showErrorDialog('Permission Required',
              'Location permission is needed to find nearby shops.');
        }
        return false;
      }
    }

    if (permission == LocationPermission.deniedForever) {
      _dismissLoadingDialog();
      if (!mounted) return false;
      final should = await _showSettingsDialog(
        'Permission Required',
        'Location permission is permanently denied. Enable it from app settings.',
      );
      if (should == true) {
        await Geolocator.openAppSettings();
        if (mounted) await _initializeLocation();
      } else {
        if (mounted) setState(() => _isLoading = false);
      }
      return false;
    }

    return true;
  }

  Future<void> _getCurrentLocation() async {
    try {
      final position = await LocationService.getCurrentLocation();
      if (!mounted) return;
      setState(() =>
      _currentPosition = LatLng(position.latitude, position.longitude));
      _mapController?.animateCamera(CameraUpdate.newLatLng(_currentPosition!));
      await _fetchNearbyShops();
    } catch (e) {
      _dismissLoadingDialog();
      if (mounted) {
        final raw = e.toString().replaceFirst('Exception: ', '');
        final message = raw.contains('TimeoutException')
            ? 'Location took too long. Enable GPS, move to an open area, and tap Retry.'
            : raw;
        _showErrorDialog('Location Error', message);
        setState(() => _isLoading = false);
      }
    }
  }

  // ── API ─────────────────────────────────────────────────────────────────────

  Future<void> _fetchNearbyShops({String? query}) async {
    if (_currentPosition == null) return;
    if (mounted) setState(() => _isLoading = true);

    const apiKey = 'AIzaSyD69PogBu9W2jCuaMc3p1XyMrVqdeEs1Ak';
    final type = query != null ? '' : 'clothing_store';
    final keyword = query ?? 'clothing store';
    final url = 'https://maps.googleapis.com/maps/api/place/nearbysearch/json'
        '?location=${_currentPosition!.latitude},${_currentPosition!.longitude}'
        '&radius=5000&type=$type&keyword=$keyword&key=$apiKey';

    try {
      final response = await http.get(Uri.parse(url));
      if (!mounted) return;

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['status'] != 'OK') {
          _showSnack(
              'Error: ${data['error_message'] ?? 'Failed to load shops'}',
              isError: true);
          setState(() => _isLoading = false);
          _dismissLoadingDialog();
          return;
        }

        final List<ShopModel> shops = [];
        final Set<Marker> markers = {};

        for (var place in data['results']) {
          double dist = Geolocator.distanceBetween(
            _currentPosition!.latitude,
            _currentPosition!.longitude,
            place['geometry']['location']['lat'],
            place['geometry']['location']['lng'],
          ) /
              1000;
          place['distance'] = dist;
          final shop = ShopModel.fromJson(place);
          shops.add(shop);
          markers.add(Marker(
            markerId: MarkerId(shop.id),
            position: LatLng(shop.latitude, shop.longitude),
            infoWindow: InfoWindow(
              title: shop.name,
              snippet: '${shop.distance.toStringAsFixed(1)} km away',
            ),
          ));
        }

        shops.sort((a, b) => a.distance.compareTo(b.distance));

        setState(() {
          _nearbyShops = shops;
          _markers = markers;
          _isLoading = false;
        });

        _dismissLoadingDialog();
        _fadeController.forward(from: 0);

        if (shops.isEmpty) {
          _showSnack('No shops found nearby. Try a different search.');
        }
      } else {
        _dismissLoadingDialog();
        _showSnack('HTTP Error: ${response.statusCode}', isError: true);
        setState(() => _isLoading = false);
      }
    } catch (e) {
      if (!mounted) return;
      _dismissLoadingDialog();
      _showSnack('Error: $e', isError: true);
      setState(() => _isLoading = false);
    }
  }

  Future<void> _searchLocation(String query) async {
    if (query.isEmpty) return;
    if (mounted) setState(() => _isLoading = true);

    const apiKey = 'AIzaSyD69PogBu9W2jCuaMc3p1XyMrVqdeEs1Ak';
    final url =
        'https://maps.googleapis.com/maps/api/place/textsearch/json?query=$query+clothing+store&key=$apiKey';

    try {
      final response = await http.get(Uri.parse(url));
      if (!mounted) return;
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if ((data['results'] as List).isNotEmpty) {
          final location = data['results'][0]['geometry']['location'];
          final newPos = LatLng(location['lat'], location['lng']);
          _mapController?.animateCamera(CameraUpdate.newLatLng(newPos));
          setState(() => _currentPosition = newPos);
          await _fetchNearbyShops(query: query);
        } else {
          _showSnack('No locations found');
          setState(() => _isLoading = false);
        }
      }
    } catch (e) {
      if (!mounted) return;
      _showSnack('Search error: $e', isError: true);
      setState(() => _isLoading = false);
    }
  }

  Future<void> _retryLocationSetup() async {
    if (_isRetrying) return;
    setState(() {
      _isRetrying = true;
      _isLoading = true;
      _isLoadingDialogShowing = false;
    });
    await _initializeLocation();
    if (mounted) setState(() => _isRetrying = false);
  }

  // ── Dialogs ─────────────────────────────────────────────────────────────────

  Future<bool?> _showSettingsDialog(String title, String message) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => Dialog(
        backgroundColor: isDark ? AppColors.darkSurface : AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  color: AppColors.gold.withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.location_on_rounded,
                    color: AppColors.gold, size: 30),
              ),
              const SizedBox(height: 16),
              Text(title,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                  )),
              const SizedBox(height: 8),
              Text(message,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13,
                    height: 1.5,
                    color: isDark
                        ? AppColors.darkTextSecondary
                        : AppColors.textSecondary,
                  )),
              const SizedBox(height: 20),
              Row(children: [
                Expanded(
                  child: TextButton(
                    onPressed: () => Navigator.pop(context, false),
                    child: const Text('Cancel'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () => Navigator.pop(context, true),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                    ),
                    child: const Text('Open Settings'),
                  ),
                ),
              ]),
            ],
          ),
        ),
      ),
    );
  }

  void _showErrorDialog(String title, String message) {
    if (!mounted) return;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => Dialog(
        backgroundColor: isDark ? AppColors.darkSurface : AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  color: AppColors.error.withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.error_outline_rounded,
                    color: AppColors.error, size: 30),
              ),
              const SizedBox(height: 16),
              Text(title,
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                  )),
              const SizedBox(height: 8),
              Text(message,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13,
                    height: 1.5,
                    color: isDark
                        ? AppColors.darkTextSecondary
                        : AppColors.textSecondary,
                  )),
              const SizedBox(height: 20),
              Row(children: [
                Expanded(
                  child: TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Cancel'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.pop(context);
                      _retryLocationSetup();
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                    ),
                    child: const Text('Retry'),
                  ),
                ),
              ]),
            ],
          ),
        ),
      ),
    );
  }

  void _showSnack(String msg, {bool isError = false}) {
    AppSnackbar.show(context, msg, isError: isError);
  }

  // ── Build ───────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? AppColors.darkBackground : AppColors.background,
      appBar: AppBar(
        backgroundColor:
        isDark ? AppColors.darkBackground : AppColors.background,
        elevation: 0,
        leading: IconButton(
          icon: Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: isDark
                  ? AppColors.darkSurfaceVariant
                  : AppColors.surfaceVariant,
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
          'Nearby Shops',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
            letterSpacing: -0.3,
          ),
        ),
        actions: [
          if (_nearbyShops.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.refresh_rounded,
                  color: AppColors.primary, size: 22),
              onPressed: _retryLocationSetup,
            ),
        ],
      ),
      body: Column(
        children: [
          // ── Search ──────────────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            child: Container(
              decoration: BoxDecoration(
                color: isDark ? AppColors.darkSurface : AppColors.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: isDark ? AppColors.darkBorder : AppColors.border,
                  width: 1.5,
                ),
                boxShadow: isDark ? [] : AppColors.subtleShadow,
              ),
              child: TextField(
                controller: _searchController,
                style: TextStyle(
                  fontSize: 14,
                  color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                ),
                decoration: InputDecoration(
                  hintText: 'Search for shops...',
                  hintStyle: TextStyle(
                    fontSize: 14,
                    color: isDark
                        ? AppColors.darkTextSecondary
                        : AppColors.textHint,
                  ),
                  prefixIcon: const Icon(Icons.search_rounded,
                      color: AppColors.primary, size: 20),
                  suffixIcon: IconButton(
                    icon: Icon(Icons.clear_rounded,
                        color: isDark
                            ? AppColors.darkTextSecondary
                            : AppColors.textHint,
                        size: 18),
                    onPressed: () {
                      _searchController.clear();
                      _fetchNearbyShops();
                    },
                  ),
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16, vertical: 14),
                ),
                onSubmitted: _searchLocation,
              ),
            ),
          ),

          // ── Map ──────────────────────────────────────────────────────
          Container(
            height: 220,
            margin: const EdgeInsets.symmetric(horizontal: 16),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              boxShadow: isDark ? [] : AppColors.cardShadow,
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: (_currentPosition == null && !_isLoading)
                  ? Container(
                color: isDark
                    ? AppColors.darkSurface
                    : AppColors.surfaceVariant,
                child: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.location_off_rounded,
                          size: 44, color: AppColors.textHint),
                      const SizedBox(height: 8),
                      const Text('Unable to get location'),
                      const SizedBox(height: 8),
                      TextButton(
                        onPressed: _retryLocationSetup,
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                ),
              )
                  : GoogleMap(
                initialCameraPosition: CameraPosition(
                  target: _currentPosition ??
                      _initialCameraPosition.target,
                  zoom: 14,
                ),
                onMapCreated: (c) => _mapController = c,
                markers: _markers,
                myLocationEnabled: true,
                myLocationButtonEnabled: true,
                zoomControlsEnabled: false,
              ),
            ),
          ),

          const SizedBox(height: 12),

          // ── Count label ──────────────────────────────────────────────
          if (!_isLoading && _nearbyShops.isNotEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                children: [
                  const Icon(Icons.store_rounded,
                      size: 14, color: AppColors.primary),
                  const SizedBox(width: 6),
                  Text(
                    '${_nearbyShops.length} shops found nearby',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: isDark
                          ? AppColors.darkTextSecondary
                          : AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),

          const SizedBox(height: 4),

          // ── Shop List ────────────────────────────────────────────────
          Expanded(
            child: _isLoading
                ? const Center(
              child: CircularProgressIndicator(
                  color: AppColors.primary, strokeWidth: 2.5),
            )
                : _nearbyShops.isEmpty
                ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 72,
                    height: 72,
                    decoration: BoxDecoration(
                      color: AppColors.primarySurface,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Icon(Icons.store_outlined,
                        size: 36, color: AppColors.primary),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'No shops found nearby',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: isDark
                          ? AppColors.darkTextPrimary
                          : AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Try searching for a different area',
                    style: TextStyle(
                      fontSize: 13,
                      color: isDark
                          ? AppColors.darkTextSecondary
                          : AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextButton(
                    onPressed: _retryLocationSetup,
                    child: const Text('Try Again'),
                  ),
                ],
              ),
            )
                : FadeTransition(
              opacity: _fadeAnim,
              child: ListView.builder(
                padding:
                const EdgeInsets.fromLTRB(16, 8, 16, 24),
                itemCount: _nearbyShops.length,
                itemBuilder: (_, index) => _ShopCard(
                  shop: _nearbyShops[index],
                  isDark: isDark,
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => ShopDetailsScreen(
                          shop: _nearbyShops[index]),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Shop Card ──────────────────────────────────────────────────────────────────
class _ShopCard extends StatefulWidget {
  final ShopModel shop;
  final VoidCallback onTap;
  final bool isDark;

  const _ShopCard(
      {required this.shop, required this.onTap, required this.isDark});

  @override
  State<_ShopCard> createState() => _ShopCardState();
}

class _ShopCardState extends State<_ShopCard>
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
    _scale = Tween<double>(begin: 1, end: 0.97)
        .animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final shop = widget.shop;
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
          margin: const EdgeInsets.only(bottom: 12),
          decoration: BoxDecoration(
            color: widget.isDark ? AppColors.darkSurface : AppColors.surface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color:
              widget.isDark ? AppColors.darkBorder : AppColors.border,
              width: 1,
            ),
            boxShadow: widget.isDark ? [] : AppColors.subtleShadow,
          ),
          child: Row(
            children: [
              // ── Image ───────────────────────────────────────────────
              ClipRRect(
                borderRadius:
                const BorderRadius.horizontal(left: Radius.circular(20)),
                child: Container(
                  width: 90,
                  height: 90,
                  color: AppColors.primarySurface,
                  child: shop.imageUrl != null
                      ? Image.network(
                    shop.imageUrl!,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => const Icon(
                      Icons.store_rounded,
                      size: 36,
                      color: AppColors.primary,
                    ),
                  )
                      : const Icon(Icons.store_rounded,
                      size: 36, color: AppColors.primary),
                ),
              ),

              // ── Details ─────────────────────────────────────────────
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        shop.name,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: widget.isDark
                              ? AppColors.darkTextPrimary
                              : AppColors.textPrimary,
                          letterSpacing: -0.1,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 3),
                      Text(
                        shop.address,
                        style: TextStyle(
                          fontSize: 11,
                          height: 1.4,
                          color: widget.isDark
                              ? AppColors.darkTextSecondary
                              : AppColors.textSecondary,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          const Icon(Icons.near_me_rounded,
                              size: 12, color: AppColors.primary),
                          const SizedBox(width: 4),
                          Text(
                            '${shop.distance.toStringAsFixed(1)} km',
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: AppColors.primary,
                            ),
                          ),
                          if (shop.rating != null) ...[
                            const SizedBox(width: 10),
                            const Icon(Icons.star_rounded,
                                size: 12, color: AppColors.gold),
                            const SizedBox(width: 3),
                            Text(
                              shop.rating!,
                              style: const TextStyle(
                                  fontSize: 11, fontWeight: FontWeight.w500),
                            ),
                          ],
                          const Spacer(),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: shop.isOpen
                                  ? AppColors.primary.withOpacity(0.12)
                                  : AppColors.error.withOpacity(0.12),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              shop.isOpen ? 'Open' : 'Closed',
                              style: TextStyle(
                                color: shop.isOpen
                                    ? AppColors.primary
                                    : AppColors.error,
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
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
}