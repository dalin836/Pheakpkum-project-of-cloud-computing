import 'package:flutter/foundation.dart';

import '../models/auth_models.dart';
import '../services/auth_service.dart';

class AuthProvider extends ChangeNotifier {
  AuthProvider({AuthService? authService})
    : _authService = authService ?? AuthService();

  final AuthService _authService;

  bool _isLoading = false;
  String? _error;
  bool _isAuthenticated = false;
  User? _user;

  bool get isLoading => _isLoading;
  String? get error => _error;
  bool get isAuthenticated => _isAuthenticated;
  User? get user => _user;

  Future<bool> login(String username, String password) async {
    _setLoading(true);
    _setError(null);

    try {
      final authResponse = await _authService.login(username, password);
      await _authService.saveSession(authResponse);
      _isAuthenticated = true;
      _user = authResponse.user;
      notifyListeners();
      return true;
    } on AuthException catch (e) {
      _setError(e.message);
      return false;
    } catch (e) {
      _setError(e.toString());
      return false;
    } finally {
      _setLoading(false);
    }
  }

  Future<bool> register({
    required String username,
    required String email,
    required String password,
    String? fullName,
  }) async {
    _setLoading(true);
    _setError(null);

    try {
      final authResponse = await _authService.register(
        username: username,
        email: email,
        password: password,
        fullName: fullName,
      );
      await _authService.saveSession(authResponse);
      _isAuthenticated = true;
      _user = authResponse.user;
      notifyListeners();
      return true;
    } on AuthException catch (e) {
      _setError(e.message);
      return false;
    } catch (e) {
      _setError(e.toString());
      return false;
    } finally {
      _setLoading(false);
    }
  }

  Future<void> logout() async {
    _setLoading(true);
    try {
      await _authService.logout();
      _isAuthenticated = false;
      _user = null;
      notifyListeners();
    } catch (_) {
      _isAuthenticated = false;
      _user = null;
      notifyListeners();
    } finally {
      _setLoading(false);
    }
  }

  Future<bool> checkAuthStatus() async {
    _setLoading(true);
    try {
      _isAuthenticated = await _authService.isAuthenticated();
      if (_isAuthenticated) {
        final profile = await _authService.getStoredUser();
        if (profile != null) {
          _user = User.fromJson(profile);
        }
      } else {
        _user = null;
      }
      notifyListeners();
      return _isAuthenticated;
    } catch (_) {
      _isAuthenticated = false;
      notifyListeners();
      return false;
    } finally {
      _setLoading(false);
    }
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }

  void _setLoading(bool loading) {
    _isLoading = loading;
    notifyListeners();
  }

  void _setError(String? error) {
    _error = error;
    notifyListeners();
  }

  @override
  void dispose() {
    _authService.close();
    super.dispose();
  }
}
