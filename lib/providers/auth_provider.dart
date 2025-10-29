import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../api/api_service.dart';

enum UserRole {
  admin(0),
  company(1),
  customer(2);

  const UserRole(this.value);
  final int value;

  static UserRole fromInt(int value) {
    return UserRole.values.firstWhere(
      (role) => role.value == value,
      orElse: () => UserRole.customer,
    );
  }
}

class AuthProvider with ChangeNotifier {
  String? _token;
  UserRole? _role;
  int? _companyId;
  String? _email;
  int? _userId;

  bool get isAuthenticated => _token != null;
  bool get isAdmin => _role == UserRole.admin;
  bool get isCompany => _role == UserRole.company;
  bool get isCustomer => _role == UserRole.customer;
  String? get email => _email;
  int? get userId => _userId;
  int? get companyId => _companyId;
  String? get token => _token;

  Future<void> login(String email, String password) async {
    try {
      final token = await ApiService.login(email, password);
      if (token != null) {
        _token = token;
        Session.token = token;
        await _loadProfile();
        notifyListeners();
      }
    } catch (e) {
      rethrow;
    }
  }

  Future<void> register({
    required String email,
    required String password,
    required UserRole role,
    int? companyId,
  }) async {
    try {
      final success = await ApiService.register(
        email: email,
        password: password,
        role: role.value,
        companyId: companyId,
      );
      if (success) {
        // Auto login after registration
        await login(email, password);
      }
    } catch (e) {
      rethrow;
    }
  }

  Future<void> _loadProfile() async {
    try {
      final success = await ApiService.loadProfile();
      if (success) {
        _email = Session.email;
        _userId = Session.userId;
        _companyId = Session.companyId;

        switch (Session.role) {
          case "Admin":
            _role = UserRole.admin;
            break;
          case "Empresa":
            _role = UserRole.company;
            break;
          case "Cliente":
            _role = UserRole.customer;
            break;
          default:
            _role = UserRole.customer;
        }

        notifyListeners();
      }
    } catch (e) {
      logout();
      rethrow;
    }
  }

  void logout() {
    _token = null;
    _role = null;
    _companyId = null;
    _email = null;
    _userId = null;
    Session.token = null;
    Session.role = null;
    Session.companyId = null;
    Session.email = null;
    Session.userId = null;
    notifyListeners();
  }
}
