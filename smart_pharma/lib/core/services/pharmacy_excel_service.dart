import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:latlong2/latlong.dart';

import '../models/pharmacy.dart';

class PharmacyExcelService {
  static Future<List<Pharmacy>> loadPharmacies(LatLng userPosition) async {
    final QuerySnapshot<Map<String, dynamic>> snapshot =
    await FirebaseFirestore.instance
        .collection('pharmacies')
        .where('status', isEqualTo: 'active')
        .get();

    final List<Pharmacy> pharmacies = [];

    for (final doc in snapshot.docs) {
      final Map<String, dynamic> data = doc.data();

      final String name = (data['name'] ?? '').toString().trim();
      final String address = (data['address'] ?? '').toString().trim();
      final String phone = (data['phone'] ?? '').toString().trim();
      final String gardeType = (data['gardeType'] ?? '').toString().trim();
      final String horaires = (data['horaires'] ?? '').toString().trim();

      final double latitude = _parseDouble(data['lat'] ?? data['latitude']);
      final double longitude = _parseDouble(data['lng'] ?? data['longitude']);

      if (name.isEmpty || latitude == 0.0 || longitude == 0.0) {
        continue;
      }

      final double distance = _calculateDistance(
        userPosition.latitude,
        userPosition.longitude,
        latitude,
        longitude,
      );

      pharmacies.add(
        Pharmacy(
          id: doc.id,
          name: name,
          address: address,
          phone: phone,
          horaires: horaires,
          gardeType: gardeType,
          latitude: latitude,
          longitude: longitude,
          distance: distance,
        ),
      );
    }

    pharmacies.sort((a, b) => a.distance.compareTo(b.distance));

    return pharmacies.take(10).toList();
  }

  static double _parseDouble(dynamic value) {
    if (value == null) return 0.0;
    return double.tryParse(value.toString().replaceAll(',', '.')) ?? 0.0;
  }

  static double _calculateDistance(
      double lat1,
      double lon1,
      double lat2,
      double lon2,
      ) {
    const double r = 6371.0;

    final double dLat = _deg2rad(lat2 - lat1);
    final double dLon = _deg2rad(lon2 - lon1);

    final double a = sin(dLat / 2) * sin(dLat / 2) +
        cos(_deg2rad(lat1)) *
            cos(_deg2rad(lat2)) *
            sin(dLon / 2) *
            sin(dLon / 2);

    final double c = 2 * atan2(sqrt(a), sqrt(1 - a));
    return r * c;
  }

  static double _deg2rad(double deg) => deg * (pi / 180.0);
}