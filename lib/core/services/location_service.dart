import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';

enum LocationStatus {
  granted,
  serviceDisabled,
  denied,
  deniedForever,
  error,
}

class LocationResult {
  const LocationResult({
    required this.label,
    required this.status,
  });

  final String label;
  final LocationStatus status;
}

/// Resolves the user's current city/locality name using GPS + reverse geocoding.
class LocationService {
  const LocationService();

  Future<LocationResult> fetchCurrentLocation() async {
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        return const LocationResult(
          label: 'Location off (Tap to enable)',
          status: LocationStatus.serviceDisabled,
        );
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.denied) {
        return const LocationResult(
          label: 'Tap to allow location',
          status: LocationStatus.denied,
        );
      }

      if (permission == LocationPermission.deniedForever) {
        return const LocationResult(
          label: 'Location blocked (Tap for settings)',
          status: LocationStatus.deniedForever,
        );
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
            return LocationResult(
              label: value.trim(),
              status: LocationStatus.granted,
            );
          }
        }
      }

      return LocationResult(
        label: '${position.latitude.toStringAsFixed(2)}, '
            '${position.longitude.toStringAsFixed(2)}',
        status: LocationStatus.granted,
      );
    } catch (_) {
      return const LocationResult(
        label: 'Location unavailable',
        status: LocationStatus.error,
      );
    }
  }

  Future<bool> openAppSettings() => Geolocator.openAppSettings();

  Future<bool> openLocationSettings() => Geolocator.openLocationSettings();
}
