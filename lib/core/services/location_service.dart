import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';

/// Resolves the user's current city/locality name using GPS + reverse geocoding.
class LocationService {
  const LocationService();

  Future<String> fetchCurrentLocationLabel() async {
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        return 'Location off';
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        return 'Location denied';
      }

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.medium,
          timeLimit: Duration(seconds: 10),
        ),
      );

      final placemarks = await placemarkFromCoordinates(
        position.latitude,
        position.longitude,
      );

      if (placemarks.isNotEmpty) {
        final place = placemarks.first;
        final candidates = [
          place.locality,
          place.subAdministrativeArea,
          place.administrativeArea,
          place.country,
        ];
        for (final value in candidates) {
          if (value != null && value.trim().isNotEmpty) {
            return value.trim();
          }
        }
      }

      return '${position.latitude.toStringAsFixed(2)}, '
          '${position.longitude.toStringAsFixed(2)}';
    } catch (_) {
      return 'Location unavailable';
    }
  }
}
