class WeatherModel {
  final String cityName;
  final double temperature;
  final double feelsLike;
  final String condition;
  final String iconCode;
  final int humidity;
  final double windSpeed;
  final DateTime lastUpdated;

  WeatherModel({
    required this.cityName,
    required this.temperature,
    required this.feelsLike,
    required this.condition,
    required this.iconCode,
    required this.humidity,
    required this.windSpeed,
    required this.lastUpdated,
  });

  factory WeatherModel.fromJson(Map<String, dynamic> json) {
    return WeatherModel(
      cityName: json['name'] ?? 'Unknown',
      temperature: (json['main']['temp'] as num).toDouble(),
      feelsLike: (json['main']['feels_like'] as num).toDouble(),
      condition: json['weather'][0]['description'] ?? 'No data',
      iconCode: json['weather'][0]['icon'] ?? '01d',
      humidity: json['main']['humidity'] ?? 0,
      windSpeed: (json['wind']['speed'] as num).toDouble(),
      lastUpdated: DateTime.now(),
    );
  }

  // Add this method for saving to cache
  Map<String, dynamic> toJson() {
    return {
      'cityName': cityName,
      'temperature': temperature,
      'feelsLike': feelsLike,
      'condition': condition,
      'iconCode': iconCode,
      'humidity': humidity,
      'windSpeed': windSpeed,
      'lastUpdated': lastUpdated.toIso8601String(),
    };
  }

  // Add this factory for loading from cache
  factory WeatherModel.fromCache(Map<String, dynamic> json) {
    return WeatherModel(
      cityName: json['cityName'] ?? 'Unknown',
      temperature: json['temperature']?.toDouble() ?? 0.0,
      feelsLike: json['feelsLike']?.toDouble() ?? 0.0,
      condition: json['condition'] ?? 'No data',
      iconCode: json['iconCode'] ?? '01d',
      humidity: json['humidity'] ?? 0,
      windSpeed: json['windSpeed']?.toDouble() ?? 0.0,
      lastUpdated: DateTime.parse(json['lastUpdated']),
    );
  }

  String get iconUrl => 'https://openweathermap.org/img/wn/$iconCode@2x.png';

  String get formattedTemperature => '${temperature.round()}°C';

  String get formattedFeelsLike => 'Feels like ${feelsLike.round()}°C';

  String get capitalizedCondition {
    return condition.split(' ').map((word) {
      if (word.isEmpty) return word;
      return word[0].toUpperCase() + word.substring(1);
    }).join(' ');
  }

  // Check if data is stale (older than 30 minutes)
  bool get isStale {
    final difference = DateTime.now().difference(lastUpdated);
    return difference.inMinutes > 30; // Cache valid for 30 minutes
  }
}