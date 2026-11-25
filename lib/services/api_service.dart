// lib/services/api_service.dart
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:http/http.dart' as http;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

String get _baseUrl {
  const url = String.fromEnvironment('API_BASE_URL');
  final uri = Uri.tryParse(url);
  if (uri == null || uri.host.isEmpty ||
      (uri.scheme != 'https' && !(kDebugMode && uri.scheme == 'http'))) {
    throw ApiException('Configura API_BASE_URL con una URL de servidor válida.', 0);
  }
  return url;
}

class ApiService {
  static final ApiService _instance = ApiService._internal();
  factory ApiService() => _instance;
  ApiService._internal();

  final FlutterSecureStorage _storage = const FlutterSecureStorage();

  String? _token;
  Map<String, dynamic>? currentUser;
  VoidCallback? onSessionExpired;

  Future<void> loadToken() async {
    try {
      _token = await _storage.read(key: 'auth_token');
      if (_token != null) {
        // Validar token y cargar perfil de usuario
        try {
          currentUser = await getProfile();
        } catch (_) {
          await clearToken();
        }
      }
    } catch (_) {
      _token = null;
      currentUser = null;
    }
  }

  Future<void> saveToken(String token) async {
    currentUser = null;
    _token = token;
    await _storage.write(key: 'auth_token', value: token);
  }

  Future<void> clearToken() async {
    _token = null;
    currentUser = null;
    await _storage.delete(key: 'auth_token');
  }

  bool get isLoggedIn => _token != null;

  Map<String, String> get _headers => {
        'Content-Type': 'application/json',
        if (_token != null) 'Authorization': 'Bearer $_token',
      };

  Future<void> _checkStatus(http.Response res) async {
    final authorization = res.request?.headers['Authorization'];
    if (authorization != null && authorization != 'Bearer $_token') {
      throw ApiException('La sesión de esta solicitud ya terminó.', 401);
    }
    if (res.statusCode == 401 && authorization != null) {
      try {
        await clearToken();
      } finally {
        onSessionExpired?.call();
      }
    }

    if (res.statusCode >= 400) {
      try {
        final body = jsonDecode(utf8.decode(res.bodyBytes));
        final detail = body['detail'] ?? body['message'] ?? 'Error desconocido';
        if (detail is List && detail.isNotEmpty) {
          final message = detail.first['msg'].toString().replaceFirst('Value error, ', '');
          throw ApiException(message, res.statusCode);
        }
        throw ApiException(detail.toString(), res.statusCode);
      } on FormatException {
        throw ApiException(res.body, res.statusCode);
      }
    }
  }

  // ════════════════════════════════════════════════════════════
  //  AUTH
  // ════════════════════════════════════════════════════════════

  Future<void> register({
    required String username,
    required String password,
    required String email,
    required String nombre,
    required String apellido,
    String? codigo,
    String? especializacion,
    int? semestre,
  }) async {
    final res = await http.post(
      Uri.parse('$_baseUrl/auth/register'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'username': username,
        'password': password,
        'email': email,
        'nombre': nombre,
        'apellido': apellido,
        if (codigo != null && codigo.isNotEmpty) 'codigo': codigo,
        'especializacion': especializacion ?? 'Anestesiología',
        'semestre': semestre ?? 1,
      }),
    );
    await _checkStatus(res);
  }

  Future<void> verifyEmail(String email, String code) async {
    final res = await http.post(
      Uri.parse('$_baseUrl/auth/verify-email'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'email': email, 'code': code}),
    );
    await _checkStatus(res);
  }

  Future<Map<String, dynamic>> resendVerification(String email) async {
    final res = await http.post(
      Uri.parse('$_baseUrl/auth/resend-verification'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'email': email}),
    );
    await _checkStatus(res);
    return jsonDecode(utf8.decode(res.bodyBytes));
  }

  Future<void> login(String username, String password) async {
    final res = await http.post(
      Uri.parse('$_baseUrl/auth/login'),
      headers: {'Content-Type': 'application/x-www-form-urlencoded'},
      body: {'username': username, 'password': password},
    );
    await _checkStatus(res);
    final data = jsonDecode(utf8.decode(res.bodyBytes));
    try {
      await saveToken(data['access_token']);
      await getProfile();
    } catch (_) {
      await clearToken();
      rethrow;
    }
  }

  Future<Map<String, dynamic>> getProfile() async {
    final res = await http.get(Uri.parse('$_baseUrl/auth/me'), headers: _headers);
    await _checkStatus(res);
    final data = jsonDecode(utf8.decode(res.bodyBytes));
    currentUser = data;
    return data;
  }

  Future<Map<String, dynamic>> updateProfile(Map<String, dynamic> fields) async {
    final res = await http.patch(
      Uri.parse('$_baseUrl/auth/me'),
      headers: _headers,
      body: jsonEncode(fields),
    );
    await _checkStatus(res);
    final data = jsonDecode(utf8.decode(res.bodyBytes));
    currentUser = data;
    return data;
  }

  Future<void> changePassword(String currentPassword, String newPassword) async {
    final res = await http.post(
      Uri.parse('$_baseUrl/auth/change-password'),
      headers: _headers,
      body: jsonEncode({
        'current_password': currentPassword,
        'new_password': newPassword,
      }),
    );
    await _checkStatus(res);
  }

  Future<void> logoutAll() async {
    final res = await http.post(Uri.parse('$_baseUrl/auth/logout-all'), headers: _headers);
    await _checkStatus(res);
    await clearToken();
  }

  Future<Map<String, dynamic>> forgotPassword(String email) async {
    final res = await http.post(
      Uri.parse('$_baseUrl/auth/forgot-password'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'email': email}),
    );
    await _checkStatus(res);
    return jsonDecode(utf8.decode(res.bodyBytes));
  }

  Future<void> resetPassword(String token, String newPassword) async {
    final res = await http.post(
      Uri.parse('$_baseUrl/auth/reset-password'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'token': token, 'new_password': newPassword}),
    );
    await _checkStatus(res);
  }

  Future<void> logout() async => clearToken();

  // ════════════════════════════════════════════════════════════
  //  PROCEDIMIENTOS Y CATÁLOGO
  // ════════════════════════════════════════════════════════════

  Future<List<dynamic>> getProcedureTypes() async {
    final res = await http.get(Uri.parse('$_baseUrl/procedure-types'), headers: _headers);
    await _checkStatus(res);
    return jsonDecode(utf8.decode(res.bodyBytes));
  }

  Future<Map<String, dynamic>> createProcedure({
    required String grupoPoblacional,
    required String tipoCirugia,
    required String grupoQuirurgico,
    required String firmaNombre,
    String? comentarioEvaluador,
    String? firmaBase64,
    required List<Map<String, dynamic>> items,
  }) async {
    final res = await http.post(
      Uri.parse('$_baseUrl/procedures'),
      headers: _headers,
      body: jsonEncode({
        'grupo_poblacional': grupoPoblacional,
        'tipo_cirugia': tipoCirugia,
        'grupo_quirurgico': grupoQuirurgico,
        'firma_nombre': firmaNombre,
        if (comentarioEvaluador != null) 'comentario_evaluador': comentarioEvaluador,
        if (firmaBase64 != null) 'firma_base64': firmaBase64,
        'items': items,
      }),
    );
    await _checkStatus(res);
    return jsonDecode(utf8.decode(res.bodyBytes));
  }

  Future<List<dynamic>> getProcedures({
    String? procedureType,
    String? grupoQuirurgico,
    String? evaluador,
    String? fecha,
  }) async {
    final Map<String, String> qParams = {};
    if (procedureType != null && procedureType.isNotEmpty) qParams['procedure_type'] = procedureType;
    if (grupoQuirurgico != null && grupoQuirurgico.isNotEmpty) qParams['grupo_quirurgico'] = grupoQuirurgico;
    if (evaluador != null && evaluador.isNotEmpty) qParams['evaluador'] = evaluador;
    if (fecha != null && fecha.isNotEmpty) qParams['fecha'] = fecha;

    final uri = Uri.parse('$_baseUrl/procedures').replace(queryParameters: qParams.isEmpty ? null : qParams);
    final res = await http.get(uri, headers: _headers);
    await _checkStatus(res);
    return jsonDecode(utf8.decode(res.bodyBytes));
  }

  Future<List<dynamic>> getCusum() async {
    final res = await http.get(Uri.parse('$_baseUrl/cusum/me'), headers: _headers);
    await _checkStatus(res);
    return jsonDecode(utf8.decode(res.bodyBytes));
  }

  Future<Map<String, dynamic>> getMetrics() async {
    final res = await http.get(Uri.parse('$_baseUrl/procedures/metrics/me'), headers: _headers);
    await _checkStatus(res);
    return jsonDecode(utf8.decode(res.bodyBytes));
  }
}

class ApiException implements Exception {
  final String message;
  final int statusCode;
  ApiException(this.message, this.statusCode);

  @override
  String toString() => message;
}

void showApiError(BuildContext context, Object error) {
  String msg;
  if (error is ApiException) {
    msg = error.message;
  } else {
    final errStr = error.toString();
    if (errStr.contains('ClientException') ||
        errStr.contains('SocketException') ||
        errStr.contains('Failed to fetch') ||
        errStr.contains('Connection refused') ||
        errStr.contains('NetworkError')) {
      msg = 'Error de conexión: No se pudo comunicar con el servidor. '
            'Verifica que el servicio esté ejecutándose y accesible.';
    } else {
      msg = errStr;
    }
  }
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(msg),
      backgroundColor: Colors.redAccent,
      duration: const Duration(seconds: 4),
    ),
  );
}
