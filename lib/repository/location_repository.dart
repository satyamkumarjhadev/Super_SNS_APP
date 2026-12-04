import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';

class LocationRepository {
  /// Get current location safely with fallback to last known position
  Future<Position> _getCurrentLocation() async {
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();

    if (!serviceEnabled) {
      throw Exception(
        "Location services are turned off. Please enable GPS in device settings.",
      );
    }

    LocationPermission permission = await Geolocator.checkPermission();

    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();

      if (permission == LocationPermission.denied) {
        throw Exception("Location permission was denied.");
      }
    }

    if (permission == LocationPermission.deniedForever) {
      throw Exception(
        "Location permission is permanently denied. Please enable in App Settings.",
      );
    }

    // Try last known position first for instant response
    try {
      final lastKnown = await Geolocator.getLastKnownPosition();
      if (lastKnown != null) {
        return lastKnown;
      }
    } catch (_) {}

    // Fallback to fresh position with medium accuracy and 8s timeout
    return await Geolocator.getCurrentPosition(
      desiredAccuracy: LocationAccuracy.medium,
      timeLimit: const Duration(seconds: 8),
    );
  }

  /// Reverse geocode LatLng to human-readable address
  Future<String> getAddressFromLatLng(double lat, double lng) async {
    try {
      List<Placemark> placemarks = await placemarkFromCoordinates(lat, lng);

      if (placemarks.isEmpty) {
        return "Unknown Location";
      }

      Placemark p = placemarks.first;

      // Extract components cleanly
      final components = <String>[];

      // Add subLocality or street or name
      if (p.subLocality != null && p.subLocality!.trim().isNotEmpty) {
        components.add(p.subLocality!.trim());
      } else if (p.street != null && p.street!.trim().isNotEmpty) {
        components.add(p.street!.trim());
      } else if (p.name != null && p.name!.trim().isNotEmpty) {
        components.add(p.name!.trim());
      }

      // Add locality (City)
      if (p.locality != null &&
          p.locality!.trim().isNotEmpty &&
          !components.contains(p.locality!.trim())) {
        components.add(p.locality!.trim());
      } else if (p.subAdministrativeArea != null &&
          p.subAdministrativeArea!.trim().isNotEmpty &&
          !components.contains(p.subAdministrativeArea!.trim())) {
        components.add(p.subAdministrativeArea!.trim());
      }

      // Add state / administrative area
      if (p.administrativeArea != null &&
          p.administrativeArea!.trim().isNotEmpty &&
          !components.contains(p.administrativeArea!.trim())) {
        components.add(p.administrativeArea!.trim());
      }

      // Add postal code
      if (p.postalCode != null && p.postalCode!.trim().isNotEmpty) {
        components.add(p.postalCode!.trim());
      }

      if (components.isEmpty) {
        return "${lat.toStringAsFixed(4)}, ${lng.toStringAsFixed(4)}";
      }

      return components.join(", ");
    } catch (e) {
      debugPrint("Reverse geocoding error: $e");
      return "${lat.toStringAsFixed(4)}, ${lng.toStringAsFixed(4)}";
    }
  }

  /// Get combined location + address
  Future<Map<String, dynamic>> getUserLocationData() async {
    Position pos = await _getCurrentLocation();
    String address = await getAddressFromLatLng(pos.latitude, pos.longitude);

    return {"lat": pos.latitude, "lng": pos.longitude, "address": address};
  }

  /// Save to Firestore and return the resolved address
  Future<String> saveUserAddress(String userId) async {
    final data = await getUserLocationData();
    final address = data["address"] as String;

    await FirebaseFirestore.instance.collection("users").doc(userId).update({
      "userAddress": address,
      "lat": data["lat"],
      "lng": data["lng"],
      "updatedAt": DateTime.now(),
    });

    return address;
  }
}
