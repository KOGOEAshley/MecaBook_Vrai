import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../config/api_config.dart';

class ApiService {
  static final Dio _dio = Dio(BaseOptions(
    baseUrl: ApiConfig.baseUrl,
    headers: {
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    },
  ));

  static bool _interceptorAdded = false;

  static Future<Dio> getDio() async {
    if (!_interceptorAdded) {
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
      _interceptorAdded = true;
    }
    return _dio;
  }

  static Future<dynamic> get(String path) async {
    final dio = await getDio();
    final response = await dio.get(path);
    return response.data;
  }

  static Future<dynamic> post(String path, {Map<String, dynamic>? data}) async {
    final dio = await getDio();
    final response = await dio.post(path, data: data);
    return response.data;
  }

  static Future<dynamic> put(String path, {Map<String, dynamic>? data}) async {
    final dio = await getDio();
    final response = await dio.put(path, data: data);
    return response.data;
  }

  static Future<dynamic> delete(String path) async {
    final dio = await getDio();
    final response = await dio.delete(path);
    return response.data;
  }
}