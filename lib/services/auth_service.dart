import 'dart:convert';
import '../core/network/api_client.dart';
import '../core/services/storage_service.dart';
import '../models/user_model.dart';

class AuthService {
  final ApiClient _apiClient;
  final StorageService _storageService = StorageService();

  AuthService({ApiClient? apiClient}) : _apiClient = apiClient ?? ApiClient();

  /// Registro de usuario
  Future<Map<String, dynamic>> register({
    required String name,
    required String email,
    required String password,
    String? phone,
  }) async {
    final response = await _apiClient.post(
      '/auth/register',
      body: {
        'name': name,
        'nombre': name,
        'email': email,
        'correo': email,
        'password': password,
        'clave': password,
        'phone': phone,
      },
    );
    return response is Map<String, dynamic> ? response : {'success': true, 'data': response};
  }

  /// Inicio de sesión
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
      if (response.containsKey('token')) {
        token = response['token'].toString();
      } else if (response.containsKey('data') && response['data'] is Map && response['data'].containsKey('token')) {
        token = response['data']['token'].toString();
      }

      if (response.containsKey('user') && response['user'] is Map) {
        userDataMap = Map<String, dynamic>.from(response['user']);
      } else if (response.containsKey('usuario') && response['usuario'] is Map) {
        userDataMap = Map<String, dynamic>.from(response['usuario']);
      } else if (response.containsKey('data') && response['data'] is Map) {
        userDataMap = Map<String, dynamic>.from(response['data']);
      } else {
        userDataMap = Map<String, dynamic>.from(response);
      }
    }

    if (token.isNotEmpty) {
      await _storageService.saveToken(token);
      userDataMap['token'] = token;
    }

    final user = UserModel.fromJson(userDataMap);
    await _storageService.saveUserData(jsonEncode(user.toJson()));
    return user;
  }

  /// Recuperar clave: Retorna la respuesta del servidor (incluye clave temporal si la API genera una)
  Future<Map<String, dynamic>> recoverPassword(String email) async {
    final response = await _apiClient.post(
      '/auth/recover',
      body: {'email': email, 'correo': email},
    );

    if (response is Map<String, dynamic>) {
      return response;
    }
    return {'message': 'Solicitud enviada correctamente', 'raw': response};
  }

  /// Cambiar clave
  Future<bool> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    final response = await _apiClient.post(
      '/auth/change-password',
      body: {
        'currentPassword': currentPassword,
        'password': currentPassword,
        'clave_actual': currentPassword,
        'newPassword': newPassword,
        'nueva_clave': newPassword,
      },
    );
    return response != null;
  }

  /// Cargar usuario guardado en sesión local
  Future<UserModel?> getSavedUser() async {
    final userJson = await _storageService.getUserData();
    if (userJson != null) {
      try {
        return UserModel.fromJson(jsonDecode(userJson));
      } catch (_) {}
    }
    return null;
  }

  /// Cerrar sesión
  Future<void> logout() async {
    await _storageService.clearSession();
  }
}
