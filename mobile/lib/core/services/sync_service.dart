import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import '../api/api_exception.dart';
import '../api/constructx_api.dart';
import '../config.dart';
import 'almacen.dart';

/// Operación guardada sin conexión.
class Pendiente {
  Pendiente({required this.id, required this.tipo, required this.usuarioId, required this.datos, required this.creado, this.descripcion = ''});

  /// uuid del movimiento/pedido (o id propio para avances): garantiza idempotencia.
  final String id;

  /// 'movimiento' | 'avance' | 'pedido'
  final String tipo;
  final String usuarioId;
  final Map<String, dynamic> datos;
  final DateTime creado;
  final String descripcion;

  Map<String, dynamic> toJson() => {
        'id': id,
        'tipo': tipo,
        'usuario_id': usuarioId,
        'datos': datos,
        'creado': creado.toIso8601String(),
        'descripcion': descripcion,
      };

  factory Pendiente.fromJson(Map<String, dynamic> j) => Pendiente(
        id: j['id'] as String,
        tipo: j['tipo'] as String,
        usuarioId: j['usuario_id'] as String,
        datos: (j['datos'] as Map).cast<String, dynamic>(),
        creado: DateTime.parse(j['creado'] as String),
        descripcion: (j['descripcion'] ?? '') as String,
      );
}

/// Resultado de una operación que pudo hacerse en línea o quedar en cola.
enum ResultadoEnvio { enviado, enCola }

/// Cola Offline-First. Si no hay conexión, las operaciones se guardan en el teléfono
/// con su UUID y se envían con POST /api/sync al volver la señal. El servidor ignora
/// los UUID repetidos, así que reintentar nunca duplica nada.
class SyncService extends ChangeNotifier {
  // ignore: prefer_initializing_formals
  SyncService({required this.api, required Almacen almacen, this.usuarioActual}) : _almacen = almacen {
    _leer();
  }

  static const _clave = 'cx_cola_sync';
  static const _uuid = Uuid();

  final ConstructxApi api;
  final Almacen _almacen;

  /// Devuelve el id del usuario con sesión (lo conecta la app).
  String? Function()? usuarioActual;

  List<Pendiente> _cola = [];
  final List<String> errores = [];
  bool _sincronizando = false;
  DateTime? ultimaSync;
  Timer? _timer;

  List<Pendiente> get cola => List.unmodifiable(_cola);
  List<Pendiente> get mios => _cola.where((p) => p.usuarioId == usuarioActual?.call()).toList();
  int get pendientes => mios.length;
  bool get sincronizando => _sincronizando;

  static String nuevoUuid() => _uuid.v4();

  void iniciarAutomatico() {
    _timer?.cancel();
    _timer = Timer.periodic(Config.intervaloSync, (_) => sincronizar());
  }

  /// Intenta [enLinea]; si no hay conexión guarda la operación en la cola.
  Future<ResultadoEnvio> enviarOEncolar({
    required String tipo,
    required Map<String, dynamic> datos,
    required Future<void> Function() enLinea,
    String descripcion = '',
  }) async {
    try {
      await enLinea().timeout(Config.limiteEnvioEnCola);
      return ResultadoEnvio.enviado;
    } on TimeoutException {
      // Wi-Fi sin internet o servidor dormido: se guarda; al reenviar, el uuid evita duplicados.
      encolar(tipo, datos, descripcion: descripcion);
      return ResultadoEnvio.enCola;
    } on ApiException catch (e) {
      if (!e.sinConexion) rethrow; // error de negocio: se muestra al usuario
      encolar(tipo, datos, descripcion: descripcion);
      return ResultadoEnvio.enCola;
    }
  }

  void encolar(String tipo, Map<String, dynamic> datos, {String descripcion = ''}) {
    final usuario = usuarioActual?.call();
    if (usuario == null) throw StateError('Se requiere sesión para guardar sin conexión');
    final id = (datos['uuid'] as String?) ?? nuevoUuid();
    if (_cola.any((p) => p.id == id)) return; // ya estaba
    _cola.add(Pendiente(id: id, tipo: tipo, usuarioId: usuario, datos: {...datos}, creado: DateTime.now(), descripcion: descripcion));
    _guardar();
  }

  /// Envía las operaciones del usuario actual. Devuelve cuántas quedaron aplicadas.
  Future<int> sincronizar() async {
    final lote = mios;
    if (lote.isEmpty || _sincronizando) return 0;
    _sincronizando = true;
    notifyListeners();
    try {
      final r = await api.sync({
        'last_sync': ultimaSync?.toUtc().toIso8601String(),
        'movimientos': [for (final p in lote.where((p) => p.tipo == 'movimiento')) p.datos],
        'fases_avance': [for (final p in lote.where((p) => p.tipo == 'avance')) p.datos],
        'pedidos': [for (final p in lote.where((p) => p.tipo == 'pedido')) p.datos],
      });
      // El servidor respondió: TODO el lote quedó procesado (aplicado, duplicado o rechazado).
      // Los rechazos son de negocio (p. ej. sin stock): reintentar no los arregla, se informan.
      final res = (r['resultado'] as Map).cast<String, dynamic>();
      var aplicados = 0;
      for (final grupo in ['movimientos', 'fases_avance', 'pedidos']) {
        final g = (res[grupo] as Map).cast<String, dynamic>();
        aplicados += (g['aplicados'] as List).length;
        for (final rec in g['rechazados'] as List) {
          errores.add('${rec['error']}');
        }
      }
      final ids = lote.map((p) => p.id).toSet();
      _cola.removeWhere((p) => ids.contains(p.id));
      ultimaSync = DateTime.parse(r['server_time'] as String);
      _guardar();
      return aplicados;
    } on ApiException {
      return 0; // sigue sin conexión: se reintenta después
    } finally {
      _sincronizando = false;
      notifyListeners();
    }
  }

  /// Descarta todo lo pendiente (p. ej. después de restablecer los datos de demostración).
  void vaciar() {
    _cola = [];
    errores.clear();
    ultimaSync = null;
    _guardar();
  }

  void _leer() {
    final raw = _almacen.leer(_clave);
    if (raw is List) _cola = raw.map((e) => Pendiente.fromJson((e as Map).cast<String, dynamic>())).toList();
  }

  void _guardar() {
    _almacen.guardar(_clave, _cola.map((p) => p.toJson()).toList());
    notifyListeners();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}
