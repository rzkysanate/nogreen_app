import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/user_model.dart';
import '../services/api_service.dart';

class AuthProvider extends ChangeNotifier {
  User? _user;
  bool _isLoading = false;

  User? get user => _user;
  bool get isLoggedIn => _user != null;
  bool get isLoading => _isLoading;

  Future<void> checkAuthStatus() async {
    final prefs = await SharedPreferences.getInstance();
    final userId = prefs.getInt('user_id');
    final userName = prefs.getString('user_name');
    final userEmail = prefs.getString('user_email');

    if (userId != null && userName != null && userEmail != null) {
      _user = User(id: userId, name: userName, email: userEmail);
      notifyListeners();
    }
  }

  Future<void> saveUserSession({
    required int id,
    required String name,
    required String email,
  }) async {
    _user = User(id: id, name: name, email: email);
    
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('user_id', id);
    await prefs.setString('user_name', name);
    await prefs.setString('user_email', email);
    await prefs.setBool('is_logged_in', true);
    
    notifyListeners();
  }

  Future<bool> login(String email, String password, BuildContext context) async {
    _isLoading = true;
    notifyListeners();

    final response = await ApiService.login(email: email, password: password);

    if (response['success'] == true) {
      final userData = response['user'];
      await saveUserSession(
        id: userData['id'],
        name: userData['name'],
        email: userData['email'],
      );
      
      _isLoading = false;
      notifyListeners();
      return true;
    } else {
      _isLoading = false;
      notifyListeners();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(response['message'] ?? 'Login gagal')),
      );
      return false;
    }
  }

  Future<bool> register(String name, String email, String password, BuildContext context) async {
    _isLoading = true;
    notifyListeners();

    final response = await ApiService.register(
      name: name,
      email: email,
      password: password,
    );

    if (response['success'] == true) {
      final userData = response['user'];
      await saveUserSession(
        id: userData['id'],
        name: userData['name'],
        email: userData['email'],
      );
      
      _isLoading = false;
      notifyListeners();
      return true;
    } else {
      _isLoading = false;
      notifyListeners();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(response['message'] ?? 'Registrasi gagal')),
      );
      return false;
    }
  }

  Future<void> logout(BuildContext context) async {
    _isLoading = true;
    notifyListeners();
    
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
    
    _user = null;
    _isLoading = false;
    notifyListeners();
    
    Navigator.pushNamedAndRemoveUntil(context, '/login', (route) => false);
  }
}