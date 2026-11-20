import 'dart:convert';

import 'package:constructx_app/core/api/api_client.dart';
import 'package:constructx_app/core/api/api_exception.dart';
import 'package:constructx_app/core/api/constructx_api.dart';
import 'package:constructx_app/core/models/modelos.dart';
import 'package:constructx_app/core/services/almacen.dart';
import 'package:constructx_app/core/services/auth_service.dart';
import 'package:constructx_app/core/services/carrito_service.dart';
import 'package:constructx_app/core/services/sync_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/servidor_falso.dart';

void main() {
  late ServidorFalso srv;
  late ConstructxApi api;
  late Almacen almacen;
  late CarritoService carrito;
  late AuthService auth;
  late SyncService sync;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    srv = ServidorFalso();
    api = ConstructxApi(ApiClient(cliente: srv.cliente, baseUrl: 'http://falso/api'));
    almacen = await Almacen.abrir();
    carrito = CarritoService(almacen);
    auth = AuthService(api: api, almacen: almacen, carrito: carrito);
    sync = SyncService(api: api, almacen: almacen, usuarioActual: () => auth.usuario?.id);
  });

  group('Sesión', () {
    test('login guarda la sesión y envía el JWT en las siguientes peticiones', () async {
      final u = await auth.login('bodega@constructx.mx', 'ConstructX123!');
      expect(u.rol, Rol.bodeguero);
      expect(AuthService.inicioDe(u.rol), '/panel/fletes');
      await api.inventario();
      expect(srv.peticiones.last.headers['authorization'], 'Bearer token-bodega@constructx.mx');
      // La sesión sobrevive a reiniciar la app
      final otra = AuthService(api: ConstructxApi(ApiClient(cliente: srv.cliente)), almacen: almacen, carrito: carrito);
      expect(otra.usuario?.email, 'bodega@constructx.mx');
    });

    test('credenciales inválidas => ApiException 401 con el mensaje del servidor', () async {
      await expectLater(
        auth.login('admin@constructx.mx', 'mala'),
        throwsA(isA<ApiException>().having((e) => e.status, 'status', 401).having((e) => e.mensaje, 'mensaje', 'Credenciales inválidas')),
      );
      expect(auth.autenticado, isFalse);
    });

    test('BUG corregido: cerrar sesión deja el carrito en cero', () async {
      await auth.login('cliente@constructx.mx', 'ConstructX123!');
      carrito.agregar(MaterialCx.fromJson(ServidorFalso.materiales.first), 3);
      expect(carrito.subtotal, 735);
      await auth.logout();
      expect(carrito.vacio, isTrue);
      expect(carrito.subtotal, 0);
      expect(CarritoService(almacen).vacio, isTrue, reason: 'tampoco debe reaparecer al reabrir la app');
      expect(api.http.token, isNull);
    });

    test('si el servidor responde 401 (cuenta desactivada) se cierra la sesión', () async {
      await auth.login('cliente@constructx.mx', 'ConstructX123!');
      srv.forzadas['GET /pedidos'] = (_) => http.Response(jsonEncode({'error': 'Sesión no válida'}), 401);
      await expectLater(api.pedidos(), throwsA(isA<ApiException>()));
      expect(auth.autenticado, isFalse);
      expect(auth.avisoCierre, isNotNull);
    });

    test('sin red => ApiException con sinConexion', () async {
      srv.sinRed = true;
      await expectLater(api.catalogoPublico(), throwsA(isA<ApiException>().having((e) => e.sinConexion, 'sinConexion', isTrue)));
    });
  });

  group('Cola Offline-First', () {
    test('sin red, el consumo se guarda en la cola y luego se sincroniza con su UUID', () async {
      await auth.login('residente@constructx.mx', 'ConstructX123!');
      srv.sinRed = true;
      final uuid = SyncService.nuevoUuid();
      final mov = {'uuid': uuid, 'tipo': 'CONSUMO_OBRA', 'material_id': 'm-cem', 'cantidad': 5, 'tarea_id': 't1'};
      final r = await sync.enviarOEncolar(tipo: 'movimiento', datos: mov, enLinea: () => api.registrarMovimiento(mov));
      expect(r, ResultadoEnvio.enCola);
      expect(sync.pendientes, 1);

      // Sigue sin red: no se pierde nada
      expect(await sync.sincronizar(), 0);
      expect(sync.pendientes, 1);

      // Vuelve la señal
      srv.sinRed = false;
      expect(await sync.sincronizar(), 1);
      expect(sync.pendientes, 0);
      final enviado = jsonDecode(srv.peticiones.last.body) as Map<String, dynamic>;
      expect(srv.peticiones.last.url.path, '/api/sync');
      expect((enviado['movimientos'] as List).single['uuid'], uuid);
    });

    test('la cola sobrevive a cerrar la app', () async {
      await auth.login('residente@constructx.mx', 'ConstructX123!');
      sync.encolar('avance', {'fase_id': 'f1', 'porcentaje_avance_real': 30, 'updated_at': '2026-11-19T10:00:00Z'});
      final reabierta = SyncService(api: api, almacen: almacen, usuarioActual: () => auth.usuario?.id);
      expect(reabierta.pendientes, 1);
    });

    test('la cola es por usuario: lo de un residente no se envía con la sesión de otro', () async {
      await auth.login('residente@constructx.mx', 'ConstructX123!');
      sync.encolar('movimiento', {'uuid': SyncService.nuevoUuid(), 'tipo': 'CONSUMO_OBRA', 'material_id': 'm-cem', 'cantidad': 1, 'tarea_id': 't1'});
      await auth.logout();
      await auth.login('bodega@constructx.mx', 'ConstructX123!');
      expect(sync.pendientes, 0);
      expect(await sync.sincronizar(), 0);
      expect(srv.peticiones.where((r) => r.url.path == '/api/sync'), isEmpty);
      await auth.logout();
      await auth.login('residente@constructx.mx', 'ConstructX123!');
      expect(sync.pendientes, 1);
      expect(await sync.sincronizar(), 1);
    });

    test('un error de negocio (p. ej. sin stock) NO se encola: se muestra al usuario', () async {
      await auth.login('cliente@constructx.mx', 'ConstructX123!');
      srv.forzadas['POST /pedidos'] = (_) => http.Response(jsonEncode({'error': 'Stock insuficiente'}), 409);
      await expectLater(
        sync.enviarOEncolar(tipo: 'pedido', datos: {'uuid': SyncService.nuevoUuid()}, enLinea: () => api.crearPedido({})),
        throwsA(isA<ApiException>().having((e) => e.status, 'status', 409)),
      );
      expect(sync.pendientes, 0);
    });
  });
}
