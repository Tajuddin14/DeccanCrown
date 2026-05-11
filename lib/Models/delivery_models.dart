class DeliveryCoordinates {
  const DeliveryCoordinates({
    required this.latitude,
    required this.longitude,
  });

  final double latitude;
  final double longitude;
}

class ManualLocationSelection {
  const ManualLocationSelection({
    required this.city,
    required this.locality,
    required this.latitude,
    required this.longitude,
    this.pincode,
  });

  final String city;
  final String locality;
  final double latitude;
  final double longitude;
  final String? pincode;
}

class DeliveryAvailability {
  const DeliveryAvailability({
    required this.city,
    required this.locality,
    required this.zone,
    required this.zoneId,
    required this.isServiceable,
    required this.deliveryCharge,
    required this.eta,
    required this.message,
    required this.checkedAt,
    required this.fromCache,
  });

  final String city;
  final String locality;
  final String zone;
  final String zoneId;
  final bool isServiceable;
  final double deliveryCharge;
  final String eta;
  final String message;
  final DateTime checkedAt;
  final bool fromCache;

  String get areaLabel => locality.isNotEmpty ? locality : zone;

  Map<String, dynamic> toJson() => {
        'city': city,
        'locality': locality,
        'zone': zone,
        'zoneId': zoneId,
        'isServiceable': isServiceable,
        'deliveryCharge': deliveryCharge,
        'eta': eta,
        'message': message,
        'checkedAt': checkedAt.toIso8601String(),
      };

  factory DeliveryAvailability.fromJson(
    Map<String, dynamic> json, {
    bool fromCache = true,
  }) {
    return DeliveryAvailability(
      city: (json['city'] ?? '').toString(),
      locality: (json['locality'] ?? '').toString(),
      zone: (json['zone'] ?? '').toString(),
      zoneId: (json['zoneId'] ?? '').toString(),
      isServiceable: json['isServiceable'] == true,
      deliveryCharge:
          double.tryParse((json['deliveryCharge'] ?? 0).toString()) ?? 0,
      eta: (json['eta'] ?? '').toString(),
      message: (json['message'] ?? '').toString(),
      checkedAt: DateTime.tryParse((json['checkedAt'] ?? '').toString()) ??
          DateTime.fromMillisecondsSinceEpoch(0),
      fromCache: fromCache,
    );
  }
}

class RestaurantSummary {
  const RestaurantSummary({
    required this.id,
    required this.name,
    required this.rating,
    required this.prepTimeMinutes,
    required this.zonesServed,
    required this.imageUrl,
    required this.cuisines,
  });

  final String id;
  final String name;
  final double rating;
  final int prepTimeMinutes;
  final List<String> zonesServed;
  final String imageUrl;
  final List<String> cuisines;

  factory RestaurantSummary.fromJson(Map<String, dynamic> json) {
    return RestaurantSummary(
      id: (json['id'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      rating: double.tryParse((json['rating'] ?? 0).toString()) ?? 0,
      prepTimeMinutes:
          int.tryParse((json['prepTimeMinutes'] ?? 0).toString()) ?? 0,
      zonesServed: ((json['zonesServed'] as List?) ?? const [])
          .map((item) => item.toString())
          .toList(),
      imageUrl: (json['imageUrl'] ?? '').toString(),
      cuisines: ((json['cuisines'] as List?) ?? const [])
          .map((item) => item.toString())
          .toList(),
    );
  }
}
