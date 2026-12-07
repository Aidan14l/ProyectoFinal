import 'package:shared_preferences/shared_preferences.dart';

class StorageService {
  static const String _keyToken = 'auth_token';
  static const String _keyMatricula = 'captain_matricula';
  static const String _keyUserData = 'user_data_json';

  SharedPreferences? _prefs;

  Future<SharedPreferences> get _instance async {
    _prefs ??= await SharedPreferences.getInstance();
    return _prefs!;
  }

  /// Guarda el token de sesión recibido en el login
  Future<void> saveToken(String token) async {
    final prefs = await _instance;
    await prefs.setString(_keyToken, token);
  }

  /// Obtiene el token guardado
  Future<String?> getToken() async {
    final prefs = await _instance;
    return prefs.getString(_keyToken);
  }

  /// Guarda la matrícula configurada
  Future<void> saveMatricula(String matricula) async {
    final prefs = await _instance;
    await prefs.setString(_keyMatricula, matricula);
  }

  /// Obtiene la matrícula configurada
  Future<String?> getMatricula() async {
    final prefs = await _instance;
    return prefs.getString(_keyMatricula);
  }

  /// Guarda los datos del usuario en formato JSON String
  Future<void> saveUserData(String userJson) async {
    final prefs = await _instance;
    await prefs.setString(_keyUserData, userJson);
  }

  /// Obtiene el JSON del usuario guardado
  Future<String?> getUserData() async {
    final prefs = await _instance;
    return prefs.getString(_keyUserData);
  }

  /// Limpia la sesión local (en caso de logout o HTTP 401)
  Future<void> clearSession() async {
    final prefs = await _instance;
    await prefs.remove(_keyToken);
    await prefs.remove(_keyUserData);
  }
}
