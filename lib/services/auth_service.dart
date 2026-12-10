import 'dart:convert';
import '../core/network/api_client.dart';
import '../core/services/storage_service.dart';
import '../models/user_model.dart';

class AuthService {
  final ApiClient _apiClient;
  final StorageService _storageService = StorageService();

  AuthService({ApiClient? apiClient}) : _apiClient = apiClient ?? ApiClient();

  /// POST /usuarios
  Future<Map<String, dynamic>> register({
    required String name,
    required String email,
    required String password,
    String? phone,
  }) async {
    final parts = name.trim().split(RegExp(r'\s+'));
    final firstName = parts.first;
    final lastName = parts.length > 1 ? parts.sublist(1).join(' ') : 'Usuario';

    final response = await _apiClient.post(
      '/usuarios',
      body: {
        'name': firstName,
        'nombre': firstName,
        'lastName': lastName,
        'apellido': lastName,
        'email': email,
        'correo': email,
        'password': password,
        'clave': password,
        if (phone != null && phone.isNotEmpty) 'phone': phone,
        if (phone != null && phone.isNotEmpty) 'telefono': phone,
      },
    );
    return response is Map<String, dynamic>
        ? response
        : {'success': true, 'data': response};
  }

  /// POST /auth/login
  Future<UserModel> login({required String email, required String password}) async {
    final response = await _apiClient.post(
      '/auth/login',
      body: {
        'email': email,
        'correo': email,
        'password': password,
        'clave': password,
      },
    );

    Map<String, dynamic> userDataMap = {};
    String token = '';

    if (response is Map<String, dynamic>) {
      if (response['token'] != null && response['token'].toString().isNotEmpty) {
        token = response['token'].toString();
      } else if (response['data'] is Map && response['data']['token'] != null) {
        token = response['data']['token'].toString();
      } else if (response['datos'] is Map && response['datos']['token'] != null) {
        token = response['datos']['token'].toString();
      }

      if (response['user'] is Map) {
        userDataMap = Map<String, dynamic>.from(response['user']);
      } else if (response['usuario'] is Map) {
        userDataMap = Map<String, dynamic>.from(response['usuario']);
      } else if (response['data'] is Map) {
        userDataMap = Map<String, dynamic>.from(response['data']);
      } else if (response['datos'] is Map) {
        userDataMap = Map<String, dynamic>.from(response['datos']);
      } else {
        userDataMap = Map<String, dynamic>.from(response);
      }
    }

    if (token.isEmpty) {
      throw Exception('La API no devolvió un token de sesión');
    }
    if (response is Map && (response['force_change'] == true || response['mustChangePassword'] == true || response['debe_cambiar_clave'] == true)) {
      userDataMap['mustChangePassword'] = true;
    }
    if (token.isNotEmpty) {
      await _storageService.saveToken(token);
      userDataMap['token'] = token;
    }

    final user = UserModel.fromJson(userDataMap);
    await _storageService.saveUserData(jsonEncode(user.toJson()));
    return user;
  }

  /// GET /auth/me
  Future<UserModel?> getCurrentUser() async {
    final response = await _apiClient.get('/auth/me');

    Map<String, dynamic> userDataMap = {};
    if (response is Map<String, dynamic>) {
      if (response['user'] is Map) {
        userDataMap = Map<String, dynamic>.from(response['user']);
      } else if (response['usuario'] is Map) {
        userDataMap = Map<String, dynamic>.from(response['usuario']);
      } else if (response['data'] is Map) {
        userDataMap = Map<String, dynamic>.from(response['data']);
      } else if (response['datos'] is Map) {
        userDataMap = Map<String, dynamic>.from(response['datos']);
      } else {
        userDataMap = Map<String, dynamic>.from(response);
      }
    }

    if (userDataMap.isNotEmpty) {
      final user = UserModel.fromJson(userDataMap);
      await _storageService.saveUserData(jsonEncode(user.toJson()));
      return user;
    }
    return null;
  }

  /// POST /auth/reset
  Future<Map<String, dynamic>> recoverPassword(String email) async {
    final response = await _apiClient.post(
      '/auth/reset',
      body: {'email': email, 'correo': email},
    );

    if (response is Map<String, dynamic>) {
      return response;
    }
    return {'message': 'Solicitud enviada correctamente', 'raw': response};
  }

  /// POST /auth/cambiar-clave
  Future<bool> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    final response = await _apiClient.post(
      '/auth/cambiar-clave',
      body: {
        'currentPassword': currentPassword,
        'password': currentPassword,
        'clave_actual': currentPassword,
        'newPassword': newPassword,
        'nueva_clave': newPassword,
        'clave_nueva': newPassword,
      },
    );
    if (response is Map && response['ok'] == false) {
      throw Exception(response['error'] ?? response['mensaje'] ?? 'No se pudo cambiar la clave');
    }
    final saved = await getSavedUser();
    if (saved != null) {
      await _storageService.saveUserData(jsonEncode(saved.copyWith(mustChangePassword: false).toJson()));
    }
    return true;
  }

  Future<UserModel?> getSavedUser() async {
    if ((await _storageService.getToken())?.isNotEmpty != true) return null;
    final userJson = await _storageService.getUserData();
    if (userJson != null) {
      try {
        return UserModel.fromJson(jsonDecode(userJson));
      } catch (_) {}
    }
    return null;
  }

  /// POST /auth/logout
  Future<void> logout() async {
    try {
      await _apiClient.post('/auth/logout');
    } catch (_) {
      // sin red o token vencido: se limpia la sesion igual
    } finally {
      await _storageService.clearSession();
    }
  }
}