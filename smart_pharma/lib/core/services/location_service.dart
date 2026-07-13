import 'package:geolocator/geolocator.dart';

class LocationService {
  /// - allowFallback=true : si GPS indisponible => retourne Dakar Plateau
  /// - allowFallback=false : si GPS indisponible => retourne null
  /// - openSettingsIfDisabled=true : propose d’ouvrir les paramètres localisation si GPS OFF
  Future<Position?> getCurrentLocation({
    bool allowFallback = true,
    bool openSettingsIfDisabled = true,
  }) async {
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        if (openSettingsIfDisabled) {
          await Geolocator.openLocationSettings();
        }
        return allowFallback ? _fallbackDakar() : null;
      }

      var permission = await Geolocator.checkPermission();

      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        return allowFallback ? _fallbackDakar() : null;
      }

      final pos = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      ).timeout(const Duration(seconds: 7));

      return pos;
    } catch (_) {
      return allowFallback ? _fallbackDakar() : null;
    }
  }

  Position _fallbackDakar() {
    return Position(
      latitude: 14.6700,
      longitude: -17.4370,
      timestamp: DateTime.now(),
      accuracy: 50,
      altitude: 0,
      heading: 0,
      speed: 0,
      speedAccuracy: 0,
      altitudeAccuracy: 0,
      headingAccuracy: 0,
      isMocked: false,
    );
  }
}