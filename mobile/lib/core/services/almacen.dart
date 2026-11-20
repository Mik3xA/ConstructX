import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// Almacenamiento local clave → JSON (SharedPreferences). En pruebas se usa
/// `SharedPreferences.setMockInitialValues({})`.
class Almacen {
  Almacen(this._prefs);
  final SharedPreferences _prefs;

  static Future<Almacen> abrir() async => Almacen(await SharedPreferences.getInstance());

  dynamic leer(String clave) {
    final raw = _prefs.getString(clave);
    if (raw == null) return null;
    try {
      return jsonDecode(raw);
    } catch (_) {
      return null;
    }
  }

  Future<void> guardar(String clave, Object? valor) =>
      valor == null ? _prefs.remove(clave) : _prefs.setString(clave, jsonEncode(valor));

  Future<void> borrar(String clave) => _prefs.remove(clave);
}
