import 'package:dio/dio.dart';
import 'package:geocoding/geocoding.dart' as geo;
import 'package:google_maps_flutter/google_maps_flutter.dart';

/// Forward geocode: primeiro o geocodificador do sistema (Android/iOS), depois Nominatim.
class AddressGeocoding {
  AddressGeocoding._();

  static final _dio = Dio(
    BaseOptions(
      headers: const {
        'User-Agent': 'ox-field-services-worker/1.0',
        'Accept-Language': 'pt-BR,pt,en',
      },
      sendTimeout: const Duration(seconds: 12),
      receiveTimeout: const Duration(seconds: 12),
    ),
  );

  static final Map<String, LatLng?> _cache = {};

  static String _norm(String s) => s.trim().toLowerCase();

  /// Returns null if the address is empty, not found, or every attempt fails.
  static Future<LatLng?> geocode(String address) async {
    final key = _norm(address);
    if (key.isEmpty) return null;
    if (_cache.containsKey(key)) return _cache[key];

    final trimmed = address.trim();

    // 1) Plataforma (no Android costuma usar o Geocoder / Play Services — mais fiável para moradas BR).
    try {
      final found = await geo.locationFromAddress(trimmed);
      if (found.isNotEmpty) {
        final l = found.first;
        final ll = LatLng(l.latitude, l.longitude);
        _cache[key] = ll;
        return ll;
      }
    } catch (_) {}

    // 2) Nominatim com viés Brasil
    final br = await _nominatim(trimmed, countryCodes: 'br');
    if (br != null) {
      _cache[key] = br;
      return br;
    }

    // 3) Nominatim sem país (endereços fora do BR)
    final world = await _nominatim(trimmed, countryCodes: null);
    _cache[key] = world;
    return world;
  }

  static Future<LatLng?> _nominatim(String q, {String? countryCodes}) async {
    try {
      final qp = <String, dynamic>{
        'format': 'jsonv2',
        'q': q,
        'limit': '1',
        if (countryCodes != null) 'countrycodes': countryCodes,
      };
      final res = await _dio.get<List<dynamic>>(
        'https://nominatim.openstreetmap.org/search',
        queryParameters: qp,
      );
      final list = res.data;
      if (list == null || list.isEmpty) return null;
      final first = list.first as Map<String, dynamic>;
      final lat = double.tryParse(first['lat']?.toString() ?? '');
      final lon = double.tryParse(first['lon']?.toString() ?? '');
      if (lat == null || lon == null) return null;
      return LatLng(lat, lon);
    } catch (_) {
      return null;
    }
  }
}
