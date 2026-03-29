import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

class LocationService {
  static const double defaultRadiusKm = 30.0;

  /// Check if location services are enabled and permissions granted.
  /// Returns the current position or null if unavailable.
  static Future<Position?> getCurrentPosition() async {
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      return null;
    }

    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        return null;
      }
    }

    if (permission == LocationPermission.deniedForever) {
      return null;
    }

    try {
      return await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 10),
        ),
      );
    } catch (e) {
      return null;
    }
  }

  /// Calculate the distance in km between two coordinates using Haversine.
  static double distanceKm(
      double lat1, double lng1, double lat2, double lng2) {
    const Distance distance = Distance();
    final meters = distance.as(
      LengthUnit.Meter,
      LatLng(lat1, lng1),
      LatLng(lat2, lng2),
    );
    return meters / 1000.0;
  }

  /// Check if a location is within radius (in km) of another location.
  static bool isWithinRadius(
    double userLat,
    double userLng,
    double targetLat,
    double targetLng, {
    double radiusKm = defaultRadiusKm,
  }) {
    return distanceKm(userLat, userLng, targetLat, targetLng) <= radiusKm;
  }

  /// Format distance for display.
  static String formatDistance(double km) {
    if (km < 1) {
      return '${(km * 1000).round()} m';
    } else if (km < 10) {
      return '${km.toStringAsFixed(1)} km';
    } else {
      return '${km.round()} km';
    }
  }
}
