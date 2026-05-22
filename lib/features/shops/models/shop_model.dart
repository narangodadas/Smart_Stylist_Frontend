class ShopModel {
  final String id;
  final String name;
  final String address;
  final double latitude;
  final double longitude;
  final double distance;
  final String? imageUrl;
  final String? rating;
  final bool isOpen;

  ShopModel({
    required this.id,
    required this.name,
    required this.address,
    required this.latitude,
    required this.longitude,
    required this.distance,
    this.imageUrl,
    this.rating,
    this.isOpen = true,
  });

  factory ShopModel.fromJson(Map<String, dynamic> json) {
    // Check if photos exist
    String? photoUrl;
    if (json['photos'] != null && json['photos'].isNotEmpty) {
      photoUrl = 'https://maps.googleapis.com/maps/api/place/photo'
          '?maxwidth=400'
          '&photo_reference=${json['photos'][0]['photo_reference']}'
          '&key=AIzaSyD69PogBu9W2jCuaMc3p1XyMrVqdeEs1Ak';
    }

    return ShopModel(
      id: json['place_id'] ?? '',
      name: json['name'] ?? 'Unknown Shop',
      address: json['vicinity'] ?? json['formatted_address'] ?? 'No address',
      latitude: json['geometry']['location']['lat'] ?? 0.0,
      longitude: json['geometry']['location']['lng'] ?? 0.0,
      distance: json['distance']?.toDouble() ?? 0.0,
      imageUrl: photoUrl,
      rating: json['rating']?.toString(),
      isOpen: json['opening_hours']?['open_now'] ?? true,
    );
  }
}