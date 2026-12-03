import 'package:geolocator/geolocator.dart';

/// Tanıma kaydına isteğe bağlı konum ekler. İzin yoksa ya da konum kapalıysa sessizce null döner.
class LocationService {
  /// Testlerde gerçek konum yerine kullanılır.
  static Future<({double lat, double lon})?> Function()? debugOverride;

  static Future<({double lat, double lon})?> current() async {
    final o = debugOverride;
    if (o != null) return o();
    try {
      if (!await Geolocator.isLocationServiceEnabled()) return null;
      var perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) perm = await Geolocator.requestPermission();
      if (perm == LocationPermission.denied || perm == LocationPermission.deniedForever) return null;
      final last = await Geolocator.getLastKnownPosition();
      final pos = last ??
          await Geolocator.getCurrentPosition(
            locationSettings: const LocationSettings(accuracy: LocationAccuracy.medium, timeLimit: Duration(seconds: 8)),
          );
      return (lat: pos.latitude, lon: pos.longitude);
    } catch (_) {
      return null;
    }
  }
}
