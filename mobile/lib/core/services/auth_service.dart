import 'package:flutter/foundation.dart';

import '../api/api_client.dart';
import '../api/constructx_api.dart';
import '../models/modelos.dart';
import 'almacen.dart';
import 'carrito_service.dart';
import 'sync_service.dart';

/// Sesión del usuario. Guarda token y usuario en el teléfono.
class AuthService extends ChangeNotifier {
  AuthService({required this.api, required Almacen almacen, required CarritoService carrito})
      : _almacen = almacen, // ignore: prefer_initializing_formals
        _carrito = carrito { // ignore: prefer_initializing_formals
    _restaurar();
    api.http.alExpirarSesion = () => logout(motivo: 'Tu sesión expiró o la cuenta fue desactivada.');
  }

  static const _claveToken = 'cx_token';
  static const _claveUsuario = 'cx_usuario';

  final ConstructxApi api;
  final Almacen _almacen;
  final CarritoService _carrito;

  Usuario? _usuario;
  Usuario? get usuario => _usuario;
  bool get autenticado => _usuario != null;
  Rol? get rol => _usuario?.rol;
  bool get esCliente => _usuario?.rol == Rol.cliente;
  bool get esPersonal => _usuario != null && _usuario!.rol.esPersonal;

  /// Mensaje a mostrar tras un cierre de sesión forzado.
  String? avisoCierre;

  ApiClient get _http => api.http;

  void _restaurar() {
    final token = _almacen.leer(_claveToken);
    final u = _almacen.leer(_claveUsuario);
    if (token is String && u is Map<String, dynamic>) {
      _http.token = token;
      _usuario = Usuario.fromJson(u);
    }
  }

  Future<Usuario> login(String email, String password) async {
    final r = await api.login(email, password);
    await _guardar(r.token, r.usuario);
    return r.usuario;
  }

  Future<Usuario> registrar({
    required String nombre,
    required String email,
    required String password,
    String? telefono,
    String? empresa,
    String? direccion,
  }) async {
    final r = await api.registro(
        nombre: nombre, email: email, password: password, telefono: telefono, empresa: empresa, direccion: direccion);
    await _guardar(r.token, r.usuario);
    return r.usuario;
  }

  Future<void> actualizarPerfil(Map<String, dynamic> cambios) async {
    final u = await api.actualizarPerfil(cambios);
    _usuario = u;
    await _almacen.guardar(_claveUsuario, u.toJson());
    notifyListeners();
  }

  /// Cierra sesión y limpia TODO lo de la sesión en el teléfono (incluido el carrito).
  Future<void> logout({String? motivo}) async {
    _http.token = null;
    _usuario = null;
    avisoCierre = motivo;
    _carrito.vaciar();
    await _almacen.borrar(_claveToken);
    await _almacen.borrar(_claveUsuario);
    notifyListeners();
  }

  Future<void> _guardar(String token, Usuario u) async {
    _http.token = token;
    _usuario = u;
    avisoCierre = null;
    await _almacen.guardar(_claveToken, token);
    await _almacen.guardar(_claveUsuario, u.toJson());
    notifyListeners();
  }

  /// Pantalla de inicio de cada rol.
  static String inicioDe(Rol? rol) => switch (rol) {
        Rol.admin => '/panel/dashboard',
        Rol.bodeguero => '/panel/fletes',
        Rol.residente => '/panel/campo',
        _ => '/',
      };
}

/// Después de restablecer los datos de demostración las cuentas cambian: se cierra la sesión
/// y se descarta lo que estaba guardado en el teléfono (cola sin señal y obra en caché).
Future<void> cerrarPorRestablecer({required AuthService auth, required SyncService sync, required Almacen almacen}) async {
  sync.vaciar();
  await almacen.borrar('cx_cache_obra');
  await auth.logout(motivo: 'Se restablecieron los datos de demostración. Vuelve a entrar con una cuenta de prueba.');
}
