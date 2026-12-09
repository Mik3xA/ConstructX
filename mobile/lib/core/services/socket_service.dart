import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:socket_io_client/socket_io_client.dart' as io;

import '../config.dart';

/// Evento recibido del servidor (ver "Eventos en tiempo real" en docs/api.md).
class EventoServidor {
  EventoServidor(this.nombre, this.datos);
  final String nombre;
  final dynamic datos;
}

/// Conexión Socket.io autenticada con el JWT de la sesión.
class SocketService extends ChangeNotifier {
  SocketService({String? servidor}) : _servidor = servidor ?? Config.servidor;

  static const eventos = [
    'nuevo_flete',
    'flete_actualizado',
    'inventario_actualizado',
    'alerta_naranja',
    'solicitud_material',
    'solicitud_actualizada',
    'stock_bajo',
    'mensaje_contacto',
    'datos_restablecidos',
  ];

  final String _servidor;
  io.Socket? _socket;
  final _controlador = StreamController<EventoServidor>.broadcast();

  Stream<EventoServidor> get stream => _controlador.stream;
  Stream<EventoServidor> on(String evento) => stream.where((e) => e.nombre == evento);

  bool _conectado = false;
  bool get conectado => _conectado;

  void conectar(String token) {
    desconectar();
    final s = io.io(
      _servidor,
      io.OptionBuilder().setTransports(['websocket']).setAuth({'token': token}).disableAutoConnect().enableForceNew().build(),
    );
    s.onConnect((_) => _estado(true));
    s.onDisconnect((_) => _estado(false));
    s.onConnectError((_) => _estado(false));
    for (final e in eventos) {
      s.on(e, (datos) => _controlador.add(EventoServidor(e, datos)));
    }
    s.connect();
    _socket = s;
  }

  void desconectar() {
    _socket?.dispose();
    _socket = null;
    _estado(false);
  }

  void _estado(bool v) {
    if (_conectado == v) return;
    _conectado = v;
    notifyListeners();
  }

  @override
  void dispose() {
    desconectar();
    _controlador.close();
    super.dispose();
  }
}
