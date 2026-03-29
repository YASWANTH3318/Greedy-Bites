import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';

/// Free geocoding service using OpenStreetMap's Nominatim API.
/// No API key needed.
class GeocodingService {
  static const String _baseUrl = 'https://nominatim.openstreetmap.org';

  /// Convert an address string to coordinates.
  /// Returns null if geocoding fails.
  static Future<LatLng?> getCoordinatesFromAddress(String address) async {
    try {
      final uri = Uri.parse('$_baseUrl/search').replace(queryParameters: {
        'q': address,
        'format': 'json',
        'limit': '1',
      });

      final response = await http.get(uri, headers: {
        'User-Agent': 'GreedyBites/1.0',
      });

      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        if (data.isNotEmpty) {
          final lat = double.parse(data[0]['lat']);
          final lon = double.parse(data[0]['lon']);
          return LatLng(lat, lon);
        }
      }
      return null;
    } catch (e) {
      print('Geocoding error: $e');
      return null;
    }
  }

  /// Reverse geocode: convert coordinates to address string.
  static Future<String?> getAddressFromCoordinates(LatLng coords) async {
    try {
      final uri = Uri.parse('$_baseUrl/reverse').replace(queryParameters: {
        'lat': coords.latitude.toString(),
        'lon': coords.longitude.toString(),
        'format': 'json',
      });

      final response = await http.get(uri, headers: {
        'User-Agent': 'GreedyBites/1.0',
      });

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return data['display_name'] as String?;
      }
      return null;
    } catch (e) {
      print('Reverse geocoding error: $e');
      return null;
    }
  }

  /// Reverse geocode: get full details dictionary containing 'address' object
  static Future<Map<String, dynamic>?> getAddressDetailsFromCoordinates(LatLng coords) async {
    try {
      final uri = Uri.parse('$_baseUrl/reverse').replace(queryParameters: {
        'lat': coords.latitude.toString(),
        'lon': coords.longitude.toString(),
        'format': 'json',
        'addressdetails': '1',
      });

      final response = await http.get(uri, headers: {
        'User-Agent': 'GreedyBites/1.0',
      });

      if (response.statusCode == 200) {
        return json.decode(response.body) as Map<String, dynamic>;
      }
      return null;
    } catch (e) {
      print('Reverse geocoding error: $e');
      return null;
    }
  }
}
