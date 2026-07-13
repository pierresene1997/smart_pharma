import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';

import 'network_service.dart';

class RoutingService {
  static Future<List<LatLng>> getRoute({
    required LatLng from,
    required LatLng to,
  }) async {
    final ok = await NetworkService.hasInternet();
    if (!ok) {
      throw Exception("Pas de connexion internet");
    }

    final url = Uri.parse(
      'https://router.project-osrm.org/route/v1/driving/'
          '${from.longitude},${from.latitude};${to.longitude},${to.latitude}'
          '?overview=full&geometries=polyline',
    );

    final res = await http.get(url).timeout(const Duration(seconds: 20));

    if (res.statusCode != 200) {
      throw Exception('OSRM HTTP ${res.statusCode}');
    }

    final jsonMap = jsonDecode(res.body) as Map<String, dynamic>;
    final routes = (jsonMap['routes'] as List?) ?? [];
    if (routes.isEmpty) return [];

    final geometry = (routes.first as Map<String, dynamic>)['geometry'] as String?;
    if (geometry == null || geometry.isEmpty) return [];

    return _decodePolyline(geometry);
  }

  static List<LatLng> _decodePolyline(String encoded) {
    final List<LatLng> points = [];
    int index = 0;
    int lat = 0;
    int lng = 0;

    while (index < encoded.length) {
      int b;
      int shift = 0;
      int result = 0;

      do {
        b = encoded.codeUnitAt(index++) - 63;
        result |= (b & 0x1f) << shift;
        shift += 5;
      } while (b >= 0x20);

      final dlat = ((result & 1) != 0) ? ~(result >> 1) : (result >> 1);
      lat += dlat;

      shift = 0;
      result = 0;

      do {
        b = encoded.codeUnitAt(index++) - 63;
        result |= (b & 0x1f) << shift;
        shift += 5;
      } while (b >= 0x20);

      final dlng = ((result & 1) != 0) ? ~(result >> 1) : (result >> 1);
      lng += dlng;

      points.add(LatLng(lat / 1e5, lng / 1e5));
    }

    return points;
  }
}