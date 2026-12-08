import 'package:flutter/foundation.dart';

import '../api/api_client.dart';
import '../models/models.dart';

class FleetRepository {
  FleetRepository(this._api);
  final ApiClient _api;

  Future<List<RequestRow>> myRequests(String requesterId) async {
    final data = await _api.get<List<dynamic>>(
      '/api/requests',
      query: {'requesterId': requesterId},
    );
    return data.whereType<Map>().map((e) => RequestRow.fromJson(Map<String, dynamic>.from(e))).toList();
  }

  Future<Map<String, dynamic>> requestDetail(String id) async {
    return _api.get<Map<String, dynamic>>('/api/requests/$id');
  }

  Future<Map<String, dynamic>> createRequest(Map<String, dynamic> body) async {
    return _api.post<Map<String, dynamic>>('/api/requests', body: body);
  }

  Future<void> cancelRequest(String id) async {
    await _api.post('/api/requests/$id/cancel');
  }

  Future<List<TripRecord>> driverTrips(String driverId) async {
    final data = await _api.get<List<dynamic>>('/api/trips/driver/$driverId');
    return data.whereType<Map>().map((e) => TripRecord.fromJson(Map<String, dynamic>.from(e))).toList();
  }

  Future<Map<String, dynamic>> advanceTrip(String tripId, String action) async {
    return _api.post<Map<String, dynamic>>(
      '/api/trips/$tripId/advance',
      body: {'action': action},
    );
  }

  Future<List<Map<String, dynamic>>> locations() async {
    final data = await _api.get<List<dynamic>>('/api/locations');
    return data.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
  }

  Future<Map<String, dynamic>?> profile() async {
    final data = await _api.get<Map<String, dynamic>>('/api/profile');
    final p = data['profile'];
    if (p is Map) return Map<String, dynamic>.from(p);
    return null;
  }

  Future<Map<String, dynamic>?> driver(String driverId) async {
    try {
      return await _api.get<Map<String, dynamic>>('/api/drivers/$driverId');
    } catch (_) {
      return null;
    }
  }

  Future<List<Map<String, dynamic>>> searchPlaces(String q, {int limit = 6}) async {
    final data = await _api.get<List<dynamic>>(
      '/api/geocode/search',
      query: {'q': q, 'limit': '$limit'},
    );
    return data.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
  }

  Future<String?> reverseGeocode(double lat, double lng) async {
    final data = await _api.get<Map<String, dynamic>>(
      '/api/geocode/reverse',
      query: {'lat': '$lat', 'lng': '$lng'},
    );
    return data['display_name'] as String?;
  }

  Future<Map<String, dynamic>> tripLocation(String tripId) async {
    return _api.get<Map<String, dynamic>>('/api/trips/$tripId/location');
  }

  Future<void> pingTripLocation(String tripId, double lat, double lng) async {
    await _api.post('/api/trips/$tripId/location', body: {'latitude': lat, 'longitude': lng});
  }
}

class RequestsController extends ChangeNotifier {
  RequestsController(this._repo);
  final FleetRepository _repo;

  List<RequestRow> items = [];
  bool loading = false;
  String? error;

  Future<void> load(String requesterId) async {
    loading = true;
    error = null;
    notifyListeners();
    try {
      items = await _repo.myRequests(requesterId);
    } catch (e) {
      error = e.toString();
    } finally {
      loading = false;
      notifyListeners();
    }
  }
}

class DriverTripsController extends ChangeNotifier {
  DriverTripsController(this._repo);
  final FleetRepository _repo;

  List<TripRecord> items = [];
  bool loading = false;
  String? error;
  bool advancing = false;

  List<TripRecord> get active =>
      items.where((t) => !const {'completed', 'cancelled', 'breakdown'}.contains(t.status)).toList();

  Future<void> load(String driverId) async {
    loading = true;
    error = null;
    notifyListeners();
    try {
      items = await _repo.driverTrips(driverId);
    } catch (e) {
      error = e.toString();
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  Future<void> advance(String tripId, String action) async {
    advancing = true;
    notifyListeners();
    try {
      await _repo.advanceTrip(tripId, action);
      // reload will be called by UI with driverId
    } finally {
      advancing = false;
      notifyListeners();
    }
  }
}
