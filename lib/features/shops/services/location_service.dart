import 'package:geolocator/geolocator.dart';

class LocationService {
  static const Duration _freshPositionMaxAge = Duration(minutes: 5);

  static Future<Position> getCurrentLocation() async {
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      throw Exception(
        'Location services are disabled. Please enable location services.',
      );
    }

    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        throw Exception(
          'Location permission is required to find nearby shops.',
        );
      }
    }

    if (permission == LocationPermission.deniedForever) {
      throw Exception(
        'Location permission is permanently denied. Please enable it from settings.',
      );
    }

    final lastKnown = await Geolocator.getLastKnownPosition();
    if (lastKnown != null && _isRecentEnough(lastKnown)) {
      return lastKnown;
    }

    const accuracyLevels = [
      LocationAccuracy.medium,
      LocationAccuracy.low,
    ];

    Object? lastError;
    for (final accuracy in accuracyLevels) {
      try {
        return await Geolocator.getCurrentPosition(
          locationSettings: LocationSettings(
            accuracy: accuracy,
            timeLimit: const Duration(seconds: 25),
          ),
        );
      } catch (e) {
        lastError = e;
      }
    }

    if (lastKnown != null) {
      return lastKnown;
    }

    throw Exception(
      'Failed to get current location: ${lastError ?? 'Unknown error'}',
    );
  }

  static bool _isRecentEnough(Position position) {
    final age = DateTime.now().difference(position.timestamp);
    return age <= _freshPositionMaxAge;
  }

  static Future<bool> isLocationServiceEnabled() async {
    return Geolocator.isLocationServiceEnabled();
  }

  static Future<LocationPermission> checkPermission() async {
    return Geolocator.checkPermission();
  }

  static Future<void> openAppSettings() async {
    await Geolocator.openAppSettings();
  }

  static Future<void> openLocationSettings() async {
    await Geolocator.openLocationSettings();
  }
}
