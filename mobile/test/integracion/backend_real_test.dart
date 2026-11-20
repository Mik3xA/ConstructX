// Pruebas de integración: el código de la app (API, Socket.io y cola offline) contra el
// BACKEND REAL. Se ejecutan con:  tool/test_integracion.sh
// (levanta el backend con una BD temporal y pasa --dart-define=BACKEND_URL=...).
@Tags(['integracion'])
library;

import 'dart:async';

import 'package:constructx_app/core/api/api_client.dart';
import 'package:constructx_app/core/api/api_exception.dart';
import 'package:constructx_app/core/api/constructx_api.dart';
import 'package:constructx_app/core/logic/reglas.dart';
import 'package:constructx_app/core/models/modelos.dart';
import 'package:constructx_app/core/services/almacen.dart';
import 'package:constructx_app/core/services/socket_service.dart';
import 'package:constructx_app/core/services/sync_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

const backend = String.fromEnvironment('BACKEND_URL');

Future<ConstructxApi> sesion(String email) async {
  final api = ConstructxApi(ApiClient(baseUrl: '$backend/api'));
  final r = await api.login(email, 'ConstructX123!');
  api.http.token = r.token;
  return api;
}

Future<SocketService> socketDe(ConstructxApi api) async {
  final s = SocketService(servidor: backend)..conectar(api.http.token!);
  final listo = Completer<void>();
  void ver() {
    if (s.conectado && !listo.isCompleted) listo.complete();
  }

  s.addListener(ver);
  await listo.future.timeout(const Duration(seconds: 5));
  s.removeListener(ver);
  return s;
}

Future<T> esperar<T>(Stream<EventoServidor> s, T Function(dynamic) f) =>
    s.first.timeout(const Duration(seconds: 5)).then((e) => f(e.datos));

void main() {
  if (backend.isEmpty) {
    test('integración con el backend (omitida: usa tool/test_integracion.sh)', () {}, skip: 'Falta BACKEND_URL');
    return;
  }

  late ConstructxApi admin, bodega, residente, cliente;
  setUpAll(() async {
    admin = await sesion('admin@constructx.mx');
    bodega = await sesion('bodega@constructx.mx');
    residente = await sesion('residente@constructx.mx');
    cliente = await sesion('cliente@constructx.mx');
  });

  test('tienda pública: catálogo sin cifra exacta de stock y tarifa de flete', () async {
    final publica = ConstructxApi(ApiClient(baseUrl: '$backend/api'));
    final cat = await publica.catalogoPublico();
    expect(cat.materiales.length, greaterThanOrEqualTo(13));
    expect(cat.materiales.every((m) => m.stock == null && m.disponibilidadPublica != null), isTrue);
    final info = await publica.info();
    expect(info.tarifa.base, 450);
    final acero = await publica.catalogoPublico(categoria: 'Acero');
    expect(acero.materiales.every((m) => m.categoria == 'Acero'), isTrue);
  });

  test('la app calcula el flete igual que el servidor', () async {
    final cat = await cliente.catalogo();
    final cem = cat.materiales.firstWhere((m) => m.sku == 'CEM-50KG');
    final cot = await cliente.cotizar([{'material_id': cem.id, 'cantidad': 10}]);
    final info = await cliente.info();
    expect(cot.subtotal, dinero(cem.precio * 10));
    expect(calcularFlete(cot.subtotal, info.tarifa), cot.costoFlete);
  });

  test('roles: cada cuenta solo accede a lo suyo (403 del servidor)', () async {
    Future<int> estado(Future<Object?> f) async {
      try {
        await f;
        return 200;
      } on ApiException catch (e) {
        return e.status;
      }
    }

    expect(await estado(cliente.dashboard()), 403);
    expect(await estado(cliente.inventario()), 403);
    expect(await estado(bodega.dashboard()), 403);
    expect(await estado(residente.pedidos()), 403);
    expect(await estado(residente.reporteVentas(7)), 403);
    expect(await estado(admin.dashboard()), 200);
    expect(await estado(admin.inventario()), 200, reason: 'el admin tiene acceso total');
  });

  test('pedido de flete en vivo: cliente compra → bodega recibe nuevo_flete → despacha con chofer → cliente recibe flete_actualizado', () async {
    final sBodega = await socketDe(bodega);
    final sCliente = await socketDe(cliente);
    addTearDown(() {
      sBodega.dispose();
      sCliente.dispose();
    });

    final cat = await cliente.catalogo();
    final varilla = cat.materiales.firstWhere((m) => m.sku == 'VAR-3/8');
    final stockAntes = varilla.stock!;
    final uuid = SyncService.nuevoUuid();

    final llega = esperar(sBodega.on('nuevo_flete'), (d) => Pedido.fromJson((d as Map).cast()));
    final p = await cliente.crearPedido({
      'uuid': uuid,
      'items': [{'material_id': varilla.id, 'cantidad': 4}],
      'notas': 'Prueba de la app Flutter',
    });
    expect(p.uuid, uuid);
    final enBodega = await llega;
    expect(enBodega.uuid, uuid);
    expect(enBodega.clienteNombre, 'Carlos Cliente');

    // Idempotencia: reenviar el mismo pedido no descuenta dos veces
    final otraVez = await cliente.crearPedido({'uuid': uuid, 'items': [{'material_id': varilla.id, 'cantidad': 4}]});
    expect(otraVez.duplicado, isTrue);
    final despues = (await cliente.catalogo()).materiales.firstWhere((m) => m.id == varilla.id);
    expect(despues.stock, stockAntes - 4);

    // Despacho con chofer → el cliente se entera en vivo
    final aviso = esperar(sCliente.on('flete_actualizado'), (d) => Pedido.fromJson((d as Map).cast()));
    await expectLater(bodega.cambiarEstado(uuid, EstadoPedido.enRuta), throwsA(isA<ApiException>().having((e) => e.status, 's', 400)),
        reason: 'sin chofer no se puede despachar');
    await bodega.cambiarEstado(uuid, EstadoPedido.enRuta, chofer: 'Luis Martínez', vehiculo: 'Rabón NL-3307', fechaEstimada: '2026-11-25');
    final act = await aviso;
    expect(act.estado, EstadoPedido.enRuta);
    expect(act.chofer, 'Luis Martínez');

    await bodega.cambiarEstado(uuid, EstadoPedido.entregado);
    final final_ = await cliente.pedido(uuid);
    expect(final_.estado, EstadoPedido.entregado);
    expect(final_.entregadoAt, isNotNull);
  });

  test('sin stock suficiente el pedido se rechaza con 409 y no se descuenta nada', () async {
    final cat = await cliente.catalogo();
    final grava = cat.materiales.firstWhere((m) => m.sku == 'GRA-M3');
    await expectLater(
      cliente.crearPedido({'items': [{'material_id': grava.id, 'cantidad': grava.stock! + 1}]}),
      throwsA(isA<ApiException>().having((e) => e.status, 'status', 409)),
    );
    expect((await cliente.catalogo()).materiales.firstWhere((m) => m.id == grava.id).stock, grava.stock);
  });

  test('offline-first: el residente reporta sin señal y al reconectar se sincroniza una sola vez', () async {
    SharedPreferences.setMockInitialValues({});
    final almacen = await Almacen.abrir();
    final proyecto = (await residente.proyectos()).first;
    final detalle = await residente.proyecto(proyecto.id);
    final tarea = detalle.fases.first.tareas.first;
    final arena = tarea.bom.firstWhere((l) => l.sku == 'ARE-M3');

    // 1) Sin red: misma sesión pero apuntando a un servidor inexistente
    final sinRed = ConstructxApi(ApiClient(baseUrl: 'http://127.0.0.1:9/api'))..http.token = residente.http.token;
    final syncSinRed = SyncService(api: sinRed, almacen: almacen, usuarioActual: () => 'u-residente');
    final uuid = SyncService.nuevoUuid();
    final mov = {'uuid': uuid, 'tipo': 'CONSUMO_OBRA', 'material_id': arena.materialId, 'cantidad': 2, 'tarea_id': tarea.id};
    final r = await syncSinRed.enviarOEncolar(tipo: 'movimiento', datos: mov, enLinea: () => sinRed.registrarMovimiento(mov));
    expect(r, ResultadoEnvio.enCola);
    expect(await syncSinRed.sincronizar(), 0);

    // 2) Vuelve la señal: la cola guardada en el teléfono se envía por /api/sync
    final syncConRed = SyncService(api: residente, almacen: almacen, usuarioActual: () => 'u-residente');
    expect(syncConRed.pendientes, 1);
    expect(await syncConRed.sincronizar(), 1);
    expect(syncConRed.pendientes, 0);
    final consumido = (await residente.proyecto(proyecto.id)).fases.first.tareas.first.bom.firstWhere((l) => l.sku == 'ARE-M3').consumido;
    expect(consumido, arena.consumido + 2);

    // 3) Reenviar el mismo uuid (p. ej. se perdió la respuesta) no duplica
    syncConRed.encolar('movimiento', mov);
    expect(await syncConRed.sincronizar(), 0);
    final otraVez = (await residente.proyecto(proyecto.id)).fases.first.tareas.first.bom.firstWhere((l) => l.sku == 'ARE-M3').consumido;
    expect(otraVez, arena.consumido + 2);
  });

  test('solicitud de material: residente pide → bodega aprueba en vivo → baja el inventario', () async {
    final sBodega = await socketDe(bodega);
    final sResidente = await socketDe(residente);
    addTearDown(() {
      sBodega.dispose();
      sResidente.dispose();
    });
    final proyecto = (await residente.proyectos()).first;
    final cemento = (await residente.materiales()).firstWhere((m) => m.sku == 'CEM-50KG');
    final antes = (await bodega.inventario()).firstWhere((i) => i.material.id == cemento.id).stockActual;

    final llega = esperar(sBodega.on('solicitud_material'), (d) => Solicitud.fromJson((d as Map).cast()));
    final s = await residente.crearSolicitud({'proyecto_id': proyecto.id, 'material_id': cemento.id, 'cantidad': 15, 'notas': 'Desde Flutter'});
    expect((await llega).id, s.id);

    final respuesta = esperar(sResidente.on('solicitud_actualizada'), (d) => Solicitud.fromJson((d as Map).cast()));
    await bodega.aprobarSolicitud(s.id);
    expect((await respuesta).estado, EstadoSolicitud.aprobada);
    final despues = (await bodega.inventario()).firstWhere((i) => i.material.id == cemento.id).stockActual;
    expect(despues, antes - 15);
  });

  test('admin: dashboard con la alerta de merma, reportes y alta/baja de usuarios', () async {
    final d = await admin.dashboard();
    expect(d.alertas.any((a) => a.material.contains('Cemento') && a.desviacion == 10), isTrue);
    final r = await admin.reporteVentas(14);
    expect(r.serie, hasLength(14));
    expect(r.ventas, greaterThan(0));

    final email = 'flutter.${DateTime.now().millisecondsSinceEpoch}@obra.mx';
    final publica = ConstructxApi(ApiClient(baseUrl: '$backend/api'));
    final nuevo = await publica.registro(nombre: 'Cliente Flutter', email: email, password: 'segura1234', direccion: 'Obra 1');
    expect(nuevo.usuario.rol, Rol.cliente);
    await admin.actualizarUsuario(nuevo.usuario.id, {'activo': false});
    await expectLater(publica.login(email, 'segura1234'), throwsA(isA<ApiException>().having((e) => e.status, 's', 403)));
  });
}
