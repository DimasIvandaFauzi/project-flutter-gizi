import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:apk_gizi/config.dart';

class ApiService {
  // Register
  static Future<http.Response> register(
      String name, String email, String password, String confirm) {
    final url = Uri.parse('${Config.baseUrl}/api/auth/register');
    return http.post(
      url,
      headers: {'Content-Type': 'application/json', 'Accept': 'application/json'},
      body: jsonEncode({
        'name': name,
        'email': email,
        'password': password,
        'password_confirmation': confirm,
      }),
    );
  }

  // Login
  static Future<http.Response> login(String email, String password) {
    final url = Uri.parse('${Config.baseUrl}/api/auth/login');
    return http.post(
      url,
      headers: {'Content-Type': 'application/json', 'Accept': 'application/json'},
      body: jsonEncode({'email': email, 'password': password}),
    );
  }

  // Simpan token
  static Future<void> saveToken(String token) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('auth_token', token);
  }

  // Ambil token
  static Future<String?> getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('auth_token');
  }

  // Generic CRUD for Filament resources
  static Future<http.Response> getAll(String resource) async {
    final token = await getToken();
    final url = Uri.parse('${Config.baseUrl}/api/$resource');
    return http.get(
      url,
      headers: {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );
  }

  static Future<http.Response> getOne(String resource, int id) async {
    final token = await getToken();
    final url = Uri.parse('${Config.baseUrl}/api/$resource/$id');
    return http.get(
      url,
      headers: {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );
  }

  static Future<http.Response> create(String resource, Map<String, dynamic> data) async {
    final token = await getToken();
    final url = Uri.parse('${Config.baseUrl}/api/$resource');
    return http.post(
      url,
      headers: {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: jsonEncode(data),
    );
  }

  static Future<http.Response> update(String resource, int id, Map<String, dynamic> data) async {
    final token = await getToken();
    final url = Uri.parse('${Config.baseUrl}/api/$resource/$id');
    return http.put(
      url,
      headers: {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: jsonEncode(data),
    );
  }

  static Future<http.Response> delete(String resource, int id) async {
    final token = await getToken();
    final url = Uri.parse('${Config.baseUrl}/api/$resource/$id');
    return http.delete(
      url,
      headers: {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );
  }

  // Get Profile (sesuaikan endpoint kalau Filament Rupadana pake /api/users/me)
  static Future<http.Response> fetchProfile() async {
    final token = await getToken();
    final url = Uri.parse('${Config.baseUrl}/api/users/me'); // Ganti kalau endpoint beda
    return http.get(
      url,
      headers: {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );
  }

  // Logout
  static Future<http.Response> logout() async {
    final token = await getToken();
    final url = Uri.parse('${Config.baseUrl}/api/logout');
    return http.post(
      url,
      headers: {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );
  }

  // Calculate
  static Future<http.Response> calculate(Map<String, dynamic> data) async {
    final token = await getToken();
    final url = Uri.parse('${Config.baseUrl}/api/calculate');
    return http.post(
      url,
      headers: {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: jsonEncode(data),
    );
  }

  // History
  static Future<http.Response> getHistory() async {
    final token = await getToken();
    final url = Uri.parse('${Config.baseUrl}/api/history');
    return http.get(
      url,
      headers: {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );
  }
}