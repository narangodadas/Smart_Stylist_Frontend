import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/weather_model.dart';

class WeatherService {
  // Your OpenWeatherMap API key
  static const String apiKey = 'c04c8a67a309d6d15ac9985f6db2abb9';
  static const String baseUrl = 'https://api.openweathermap.org/data/2.5/weather';

  // Cache keys
  static const String CACHE_KEY_WEATHER = 'cached_weather';
  static const String CACHE_KEY_TIMESTAMP = 'weather_timestamp';

  // Cache duration in minutes
  static const int CACHE_DURATION_MINUTES = 30;

  SharedPreferences? _prefs;

  // Initialize SharedPreferences
  Future<void> _initPrefs() async {
    _prefs ??= await SharedPreferences.getInstance();
  }

  // Check if location services are enabled
  Future<bool> isLocationServiceEnabled() async {
    return await Geolocator.isLocationServiceEnabled();
  }

  // Check location permission status
  Future<LocationPermission> checkPermission() async {
    return await Geolocator.checkPermission();
  }

  // Request location permission
  Future<LocationPermission> requestPermission() async {
    return await Geolocator.requestPermission();
  }

  // Get current position with permission handling
  Future<Position> getCurrentPosition() async {
    try {
      // Check if location services are enabled
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        throw Exception('location_services_disabled');
      }

      // Check permission
      LocationPermission permission = await Geolocator.checkPermission();

      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          throw Exception('permission_denied');
        }
      }

      if (permission == LocationPermission.deniedForever) {
        throw Exception('permission_permanently_denied');
      }

      // Get position with timeout
      return await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.medium,
        timeLimit: const Duration(seconds: 10),
      );
    } catch (e) {
      rethrow;
    }
  }

  // Check if cached weather is still valid
  Future<bool> isCacheValid() async {
    await _initPrefs();

    String? timestamp = _prefs?.getString(CACHE_KEY_TIMESTAMP);
    if (timestamp == null) return false;

    try {
      DateTime cachedTime = DateTime.parse(timestamp);
      Duration difference = DateTime.now().difference(cachedTime);
      return difference.inMinutes < CACHE_DURATION_MINUTES;
    } catch (e) {
      return false;
    }
  }

  // Get cached weather data
  Future<WeatherModel?> getCachedWeather() async {
    await _initPrefs();

    String? cachedData = _prefs?.getString(CACHE_KEY_WEATHER);
    if (cachedData == null) return null;

    try {
      Map<String, dynamic> json = jsonDecode(cachedData);
      return WeatherModel.fromCache(json);
    } catch (e) {
      return null;
    }
  }

  // Save weather data to cache
  Future<void> saveToCache(WeatherModel weather) async {
    await _initPrefs();

    await _prefs?.setString(CACHE_KEY_WEATHER, jsonEncode(weather.toJson()));
    await _prefs?.setString(CACHE_KEY_TIMESTAMP, DateTime.now().toIso8601String());
  }

  // Clear cache (useful for testing)
  Future<void> clearCache() async {
    await _initPrefs();
    await _prefs?.remove(CACHE_KEY_WEATHER);
    await _prefs?.remove(CACHE_KEY_TIMESTAMP);
  }

  // Get weather data with automatic cache management
  Future<WeatherModel> getWeather({bool forceRefresh = false}) async {
    // First, try to get cached data
    WeatherModel? cachedWeather = await getCachedWeather();
    bool cacheValid = await isCacheValid();

    // If cache is valid and not forcing refresh, return cached data
    if (!forceRefresh && cacheValid && cachedWeather != null) {
      print('✅ Using cached weather data (age: ${DateTime.now().difference(cachedWeather.lastUpdated).inMinutes} minutes old)');
      return cachedWeather;
    }

    // Cache is expired or forcing refresh, try to fetch fresh data
    try {
      print('🌤️ Attempting to fetch fresh weather data from API...');

      // Get current location
      Position position = await getCurrentPosition();

      // Make API call with timeout
      final response = await http.get(
        Uri.parse(
          '$baseUrl?lat=${position.latitude}&lon=${position.longitude}&units=metric&appid=$apiKey',
        ),
      ).timeout(
        const Duration(seconds: 15),
        onTimeout: () {
          throw Exception('connection_timeout');
        },
      );

      if (response.statusCode == 200) {
        WeatherModel freshWeather = WeatherModel.fromJson(json.decode(response.body));

        // Save to cache
        await saveToCache(freshWeather);
        print('✅ Weather data refreshed and cached at ${DateTime.now().toLocal()}');

        return freshWeather;
      } else {
        print('⚠️ API returned error: ${response.statusCode}');
        throw Exception('weather_api_error_${response.statusCode}');
      }
    } catch (e) {
      print('⚠️ API failed: $e');

      // If we have cached data (even if expired), return it as fallback
      if (cachedWeather != null) {
        print('⚠️ Using expired cached data as fallback (age: ${DateTime.now().difference(cachedWeather.lastUpdated).inMinutes} minutes old)');
        return cachedWeather;
      }

      // No cached data available, rethrow the error
      rethrow;
    }
  }

  // Legacy method for backward compatibility
  Future<WeatherModel> getCurrentWeather() async {
    return getWeather(forceRefresh: false);
  }
}