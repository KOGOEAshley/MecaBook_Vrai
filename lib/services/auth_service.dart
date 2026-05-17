import 'package:shared_preferences/shared_preferences.dart';
import 'package:dio/dio.dart';
import 'dart:convert';
import '../config/api_config.dart';

class AuthService {
  static final Dio _dio = Dio(BaseOptions(
    baseUrl: ApiConfig.baseUrl,
    headers: {
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    },
  ));

  static Future<void> _setupInterceptors() async {
    _dio.interceptors.add(InterceptorsWrapper(
      onRequest: (options, handler) async {
        final prefs = await SharedPreferences.getInstance();
        final token = prefs.getString('token');
        if (token != null) {
          options.headers['Authorization'] = 'Bearer $token';
        }
        return handler.next(options);
      },
    ));
  }

  static Future<Map<String, dynamic>> register({
    required String fullName,
    required String email,
    required String password,
    required String role,
  }) async {
    await _setupInterceptors();
    final response = await _dio.post(ApiConfig.register, data: {
      'full_name': fullName,
      'email': email,
      'password': password,
      'role': role,
    });
    return response.data;
  }

  static Future<Map<String, dynamic>> verifyOtp({
    required String userId,
    required String code,
  }) async {
    await _setupInterceptors();
    final response = await _dio.post(ApiConfig.verifyOtp, data: {
      'user_id': userId,
      'code': code,
    });
    if (response.data['token'] != null) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('token', response.data['token']);
      await prefs.setString('user', jsonEncode(response.data['user']));
    }
    return response.data;
  }

  static Future<Map<String, dynamic>> login({
    required String email,
    required String password,
  }) async {
    await _setupInterceptors();
    final response = await _dio.post(ApiConfig.login, data: {
      'email': email,
      'password': password,
    });
    if (response.data['token'] != null) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('token', response.data['token']);
      await prefs.setString('user', jsonEncode(response.data['user']));
    }
    return response.data;
  }

  static Future<void> logout() async {
    await _setupInterceptors();
    try {
      await _dio.post(ApiConfig.logout);
    } catch (e) {}
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('token');
    await prefs.remove('user');
    await prefs.remove('activeMode');
  }

  static Future<Map<String, dynamic>?> getUser() async {
    final prefs = await SharedPreferences.getInstance();
    final userStr = prefs.getString('user');
    if (userStr == null) return null;
    return jsonDecode(userStr);
  }

  static Future<bool> isAuthenticated() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('token') != null;
  }

  static Future<String> getActiveMode() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('activeMode') ?? 'OWNER';
  }

  static Future<void> setActiveMode(String mode) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('activeMode', mode);
  }
}