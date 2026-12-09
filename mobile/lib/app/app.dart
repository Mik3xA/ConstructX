import 'dart:async';

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../core/api/constructx_api.dart';
import '../core/logic/reglas.dart';
import '../core/models/modelos.dart';
import '../core/services/almacen.dart';
import '../core/services/auth_service.dart';
import '../core/services/carrito_service.dart';
import '../core/services/socket_service.dart';
import '../core/services/sync_service.dart';
import '../core/services/tema_service.dart';
import '../core/theme/tema.dart';
import '../features/comun/widgets.dart';
import 'router.dart';

/// Dependencias de la app (en pruebas se arman con un ApiClient simulado).
class Dependencias {
  Dependencias({required this.api, required this.almacen, SocketService? socket})
      : carrito = CarritoService(almacen),
        socket = socket ?? SocketService(),
        tema = TemaService(almacen) {
    auth = AuthService(api: api, almacen: almacen, carrito: carrito);
    sync = SyncService(api: api, almacen: almacen, usuarioActual: () => auth.usuario?.id);
  }

  final ConstructxApi api;
  final Almacen almacen;
  final CarritoService carrito;
  final SocketService socket;
  final TemaService tema;
  late final AuthService auth;
  late final SyncService sync;
}

class ConstructxApp extends StatefulWidget {
  const ConstructxApp({super.key, required this.deps, this.tiempoReal = true});
  final Dependencias deps;

  /// En pruebas de widgets se desactiva Socket.io y la sincronización periódica.
  final bool tiempoReal;

  @override
  State<ConstructxApp> createState() => _ConstructxAppState();
}

class _ConstructxAppState extends State<ConstructxApp> {
  late final GoRouter _router = crearRouter(widget.deps.auth);
  final _subs = <StreamSubscription<EventoServidor>>[];
  /// Token de la sesión activa (null = sin sesión).
  String? _tokenConectado;

  Dependencias get d => widget.deps;

  @override
  void initState() {
    super.initState();
    d.auth.addListener(_alCambiarSesion);
    _router.routerDelegate.addListener(limpiarAvisoAlNavegar);
    if (widget.tiempoReal) {
      d.sync.iniciarAutomatico();
      d.socket.addListener(_alCambiarConexion);
      _subs.add(d.socket.stream.listen(_notificar));
    }
    _alCambiarSesion();
  }

  /// Conecta/desconecta el tiempo real y envía la cola offline al iniciar sesión.
  void _alCambiarSesion() {
    final token = d.api.http.token;
    if (d.auth.avisoCierre != null) {
      mostrarAviso('Sesión cerrada', detalle: d.auth.avisoCierre, tipo: TipoAviso.alerta);
      d.auth.avisoCierre = null;
    }
    if (token == _tokenConectado) return;
    final cerroSesion = _tokenConectado != null && token == null;
    _tokenConectado = token;
    // Al cerrar sesión (o si la cuenta se desactiva) se vuelve a la tienda, como en la web
    if (cerroSesion) _router.go('/');
    if (!widget.tiempoReal) return;
    if (token == null) {
      d.socket.desconectar();
    } else {
      d.socket.conectar(token);
      d.sync.sincronizar();
    }
  }

  /// Al volver la señal (se reconecta el tiempo real) se envía la cola de inmediato.
  bool _enLinea = false;
  void _alCambiarConexion() {
    final ahora = d.socket.conectado;
    if (ahora && !_enLinea) d.sync.sincronizar();
    _enLinea = ahora;
  }

  /// Notificaciones en vivo según el rol (las mismas de la web).
  void _notificar(EventoServidor e) {
    final rol = d.auth.rol;
    final datos = e.datos;
    switch (e.nombre) {
      case 'nuevo_flete' when rol == Rol.admin || rol == Rol.bodeguero:
        final p = Pedido.fromJson((datos as Map).cast<String, dynamic>());
        mostrarAviso('Nuevo pedido de flete',
            detalle: '${p.clienteNombre} · ${mxn(p.total)} · ${p.detalles.length} material(es)', tipo: TipoAviso.pedido);
      case 'flete_actualizado' when rol == Rol.cliente:
        final p = Pedido.fromJson((datos as Map).cast<String, dynamic>());
        mostrarAviso('Tu pedido ${p.folio} está ${p.estado.etiqueta.toLowerCase()}',
            detalle: p.chofer != null && p.estado == EstadoPedido.enRuta ? 'Chofer: ${p.chofer} · ${p.vehiculo}' : null,
            tipo: p.estado == EstadoPedido.entregado ? TipoAviso.exito : TipoAviso.info);
      case 'solicitud_material' when rol == Rol.admin || rol == Rol.bodeguero:
        final s = (datos as Map).cast<String, dynamic>();
        mostrarAviso('Nueva solicitud de material',
            detalle: '${s['solicitante_nombre']}: ${s['cantidad']} ${s['unidad']} de ${s['material_nombre']}');
      case 'solicitud_actualizada' when rol == Rol.residente:
        final s = (datos as Map).cast<String, dynamic>();
        final ok = s['estado'] == 'APROBADA';
        mostrarAviso(ok ? 'Solicitud aprobada' : 'Solicitud rechazada',
            detalle: ok ? '${s['material_nombre']} va en camino a la obra' : 'Motivo: ${s['motivo_rechazo']}',
            tipo: ok ? TipoAviso.exito : TipoAviso.alerta);
      case 'stock_bajo' when rol == Rol.admin || rol == Rol.bodeguero:
        final lista = (datos as List).map((x) => (x as Map)['nombre']).join(', ');
        mostrarAviso('Stock bajo el punto de reorden', detalle: lista, tipo: TipoAviso.alerta);
      case 'alerta_naranja' when rol == Rol.admin:
        mostrarAviso('Posible merma detectada', detalle: (datos as Map)['mensaje'] as String?, tipo: TipoAviso.alerta);
      case 'mensaje_contacto' when rol == Rol.admin:
        final m = (datos as Map).cast<String, dynamic>();
        mostrarAviso('Nuevo mensaje de contacto', detalle: '${m['nombre']}: ${m['asunto']}');
      case 'datos_restablecidos' when d.auth.autenticado:
        cerrarPorRestablecer(auth: d.auth, sync: d.sync, almacen: d.almacen);
      default:
        break;
    }
  }

  @override
  void dispose() {
    d.auth.removeListener(_alCambiarSesion);
    _router.routerDelegate.removeListener(limpiarAvisoAlNavegar);
    d.socket.removeListener(_alCambiarConexion);
    for (final s in _subs) {
      s.cancel();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider.value(value: d.api),
        Provider.value(value: d.almacen),
        ChangeNotifierProvider.value(value: d.auth),
        ChangeNotifierProvider.value(value: d.carrito),
        ChangeNotifierProvider.value(value: d.socket),
        ChangeNotifierProvider.value(value: d.sync),
        ChangeNotifierProvider.value(value: d.tema),
      ],
      child: Consumer<TemaService>(
        builder: (context, tema, _) => MaterialApp.router(
          title: 'ConstructX',
          debugShowCheckedModeBanner: false,
          theme: Tema.claro(),
          darkTheme: Tema.oscuro(),
          themeMode: tema.modo,
          scaffoldMessengerKey: mensajeroGlobal,
          routerConfig: _router,
        ),
      ),
    );
  }
}
