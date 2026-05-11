import 'dart:convert';
import 'dart:math' as math;

import 'package:auth_test/Models/delivery_models.dart';
import 'package:auth_test/Services/delivery_api_config.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

enum LocationAccessStatus {
  granted,
  denied,
  deniedForever,
  serviceDisabled,
}

class LocationPermissionResult {
  const LocationPermissionResult(this.status);

  final LocationAccessStatus status;

  bool get isGranted => status == LocationAccessStatus.granted;
}

class LocationService {
  static const _cacheKey = 'deliveryAvailabilityCache';
  static const _cacheDuration = Duration(hours: 6);
  static const DeliveryCoordinates _restaurantOrigin = DeliveryCoordinates(
    latitude: 16.3067,
    longitude: 80.4365,
  );
  static const Map<String, String> _gunturZoneAliases = {
    // Core city zones
    'brodipet': 'Brodipet',
    'arundelpet': 'Arundelpet',
    'lakshmipuram': 'Lakshmipuram',
    'pattabhipuram': 'Pattabhipuram',
    'kothapet': 'Kothapet',
    'nallapadu': 'Nallapadu',
    'sitaram nagar': 'Sitaram Nagar',
    'sitaram-nagar': 'Sitaram Nagar',
    'sangadigunta': 'Sangadigunta',
    'brindavan gardens': 'Brindavan Gardens',
    'brindavan-gardens': 'Brindavan Gardens',
    'vidyanagar': 'Vidyanagar',
    // Extended Guntur localities
    'patnam bazar': 'Patnam Bazar',
    'patnam-bazar': 'Patnam Bazar',
    'old town': 'Old Town',
    '6th line': '6th Line',
    'nehru nagar': 'Nehru Nagar',
    'ramalingeswara nagar': 'Ramalingeswara Nagar',
    'amaravathi road': 'Amaravathi Road',
    'etukuru road': 'Etukuru Road',
    'narasaraopet road': 'Narasaraopet Road',
    'guntur city': 'Guntur',
    'guntur-city': 'Guntur',
    'guntur': 'Guntur',
  };

  /// Returns true if the given address string contains Guntur or any
  /// recognised Guntur locality name.
  static bool isGunturArea(String address) {
    final lower = address.toLowerCase();
    if (lower.contains('guntur')) return true;
    for (final alias in _gunturZoneAliases.keys) {
      if (lower.contains(alias)) return true;
    }
    return false;
  }

  /// Message shown on the "Coming Soon" screen when the user is outside Guntur.
  static const String outsideGunturMessage =
      'Deccan Crown is currently serving Guntur only. '
      'We are expanding rapidly — select Guntur manually to continue.';

  /// Display-friendly list of supported Guntur areas.
  static List<String> get gunturAreaNames =>
      _gunturZoneAliases.values.toSet().toList()..sort();

  static DeliveryAvailability? currentAvailability;
  static DeliveryCoordinates? currentCoordinates;

  Future<LocationPermissionResult> ensurePermission() async {
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      return const LocationPermissionResult(LocationAccessStatus.serviceDisabled);
    }

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }

    if (permission == LocationPermission.deniedForever) {
      return const LocationPermissionResult(LocationAccessStatus.deniedForever);
    }
    if (permission == LocationPermission.denied) {
      return const LocationPermissionResult(LocationAccessStatus.denied);
    }

    return const LocationPermissionResult(LocationAccessStatus.granted);
  }

  Future<DeliveryAvailability?> getCachedAvailability() async {
    if (currentAvailability != null) {
      return currentAvailability;
    }
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_cacheKey);
    if (raw == null || raw.isEmpty) {
      return null;
    }
    final json = jsonDecode(raw) as Map<String, dynamic>;
    final result = DeliveryAvailability.fromJson(json);
    final fresh = DateTime.now().difference(result.checkedAt) < _cacheDuration;
    if (!fresh) {
      return null;
    }
    if (!result.isServiceable) {
      return null;
    }
    currentAvailability = result;
    return result;
  }

  Future<void> cacheAvailability(DeliveryAvailability result) async {
    currentAvailability = result;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_cacheKey, jsonEncode(result.toJson()));
  }

  Future<void> clearCache() async {
    currentAvailability = null;
    currentCoordinates = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_cacheKey);
  }

  Future<DeliveryAvailability> detectAndValidate({
    bool forceRefresh = false,
  }) async {
    if (!forceRefresh) {
      final cached = await getCachedAvailability();
      if (cached != null) {
        return cached;
      }
    }

    final permission = await ensurePermission();
    if (!permission.isGranted) {
      throw LocationException(permission.status);
    }

    final position = await Geolocator.getCurrentPosition(
      desiredAccuracy: LocationAccuracy.high,
      timeLimit: const Duration(seconds: 12),
    );
    currentCoordinates = DeliveryCoordinates(
      latitude: position.latitude,
      longitude: position.longitude,
    );

    final placemarks = await placemarkFromCoordinates(
      position.latitude,
      position.longitude,
    );
    if (placemarks.isEmpty) {
      throw const FormatException('Unable to resolve address from current location.');
    }

    final place = placemarks.first;
    final city = _normalizeCity(place.locality, place.subAdministrativeArea);
    final locality = _normalizeLocality(place);
    final pincode = (place.postalCode ?? '').trim();

    final result = await _validateWithBackend(
      latitude: position.latitude,
      longitude: position.longitude,
      city: city,
      locality: locality,
      pincode: pincode,
    );
    await cacheAvailability(result);
    return result;
  }

  Future<DeliveryAvailability> validateManualSelection(
    ManualLocationSelection selection,
  ) async {
    currentCoordinates = DeliveryCoordinates(
      latitude: selection.latitude,
      longitude: selection.longitude,
    );

    final result = await _validateWithBackend(
      latitude: selection.latitude,
      longitude: selection.longitude,
      city: selection.city,
      locality: selection.locality,
      pincode: selection.pincode ?? '',
    );
    await cacheAvailability(result);
    return result;
  }

  Future<List<RestaurantSummary>> loadRestaurantsForCurrentZone() async {
    final availability = currentAvailability ?? await getCachedAvailability();
    if (availability == null || !availability.isServiceable) {
      return const [];
    }

    try {
      final zoneQuery = availability.zoneId.isEmpty ? '' : '?zone=${availability.zoneId}';
      final uri = Uri.parse('${DeliveryApiConfig.baseUrl}/restaurants$zoneQuery');
      final response = await http.get(uri).timeout(const Duration(seconds: 4));
      if (response.statusCode < 200 || response.statusCode >= 300) {
        return const [];
      }
      final body = jsonDecode(response.body) as Map<String, dynamic>;
      return (body['restaurants'] as List? ?? const [])
          .map((item) => RestaurantSummary.fromJson(Map<String, dynamic>.from(item)))
          .toList();
    } catch (_) {
      return const [];
    }
  }

  Future<DeliveryAvailability> _validateWithBackend({
    required double latitude,
    required double longitude,
    required String city,
    required String locality,
    required String pincode,
  }) async {
    try {
      final uri = Uri.parse('${DeliveryApiConfig.baseUrl}/check-service-area');
      final response = await http.post(
        uri,
        headers: const {'Content-Type': 'application/json'},
        body: jsonEncode({
          'latitude': latitude,
          'longitude': longitude,
          'city': city,
          'locality': locality,
          'pincode': pincode,
        }),
      ).timeout(const Duration(seconds: 4));

      if (response.statusCode >= 200 && response.statusCode < 300) {
        final body = jsonDecode(response.body) as Map<String, dynamic>;
        final backendServiceable = body['isServiceable'] == true;
        if (!backendServiceable && city.trim().toLowerCase() == 'guntur') {
          return _fallbackAvailability(
            latitude: latitude,
            longitude: longitude,
            city: city,
            locality: locality,
          );
        }

        final inferredZoneId = _inferZoneId(locality);
        return DeliveryAvailability(
          city: (body['city'] ?? city).toString(),
          locality: locality,
          zone: ((body['zone'] ?? '').toString().trim()).isNotEmpty
              ? (body['zone'] ?? '').toString()
              : _zoneNameForId(inferredZoneId, locality: locality),
          zoneId: ((body['zoneId'] ?? '').toString().trim()).isNotEmpty
              ? (body['zoneId'] ?? '').toString()
              : inferredZoneId,
          isServiceable: backendServiceable,
          deliveryCharge:
              double.tryParse((body['deliveryCharge'] ?? 0).toString()) ?? 0,
          eta: (body['eta'] ?? '').toString(),
          message: (body['message'] ?? '').toString(),
          checkedAt: DateTime.now(),
          fromCache: false,
        );
      }
    } catch (_) {}

    return _fallbackAvailability(
      latitude: latitude,
      longitude: longitude,
      city: city,
      locality: locality,
    );
  }

  DeliveryAvailability _fallbackAvailability({
    required double latitude,
    required double longitude,
    required String city,
    required String locality,
  }) {
    final normalizedCity = city.trim().toLowerCase();
    final zoneId = _inferZoneId(locality);
    final zoneName = _zoneNameForId(zoneId, locality: locality);
    final serviceable = normalizedCity == 'guntur';
    final distanceKm = _haversineKm(
      DeliveryCoordinates(latitude: latitude, longitude: longitude),
      _restaurantOrigin,
    );
    final deliveryCharge =
        distanceKm <= 2 ? 20 : 20 + ((distanceKm - 2).ceil() * 10);
    final etaMinutes = 20 + (distanceKm * 4).round();

    return DeliveryAvailability(
      city: city,
      locality: locality,
      zone: zoneName,
      zoneId: zoneId,
      isServiceable: serviceable,
      deliveryCharge: serviceable ? deliveryCharge.toDouble() : 0,
      eta: serviceable ? '$etaMinutes mins' : '',
      message: serviceable
          ? 'Delivering to $locality'
          : 'Sorry, our service is currently available only in Guntur.',
      checkedAt: DateTime.now(),
      fromCache: false,
    );
  }

  String _normalizeCity(String? locality, String? fallback) {
    final value = (locality ?? fallback ?? '').trim();
    if (value.toLowerCase() == 'guntur') {
      return 'Guntur';
    }
    return value;
  }

  String _normalizeLocality(Placemark place) {
    return (place.subLocality ??
            place.subAdministrativeArea ??
            place.locality ??
            place.street ??
            '')
        .trim();
  }

  String _inferZoneId(String locality) {
    final normalized = locality.trim().toLowerCase();
    if (normalized.contains('brodipet')) return 'brodipet';
    if (normalized.contains('arundelpet')) return 'arundelpet';
    if (normalized.contains('lakshmipuram')) return 'lakshmipuram';
    if (normalized.contains('patnam bazar') || normalized.contains('patnambazar')) return 'patnam-bazar';
    if (normalized.contains('kothapet')) return 'kothapet';
    if (normalized.contains('nallapadu')) return 'nallapadu';
    if (normalized.contains('sitaram nagar') || normalized.contains('sitaramnagar')) return 'sitaram-nagar';
    if (normalized.contains('sangadigunta')) return 'sangadigunta';
    if (normalized.contains('brindavan gardens') || normalized.contains('brindavangardens')) {
      return 'brindavan-gardens';
    }
    if (normalized.contains('vidyanagar')) return 'vidyanagar';
    return 'guntur-city';
  }

  String _zoneNameForId(String zoneId, {String locality = ''}) {
    if (_gunturZoneAliases.containsKey(zoneId)) {
      return _gunturZoneAliases[zoneId]!;
    }
    return locality.trim().isEmpty ? 'Guntur' : locality.trim();
  }

  double _haversineKm(DeliveryCoordinates start, DeliveryCoordinates end) {
    const earthRadiusKm = 6371;
    final dLat = _toRadians(end.latitude - start.latitude);
    final dLng = _toRadians(end.longitude - start.longitude);
    final lat1 = _toRadians(start.latitude);
    final lat2 = _toRadians(end.latitude);
    final a = math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.sin(dLng / 2) *
            math.sin(dLng / 2) *
            math.cos(lat1) *
            math.cos(lat2);
    final c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
    return earthRadiusKm * c;
  }

  double _toRadians(double degrees) => degrees * math.pi / 180;
}

class LocationException implements Exception {
  const LocationException(this.status);

  final LocationAccessStatus status;
}
