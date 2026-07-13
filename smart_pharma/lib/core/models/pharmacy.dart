class Pharmacy {
  final String id;
  final String name;
  final String address;
  final String phone;
  final String horaires;
  final String gardeType;
  final double latitude;
  final double longitude;
  final double distance;

  Pharmacy({
    required this.id,
    required this.name,
    required this.address,
    required this.phone,
    required this.horaires,
    required this.gardeType,
    required this.latitude,
    required this.longitude,
    required this.distance,
  });

  factory Pharmacy.fromMap(Map<String, dynamic> map) {
    final dynamic rawLat = map['latitude'] ?? map['lat'] ?? 0.0;
    final dynamic rawLng = map['longitude'] ?? map['lng'] ?? 0.0;
    final dynamic rawDistance = map['distance'] ?? 0.0;

    return Pharmacy(
      id: (map['id'] ?? '').toString(),
      name: (map['name'] ?? '').toString(),
      address: (map['address'] ?? '').toString(),
      phone: (map['phone'] ?? '').toString(),
      horaires: (map['horaires'] ?? '').toString(),
      gardeType: (map['gardeType'] ?? '').toString(),
      latitude: double.tryParse(rawLat.toString().replaceAll(',', '.')) ?? 0.0,
      longitude: double.tryParse(rawLng.toString().replaceAll(',', '.')) ?? 0.0,
      distance:
      double.tryParse(rawDistance.toString().replaceAll(',', '.')) ?? 0.0,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'address': address,
      'phone': phone,
      'horaires': horaires,
      'gardeType': gardeType,
      'latitude': latitude,
      'longitude': longitude,
      'lat': latitude,
      'lng': longitude,
      'distance': distance,
    };
  }

  Pharmacy copyWith({
    String? id,
    String? name,
    String? address,
    String? phone,
    String? horaires,
    String? gardeType,
    double? latitude,
    double? longitude,
    double? distance,
  }) {
    return Pharmacy(
      id: id ?? this.id,
      name: name ?? this.name,
      address: address ?? this.address,
      phone: phone ?? this.phone,
      horaires: horaires ?? this.horaires,
      gardeType: gardeType ?? this.gardeType,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      distance: distance ?? this.distance,
    );
  }
}