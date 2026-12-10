import 'dart:convert';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

class StorageService {
  static const String _keyToken = 'auth_token';
  static const String _keyMatricula = 'captain_matricula';
  static const String _keyUserData = 'user_data_json';

  static const _secure = FlutterSecureStorage();
  SharedPreferences? _prefs;

  Future<SharedPreferences> get _instance async {
    _prefs ??= await SharedPreferences.getInstance();
    return _prefs!;
  }

  /// Guarda el token de sesión recibido en el login
  Future<void> saveToken(String token) async {
    final prefs = await _instance;
    if (await getToken() != token) {
      await _clearPrivateCache(prefs);
    }
    await _secure.write(key: _keyToken, value: token);
    await prefs.remove(_keyToken);
  }

  /// Obtiene el token guardado
  Future<String?> getToken() async {
    final prefs = await _instance;
    final token = await _secure.read(key: _keyToken);
    if (token != null) return token;
    final legacy = prefs.getString(_keyToken);
    if (legacy != null) {
      await _secure.write(key: _keyToken, value: legacy);
      await prefs.remove(_keyToken);
    }
    return legacy;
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
    final data = jsonDecode(userJson);
    if (data is Map) data.remove('token');
    await prefs.setString(_keyUserData, jsonEncode(data));
  }

  /// Obtiene el JSON del usuario guardado
  Future<String?> getUserData() async {
    final prefs = await _instance;
    final raw = prefs.getString(_keyUserData);
    if (raw == null) return null;
    try {
      final data = jsonDecode(raw);
      if (data is Map && data.containsKey('token')) {
        data.remove('token');
        final clean = jsonEncode(data);
        await prefs.setString(_keyUserData, clean);
        return clean;
      }
    } catch (_) {}
    return raw;
  }

  /// Limpia la sesión local (en caso de logout o HTTP 401)
  Future<void> clearSession() async {
    final prefs = await _instance;
    await _secure.delete(key: _keyToken);
    await prefs.remove(_keyToken);
    await prefs.remove(_keyUserData);
    await _clearPrivateCache(prefs);
  }
  Future<void> _clearPrivateCache(SharedPreferences prefs) async {
    for (final key in prefs.getKeys().where((k) => k.startsWith('offline_private_')).toList()) {
      await prefs.remove(key);
    }
  }
}
