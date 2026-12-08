import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../api/api_client.dart';
import '../models/models.dart';
import '../utils/phone.dart';

class AuthState extends ChangeNotifier {
  AuthState(this._api);

  final ApiClient _api;
  static const _tokenKey = 'fleetops_token';

  SessionUser? user;
  bool loading = true;
  String? error;

  bool get isLoggedIn => user != null;

  bool get useDriverShell =>
      user != null && user!.roles.contains('driver') && user!.driverId != null && !user!.isDispatcher;

  Future<void> bootstrap() async {
    loading = true;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString(_tokenKey);
      if (token != null) {
        _api.setToken(token);
        final me = await _api.get<Map<String, dynamic>>('/api/auth/me');
        final u = me['user'];
        if (u is Map<String, dynamic>) {
          user = SessionUser.fromJson(u);
        } else {
          await logout();
        }
      }
    } catch (_) {
      await logout();
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  Future<Map<String, dynamic>> lookupRoster(String phoneLocal) async {
    return _api.get<Map<String, dynamic>>(
      '/api/roster/lookup',
      query: {'phone': phoneLocal},
    );
  }

  Future<void> login(String phoneLocal, String password) async {
    error = null;
    notifyListeners();
    final phone = normalizeBdPhone(phoneLocal);
    if (phone == null) {
      error = 'Invalid Bangladesh mobile';
      notifyListeners();
      return;
    }
    try {
      final res = await _api.post<Map<String, dynamic>>(
        '/api/auth/login',
        body: {'phone': phone, 'password': password},
      );
      await _persist(res);
    } catch (e) {
      error = e.toString();
      notifyListeners();
      rethrow;
    }
  }

  Future<void> signup(String phoneLocal, String password) async {
    error = null;
    notifyListeners();
    final phone = normalizeBdPhone(phoneLocal);
    if (phone == null) {
      error = 'Invalid Bangladesh mobile';
      notifyListeners();
      return;
    }
    try {
      final res = await _api.post<Map<String, dynamic>>(
        '/api/auth/signup',
        body: {'phone': phone, 'password': password},
      );
      await _persist(res);
    } catch (e) {
      error = e.toString();
      notifyListeners();
      rethrow;
    }
  }

  Future<void> _persist(Map<String, dynamic> res) async {
    final token = res['token'] as String?;
    final u = res['user'];
    if (token == null || u is! Map) throw Exception('Invalid auth response');
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_tokenKey, token);
    _api.setToken(token);
    user = SessionUser.fromJson(Map<String, dynamic>.from(u));
    error = null;
    notifyListeners();
  }

  Future<void> logout() async {
    try {
      await _api.post('/api/auth/logout');
    } catch (_) {}
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_tokenKey);
    _api.setToken(null);
    user = null;
    notifyListeners();
  }
}
