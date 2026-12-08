import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config.dart';
import 'api_exception.dart';

/// Cliente HTTP del backend. Inyecta el JWT y traduce errores a [ApiException].
/// El `http.Client` es inyectable para poder probar con respuestas simuladas.
class ApiClient {
  ApiClient({http.Client? cliente, String? baseUrl})
      : _http = cliente ?? http.Client(),
        baseUrl = baseUrl ?? Config.api;

  final http.Client _http;
  final String baseUrl;

  /// Token de la sesión actual (lo fija AuthService).
  String? token;

  /// Se invoca cuando el servidor responde 401 en una ruta protegida (sesión inválida).
  void Function()? alExpirarSesion;

  Future<dynamic> get(String ruta, {Map<String, String?>? query}) => _enviar('GET', ruta, query: query);
  Future<dynamic> post(String ruta, [Object? cuerpo]) => _enviar('POST', ruta, cuerpo: cuerpo);
  Future<dynamic> patch(String ruta, [Object? cuerpo]) => _enviar('PATCH', ruta, cuerpo: cuerpo);

  /// Texto plano (p. ej. el HTML del recibo).
  Future<String> getTexto(String ruta) async {
    final r = await _crudo('GET', ruta);
    _validar(r, ruta);
    return utf8.decode(r.bodyBytes);
  }

  Future<dynamic> _enviar(String metodo, String ruta, {Object? cuerpo, Map<String, String?>? query}) async {
    final r = await _crudo(metodo, ruta, cuerpo: cuerpo, query: query);
    _validar(r, ruta);
    if (r.bodyBytes.isEmpty) return null;
    return jsonDecode(utf8.decode(r.bodyBytes));
  }

  /// Un servidor gratuito (Render) que estaba dormido tarda hasta ~1 min en despertar.
  static const tiempoMaximo = Duration(seconds: 30);

  /// Despierta al servidor sin esperar respuesta (se llama al abrir la app).
  void despertar() {
    _http.get(Uri.parse('$baseUrl/health')).timeout(const Duration(seconds: 90)).then((_) {}, onError: (_) {});
  }

  Future<http.Response> _crudo(String metodo, String ruta, {Object? cuerpo, Map<String, String?>? query}) async {
    final params = <String, String>{
      for (final e in (query ?? {}).entries)
        if (e.value != null && e.value!.isNotEmpty) e.key: e.value!,
    };
    final uri = Uri.parse('$baseUrl$ruta').replace(queryParameters: params.isEmpty ? null : params);
    final req = http.Request(metodo, uri)
      ..headers['content-type'] = 'application/json'
      ..headers['accept'] = 'application/json';
    if (token != null) req.headers['authorization'] = 'Bearer $token';
    if (cuerpo != null) req.body = jsonEncode(cuerpo);
    try {
      return await http.Response.fromStream(await _http.send(req).timeout(tiempoMaximo));
    } on TimeoutException {
      throw ApiException(0, 'El servidor tardó demasiado en responder. Si nadie lo usaba, está despertando: espera un minuto y toca Reintentar.');
    } catch (e) {
      if (e is ApiException) rethrow;
      throw ApiException(0, 'No hay conexión con el servidor.');
    }
  }

  void _validar(http.Response r, String ruta) {
    if (r.statusCode >= 200 && r.statusCode < 300) return;
    String mensaje = 'Error ${r.statusCode}';
    Object? detalles;
    try {
      final cuerpo = jsonDecode(utf8.decode(r.bodyBytes));
      if (cuerpo is Map && cuerpo['error'] is String) mensaje = cuerpo['error'] as String;
      if (cuerpo is Map) detalles = cuerpo['details'];
    } catch (_) {}
    if (r.statusCode == 401 && !ruta.startsWith('/auth/login') && token != null) alExpirarSesion?.call();
    throw ApiException(r.statusCode, mensaje, detalles: detalles);
  }
}
