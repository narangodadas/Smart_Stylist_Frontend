// features/home/widgets/weather_widget.dart
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:geolocator/geolocator.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/widgets/app_snackbar.dart';
import '../models/weather_model.dart';
import '../services/weather_service.dart';

class WeatherWidget extends StatefulWidget {
  const WeatherWidget({Key? key}) : super(key: key);

  @override
  State<WeatherWidget> createState() => _WeatherWidgetState();
}

class _WeatherWidgetState extends State<WeatherWidget>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  final WeatherService _weatherService = WeatherService();
  WeatherModel? _weather;
  bool _isLoading = true;
  String? _error;
  bool _isDialogShowing = false;
  Timer? _autoRefreshTimer;

  late final AnimationController _shimmerController;
  late final Animation<double> _shimmerAnim;

  static const int _refreshMinutes = 30;

  @override
  void initState() {
    super.initState();

    _shimmerController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat(reverse: true);

    _shimmerAnim = CurvedAnimation(
      parent: _shimmerController,
      curve: Curves.easeInOut,
    );

    WidgetsBinding.instance.addObserver(this);

    // ✅ Defer context-dependent work to post-frame
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkAndLoadWeather();
      _startAutoRefreshTimer();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _autoRefreshTimer?.cancel();
    _shimmerController.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _handleAppResumed();
    }
  }

  Future<void> _handleAppResumed() async {
    if (!_isDialogShowing || !mounted) return;

    final enabled = await _weatherService.isLocationServiceEnabled();
    if (!enabled) return;

    if (await _isLocationPermissionGranted()) {
      _dismissPermissionDialog();
      await _loadWeather();
    }
  }

  void _dismissPermissionDialog() {
    if (!mounted) return;
    if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    }
    _isDialogShowing = false;
  }

  Future<bool> _isLocationPermissionGranted() async {
    final permission = await _weatherService.checkPermission();
    return permission == LocationPermission.always ||
        permission == LocationPermission.whileInUse;
  }

  void _startAutoRefreshTimer() {
    _autoRefreshTimer?.cancel();
    _autoRefreshTimer = Timer.periodic(
      Duration(minutes: _refreshMinutes),
          (_) => _refreshWeatherInBackground(),
    );
  }

  Future<void> _refreshWeatherInBackground() async {
    try {
      final enabled = await _weatherService.isLocationServiceEnabled();
      if (!enabled) return;

      final permission = await _weatherService.checkPermission();
      if (permission == LocationPermission.always ||
          permission == LocationPermission.whileInUse) {
        final fresh = await _weatherService.getWeather(forceRefresh: true);
        if (mounted) {
          setState(() => _weather = fresh);
          _showSnack(
            'Weather updated at ${DateFormat('h:mm a').format(fresh.lastUpdated)}',
          );
        }
      }
    } catch (_) {}
  }

  Future<void> _checkAndLoadWeather() async {
    if (!mounted) return;
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final enabled = await _weatherService.isLocationServiceEnabled();
      if (!enabled) {
        await _showLocationDialog(
          icon: Icons.location_off_rounded,
          iconColor: AppColors.gold,
          title: 'Location Services Disabled',
          message:
          'Enable location services to get accurate weather for your area.',
          confirmLabel: 'Open Settings',
          onConfirm: () async {
            await Geolocator.openLocationSettings();
            Future.delayed(const Duration(seconds: 1), _checkAndLoadWeather);
          },
        );
        return;
      }

      final permission = await _weatherService.checkPermission();
      if (permission == LocationPermission.denied) {
        await _showLocationDialog(
          icon: Icons.location_on_rounded,
          iconColor: AppColors.primary,
          title: 'Location Permission',
          message:
          'SmartStylist needs your location to show accurate weather for outfit planning.',
          confirmLabel: 'Allow',
          onConfirm: () async {
            final granted = await _weatherService.requestPermission();
            if (await _isLocationPermissionGranted()) {
              _dismissPermissionDialog();
              await _loadWeather();
            } else if (granted == LocationPermission.deniedForever) {
              _dismissPermissionDialog();
              await _fallbackToCached('Location permission required');
            } else {
              _dismissPermissionDialog();
              await _fallbackToCached('Location permission required');
            }
          },
        );
        return;
      } else if (permission == LocationPermission.deniedForever) {
        await _showLocationDialog(
          icon: Icons.settings_outlined,
          iconColor: AppColors.primary,
          title: 'Permission Required',
          message:
          'Location permission is permanently denied. Enable it from app settings.',
          confirmLabel: 'Open Settings',
          onConfirm: () async {
            await Geolocator.openAppSettings();
          },
        );
        if (await _isLocationPermissionGranted()) {
          _dismissPermissionDialog();
          await _loadWeather();
        } else {
          await _fallbackToCached(null);
        }
      } else {
        await _loadWeather();
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = 'Unable to load weather data';
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _showLocationDialog({
    required IconData icon,
    required Color iconColor,
    required String title,
    required String message,
    required String confirmLabel,
    required Future<void> Function() onConfirm,
  }) async {
    if (_isDialogShowing || !mounted) return;
    _isDialogShowing = true;

    final isDark = Theme.of(context).brightness == Brightness.dark;

    await showGeneralDialog(
      context: context,
      barrierDismissible: false,
      barrierLabel: 'Dismiss',
      barrierColor: Colors.black54,
      transitionDuration: const Duration(milliseconds: 280),
      pageBuilder: (_, __, ___) => _WeatherPermissionDialog(
        icon: icon,
        iconColor: iconColor,
        title: title,
        message: message,
        confirmLabel: confirmLabel,
        isDark: isDark,
        onConfirm: onConfirm,
        onDismiss: () async => await _fallbackToCached(null),
      ),
      transitionBuilder: (_, anim, __, child) => ScaleTransition(
        scale: CurvedAnimation(parent: anim, curve: Curves.easeOutBack),
        child: FadeTransition(opacity: anim, child: child),
      ),
    );

    _isDialogShowing = false;
  }

  Future<void> _fallbackToCached(String? errorFallback) async {
    final cached = await _weatherService.getCachedWeather();
    if (mounted) {
      setState(() {
        if (cached != null) {
          _weather = cached;
          _error = null;
        } else {
          _error = errorFallback ?? 'Enable location to see weather';
        }
        _isLoading = false;
      });
    }
  }

  Future<void> _loadWeather() async {
    if (!mounted) return;
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final weather = await _weatherService.getWeather(forceRefresh: false);
      if (mounted) setState(() { _weather = weather; _isLoading = false; });

      final valid = await _weatherService.isCacheValid();
      if (!valid && mounted) {
        _showSnack(
          'Showing cached weather. Next update in $_refreshMinutes min.',
          isWarning: true,
        );
      }
    } catch (e) {
      final errorMessage = _parseError(e.toString());
      final cached = await _weatherService.getCachedWeather();
      if (mounted) {
        setState(() {
          _weather = cached;
          _error = cached == null ? errorMessage : null;
          _isLoading = false;
        });
      }

      if (e.toString().contains('location_services_disabled')) {
        await _checkAndLoadWeather();
      } else if (e.toString().contains('permission_denied')) {
        await _checkAndLoadWeather();
      }
    }
  }

  String _parseError(String raw) {
    if (raw.contains('location_services_disabled')) {
      return 'Please enable location services';
    }
    if (raw.contains('permission_denied')) return 'Location permission needed';
    if (raw.contains('weather_api_error')) {
      return 'Weather service temporarily unavailable';
    }
    if (raw.contains('connection_timeout')) {
      return 'Connection timeout. Check your internet';
    }
    return 'Unable to load weather';
  }

  void _showSnack(String msg, {bool isWarning = false}) {
    AppSnackbar.show(context, msg, isWarning: isWarning);
  }

  // ── Weather theming ─────────────────────────────────────────────────────────

  _WeatherTheme get _weatherTheme {
    if (_weather == null) return _WeatherTheme.defaultTheme;
    final c = _weather!.condition.toLowerCase();
    if (c.contains('rain') || c.contains('drizzle')) {
      return _WeatherTheme(
        gradientStart: const Color(0xFF1565C0),
        gradientEnd: const Color(0xFF0D47A1),
        icon: Icons.grain_rounded,
      );
    }
    if (c.contains('cloud') || c.contains('overcast')) {
      return _WeatherTheme(
        gradientStart: const Color(0xFF546E7A),
        gradientEnd: const Color(0xFF263238),
        icon: Icons.cloud_rounded,
      );
    }
    if (c.contains('sun') || c.contains('clear')) {
      return _WeatherTheme(
        gradientStart: const Color(0xFFE65100),
        gradientEnd: const Color(0xFFBF360C),
        icon: Icons.wb_sunny_rounded,
      );
    }
    if (c.contains('snow')) {
      return _WeatherTheme(
        gradientStart: const Color(0xFF4FC3F7),
        gradientEnd: const Color(0xFF0277BD),
        icon: Icons.ac_unit_rounded,
      );
    }
    if (c.contains('thunder') || c.contains('storm')) {
      return _WeatherTheme(
        gradientStart: const Color(0xFF4A148C),
        gradientEnd: const Color(0xFF1A237E),
        icon: Icons.flash_on_rounded,
      );
    }
    return _WeatherTheme.defaultTheme;
  }

  // ── Build ───────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: (_isLoading || _error != null)
                ? Colors.black.withOpacity(0.06)
                : _weatherTheme.gradientStart.withOpacity(0.4),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: _isLoading
            ? _buildSkeleton(isDark)
            : _error != null
            ? _buildError(isDark)
            : _buildWeather(isDark),
      ),
    );
  }

  // ── Skeleton loader ─────────────────────────────────────────────────────────

  Widget _buildSkeleton(bool isDark) {
    return AnimatedBuilder(
      animation: _shimmerAnim,
      builder: (_, __) {
        final opacity = 0.06 + (_shimmerAnim.value * 0.08);
        return Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: isDark ? AppColors.darkSurface : AppColors.surface,
            border: Border.all(
              color: isDark ? AppColors.darkBorder : AppColors.border,
              width: 1,
            ),
          ),
          child: Column(
            children: [
              Row(
                children: [
                  _Bone(width: 70, height: 70, radius: 16, opacity: opacity,
                      isDark: isDark),
                  const SizedBox(width: 14),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _Bone(width: 80, height: 36, radius: 8, opacity: opacity,
                          isDark: isDark),
                      const SizedBox(height: 6),
                      _Bone(width: 60, height: 14, radius: 6, opacity: opacity,
                          isDark: isDark),
                    ],
                  ),
                  const Spacer(),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      _Bone(width: 90, height: 14, radius: 6, opacity: opacity,
                          isDark: isDark),
                      const SizedBox(height: 6),
                      _Bone(width: 70, height: 12, radius: 5, opacity: opacity,
                          isDark: isDark),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 16),
              _Bone(width: double.infinity, height: 52, radius: 14,
                  opacity: opacity, isDark: isDark),
            ],
          ),
        );
      },
    );
  }

  // ── Error state ─────────────────────────────────────────────────────────────

  Widget _buildError(bool isDark) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurface : AppColors.surface,
        border: Border.all(
          color: AppColors.error.withOpacity(0.3),
          width: 1,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: AppColors.error.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(Icons.cloud_off_rounded,
                color: AppColors.error, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Weather Unavailable',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color:
                    isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  _error!,
                  style: TextStyle(
                    fontSize: 11,
                    color: isDark
                        ? AppColors.darkTextSecondary
                        : AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          GestureDetector(
            onTap: _checkAndLoadWeather,
            child: Container(
              padding:
              const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
              decoration: BoxDecoration(
                color: AppColors.error.withOpacity(0.1),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                    color: AppColors.error.withOpacity(0.3), width: 1),
              ),
              child: const Text(
                'Retry',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: AppColors.error,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── Main weather card ───────────────────────────────────────────────────────

  Widget _buildWeather(bool isDark) {
    final theme = _weatherTheme;
    final w = _weather!;

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [theme.gradientStart, theme.gradientEnd],
          stops: const [0.0, 1.0],
        ),
      ),
      child: Stack(
        children: [
          // ── Decorative circle bg ─────────────────────────────────────
          Positioned(
            top: -30,
            right: -20,
            child: Container(
              width: 130,
              height: 130,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withOpacity(0.06),
              ),
            ),
          ),
          Positioned(
            bottom: -20,
            left: -10,
            child: Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withOpacity(0.04),
              ),
            ),
          ),

          // ── Content ──────────────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ── Top row: location + update time ───────────────────
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.18),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.location_on_rounded,
                              color: Colors.white, size: 11),
                          const SizedBox(width: 4),
                          Text(
                            w.cityName,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Spacer(),
                    GestureDetector(
                      onTap: _checkAndLoadWeather,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.14),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.refresh_rounded,
                                color: Colors.white70, size: 11),
                            const SizedBox(width: 4),
                            Text(
                              DateFormat('h:mm a').format(w.lastUpdated),
                              style: const TextStyle(
                                color: Colors.white70,
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 16),

                // ── Main row: icon + temp + condition ─────────────────
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    // Weather icon
                    Container(
                      width: 72,
                      height: 72,
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.15),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(20),
                        child: Image.network(
                          w.iconUrl,
                          width: 72,
                          height: 72,
                          fit: BoxFit.contain,
                          errorBuilder: (_, __, ___) => Icon(
                            theme.icon,
                            color: Colors.white,
                            size: 36,
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(width: 16),

                    // Temperature + condition
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          w.formattedTemperature,
                          style: const TextStyle(
                            fontSize: 42,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                            height: 1.0,
                            letterSpacing: -1,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          w.capitalizedCondition,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                            color: Colors.white.withOpacity(0.85),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          w.formattedFeelsLike,
                          style: TextStyle(
                            fontSize: 11,
                            color: Colors.white.withOpacity(0.65),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),

                const SizedBox(height: 16),

                // ── Details row ───────────────────────────────────────
                Container(
                  padding: const EdgeInsets.symmetric(
                      vertical: 12, horizontal: 16),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.13),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: Colors.white.withOpacity(0.12),
                      width: 1,
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      _DetailPill(
                        icon: Icons.water_drop_rounded,
                        value: '${w.humidity}%',
                        label: 'Humidity',
                      ),
                      _VerticalDivider(),
                      _DetailPill(
                        icon: Icons.air_rounded,
                        value:
                        '${w.windSpeed.toStringAsFixed(1)} km/h',
                        label: 'Wind',
                      ),
                      _VerticalDivider(),
                      _DetailPill(
                        icon: Icons.thermostat_rounded,
                        value: w.formattedTemperature,
                        label: 'Temp',
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ── Weather Theme ──────────────────────────────────────────────────────────────
class _WeatherTheme {
  final Color gradientStart;
  final Color gradientEnd;
  final IconData icon;

  const _WeatherTheme({
    required this.gradientStart,
    required this.gradientEnd,
    required this.icon,
  });

  static const defaultTheme = _WeatherTheme(
    gradientStart: AppColors.primary,
    gradientEnd: AppColors.primaryDark,
    icon: Icons.wb_cloudy_rounded,
  );
}

// ── Skeleton Bone ──────────────────────────────────────────────────────────────
class _Bone extends StatelessWidget {
  final double width;
  final double height;
  final double radius;
  final double opacity;
  final bool isDark;

  const _Bone({
    required this.width,
    required this.height,
    required this.radius,
    required this.opacity,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: (isDark ? Colors.white : Colors.black).withOpacity(opacity),
        borderRadius: BorderRadius.circular(radius),
      ),
    );
  }
}

// ── Detail Pill ────────────────────────────────────────────────────────────────
class _DetailPill extends StatelessWidget {
  final IconData icon;
  final String value;
  final String label;

  const _DetailPill({
    required this.icon,
    required this.value,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Icon(icon, color: Colors.white, size: 15),
          const SizedBox(height: 4),
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: TextStyle(
              color: Colors.white.withOpacity(0.7),
              fontSize: 10,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

// ── Vertical Divider ───────────────────────────────────────────────────────────
class _VerticalDivider extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      width: 1,
      height: 36,
      color: Colors.white.withOpacity(0.2),
    );
  }
}

// ── Permission Dialog ─────────────────────────────────────────────────────────
class _WeatherPermissionDialog extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String title;
  final String message;
  final String confirmLabel;
  final bool isDark;
  final Future<void> Function() onConfirm;
  final Future<void> Function() onDismiss;

  const _WeatherPermissionDialog({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.message,
    required this.confirmLabel,
    required this.isDark,
    required this.onConfirm,
    required this.onDismiss,
  });

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: isDark ? AppColors.darkSurface : AppColors.surface,
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      insetPadding: const EdgeInsets.symmetric(horizontal: 28),
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: iconColor.withOpacity(0.12),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: iconColor, size: 30),
            ),
            const SizedBox(height: 18),
            Text(
              title,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                letterSpacing: -0.3,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                height: 1.6,
                color: isDark
                    ? AppColors.darkTextSecondary
                    : AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: GestureDetector(
                    onTap: () {
                      Navigator.of(context).pop();
                      onDismiss();
                    },
                    child: Container(
                      height: 48,
                      decoration: BoxDecoration(
                        color: isDark
                            ? AppColors.darkSurfaceVariant
                            : AppColors.surfaceVariant,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: isDark
                              ? AppColors.darkBorder
                              : AppColors.border,
                          width: 1,
                        ),
                      ),
                      child: Center(
                        child: Text(
                          'Not Now',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: isDark
                                ? AppColors.darkTextSecondary
                                : AppColors.textSecondary,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: GestureDetector(
                    onTap: () async {
                      await onConfirm();
                    },
                    child: Container(
                      height: 48,
                      decoration: BoxDecoration(
                        gradient: AppColors.primaryGradient,
                        borderRadius: BorderRadius.circular(14),
                        boxShadow: AppColors.buttonShadow,
                      ),
                      child: Center(
                        child: Text(
                          confirmLabel,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}