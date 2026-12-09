import 'dart:convert';

import 'package:constructx_app/app/app.dart';
import 'package:constructx_app/core/api/api_client.dart';
import 'package:constructx_app/core/api/constructx_api.dart';
import 'package:constructx_app/core/services/almacen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/servidor_falso.dart';

/// Pantallas de bodega, admin y cliente: cada botón manda al backend lo que debe.
void main() {
  setUpAll(() => initializeDateFormatting('es_MX'));

  late ServidorFalso srv;
  late Dependencias deps;

  http.Response json(Object cuerpo, [int status = 200]) =>
      http.Response.bytes(utf8.encode(jsonEncode(cuerpo)), status, headers: {'content-type': 'application/json'});

  Map<String, dynamic> cuerpoDe(http.Request r) => jsonDecode(r.body) as Map<String, dynamic>;

  List<http.Request> peticiones(String metodo, String ruta) =>
      srv.peticiones.where((r) => r.method == metodo && r.url.path == '/api$ruta').toList();

  // Un pedido que cambia de estado como en el servidor real.
  final pedido = <String, dynamic>{};
  void reiniciarPedido() => pedido
    ..clear()
    ..addAll({
      'uuid': 'abcd1234-0000-4000-8000-000000000001', 'cliente_id': 'u-cli', 'cliente_nombre': 'Carlos Cliente',
      'cliente_email': 'cliente@constructx.mx', 'subtotal': 2450, 'costo_flete': 523.5, 'total_pagar': 2973.5,
      'estado': 'PENDIENTE', 'direccion_entrega': 'Av. Constitución 1500, Monterrey', 'timestamp': '2026-11-19T10:00:00.000Z',
      'total_lineas': 1,
      'detalles': [
        {'material_id': 'm-cem', 'material_nombre': 'Cemento gris CPC 30R', 'unidad': 'bulto', 'cantidad': 10, 'precio_unitario': 245, 'subtotal': 2450},
      ],
    });

  Future<void> montar(WidgetTester tester) async {
    tester.view.physicalSize = const Size(412 * 3, 915 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({});
    srv = ServidorFalso();
    reiniciarPedido();
    srv.forzadas['GET /pedidos'] = (r) => json([pedido]);
    srv.forzadas['GET /pedidos/${pedido['uuid']}'] = (r) => json(pedido);
    srv.forzadas['PATCH /pedidos/${pedido['uuid']}/estado'] = (r) {
      final b = cuerpoDe(r);
      pedido['estado'] = b['estado'];
      if (b['chofer'] != null) pedido.addAll({'chofer': b['chofer'], 'vehiculo': b['vehiculo'], 'fecha_estimada': b['fecha_estimada']});
      return json(pedido);
    };
    deps = Dependencias(api: ConstructxApi(ApiClient(cliente: srv.cliente, baseUrl: 'http://falso/api')), almacen: await Almacen.abrir());
    await tester.pumpWidget(ConstructxApp(deps: deps, tiempoReal: false));
    await tester.pumpAndSettle();
  }

  Future<void> entrar(WidgetTester tester, String email) async {
    await tester.tap(find.text('Cuenta'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('ir-ingresar')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const ValueKey('email')), email);
    await tester.enterText(find.byKey(const ValueKey('password')), ServidorFalso.password);
    await tester.tap(find.byKey(const ValueKey('enviar-acceso')));
    await tester.pumpAndSettle();
  }

  Future<void> ir(WidgetTester tester, String ruta) async {
    GoRouter.of(tester.element(find.byType(Scaffold).first)).go(ruta);
    await tester.pumpAndSettle();
  }

  // Espera a que se vayan los avisos (duran 4 s) para que no tapen botones.
  Future<void> sinAvisos(WidgetTester tester) async {
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
  }

  group('Bodega', () {
    testWidgets('despacha con chofer y unidad, luego marca entregado', (tester) async {
      await montar(tester);
      await entrar(tester, 'bodega@constructx.mx');
      expect(find.byKey(const ValueKey('flete-ABCD1234')), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('despachar-ABCD1234')));
      await tester.pumpAndSettle();
      expect(find.text('Despachar ABCD1234'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('confirmar-despacho')));
      await tester.pumpAndSettle();

      final despacho = cuerpoDe(peticiones('PATCH', '/pedidos/${pedido['uuid']}/estado').single);
      expect(despacho['estado'], 'EN_RUTA');
      expect(despacho['chofer'], isNotEmpty);
      expect(despacho['vehiculo'], isNotEmpty);
      expect(despacho['fecha_estimada'], matches(RegExp(r'^\d{4}-\d{2}-\d{2}$')));
      // Sale de "Pendientes" y aparece en "En ruta".
      expect(find.byKey(const ValueKey('flete-ABCD1234')), findsNothing);
      await sinAvisos(tester);
      await tester.tap(find.text('En ruta (1)'));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('entregar-ABCD1234')), findsOneWidget);

      await sinAvisos(tester);
      await tester.tap(find.byKey(const ValueKey('entregar-ABCD1234')));
      await tester.pumpAndSettle();
      expect(cuerpoDe(peticiones('PATCH', '/pedidos/${pedido['uuid']}/estado').last)['estado'], 'ENTREGADO');
      await tester.dragUntilVisible(find.text('Entregados (1)'), find.byType(ListView).first, const Offset(-150, 0));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Entregados (1)'));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('flete-ABCD1234')), findsOneWidget);
      expect(find.byKey(const ValueKey('entregar-ABCD1234')), findsNothing);
      expect(find.byKey(const ValueKey('despachar-ABCD1234')), findsNothing);
    });

    testWidgets('inventario: marca stock bajo y registra una entrada con UUID; sin señal reintenta con el MISMO UUID', (tester) async {
      await montar(tester);
      var intentos = 0;
      srv.forzadas['POST /movimientos'] = (r) {
        intentos++;
        return switch (intentos) {
          1 => throw http.ClientException('Se cayó la señal'),
          2 => json({'error': 'Stock insuficiente en bodega'}, 409),
          _ => json({'uuid': cuerpoDe(r)['uuid'], 'duplicado': false}, 201),
        };
      };
      await entrar(tester, 'bodega@constructx.mx');
      await tester.tap(find.descendant(of: find.byType(NavigationBar), matching: find.text('Inventario')));
      await tester.pumpAndSettle();
      expect(find.text('3 bajo mínimo'), findsOneWidget);
      expect(find.text('Reordenar'), findsNWidgets(3));

      await tester.tap(find.byKey(const ValueKey('nuevo-movimiento')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('registrar-mov')));
      await tester.pumpAndSettle();
      expect(tester.widget<Text>(find.byKey(const ValueKey('error-mov'))).data, contains('Completa material'), reason: 'valida antes de enviar');
      expect(peticiones('POST', '/movimientos'), isEmpty);

      await tester.tap(find.byKey(const ValueKey('material-mov')));
      await tester.pumpAndSettle();
      await tester.tap(find.textContaining('Cemento gris CPC 30R —').last);
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const ValueKey('cantidad-mov')), '100');
      await tester.tap(find.byKey(const ValueKey('registrar-mov')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('error-mov')), findsOneWidget, reason: 'el error se queda en la hoja, no se pierde lo capturado');
      expect(find.byKey(const ValueKey('error-mov')), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('registrar-mov')));
      await tester.pumpAndSettle();
      expect(tester.widget<Text>(find.byKey(const ValueKey('error-mov'))).data, contains('Stock insuficiente en bodega'));

      await tester.tap(find.byKey(const ValueKey('registrar-mov')));
      await tester.pumpAndSettle();
      final envios = peticiones('POST', '/movimientos').map(cuerpoDe).toList();
      expect(envios, hasLength(3));
      expect(envios[0]['tipo'], 'INGRESO_BODEGA');
      expect(envios[0]['cantidad'], 100);
      expect(envios[0]['material_id'], 'm-cem');
      expect(envios[0]['uuid'], matches(RegExp(r'^[0-9a-f-]{36}$')));
      expect(envios[1]['uuid'], envios[0]['uuid'], reason: 'sin señal pudo aplicarse: se reintenta con el mismo UUID para no duplicar');
      expect(envios[2]['uuid'], isNot(envios[1]['uuid']), reason: 'tras un rechazo de negocio el nuevo intento es otro movimiento');
      expect(find.byKey(const ValueKey('registrar-mov')), findsNothing, reason: 'la hoja se cierra al guardar');
    });

    testWidgets('solicitudes: aprueba la que alcanza y rechaza otra con motivo', (tester) async {
      await montar(tester);
      Map<String, dynamic> sol(String id, num cantidad, num stock) => {
            'id': id, 'proyecto_nombre': 'Torre Residencial Norte', 'material_id': 'm-cem', 'material_nombre': 'Cemento gris CPC 30R',
            'unidad': 'bulto', 'cantidad': cantidad, 'estado': 'PENDIENTE', 'solicitante_nombre': 'Rita Residente',
            'stock_disponible': stock, 'created_at': '2026-11-19T10:00:00.000Z',
          };
      srv.forzadas['GET /solicitudes'] = (r) => json([sol('s1', 20, 500), sol('s2', 900, 500)]);
      srv.forzadas['PATCH /solicitudes/s1/aprobar'] = (r) => json({...sol('s1', 20, 480), 'estado': 'APROBADA'});
      srv.forzadas['PATCH /solicitudes/s2/rechazar'] = (r) => json({...sol('s2', 900, 500), 'estado': 'RECHAZADA', 'motivo_rechazo': cuerpoDe(r)['motivo']});
      await entrar(tester, 'bodega@constructx.mx');
      await tester.tap(find.descendant(of: find.byType(NavigationBar), matching: find.text('Solicitudes')));
      await tester.pumpAndSettle();

      final aprobarS2 = tester.widget<FilledButton>(find.byKey(const ValueKey('aprobar-s2')));
      expect(aprobarS2.onPressed, isNull, reason: 'no se puede aprobar si no alcanza el stock');

      await tester.tap(find.byKey(const ValueKey('aprobar-s1')));
      await tester.pumpAndSettle();
      expect(peticiones('PATCH', '/solicitudes/s1/aprobar'), hasLength(1));

      await sinAvisos(tester);
      await tester.tap(find.descendant(of: find.byKey(const ValueKey('solicitud-s2')), matching: find.text('Rechazar')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).last, 'Pide menos, no alcanza');
      await tester.tap(find.widgetWithText(FilledButton, 'Rechazar'));
      await tester.pumpAndSettle();
      expect(cuerpoDe(peticiones('PATCH', '/solicitudes/s2/rechazar').single)['motivo'], 'Pide menos, no alcanza');
    });

    testWidgets('la bodega no puede abrir pantallas del admin', (tester) async {
      await montar(tester);
      await entrar(tester, 'bodega@constructx.mx');
      await ir(tester, '/panel/usuarios');
      expect(find.text('Pedidos de flete'), findsWidgets);
      expect(find.text('Usuarios'), findsNothing);
    });
  });

  group('Admin', () {
    testWidgets('productos: cambia un precio y oculta un producto de la tienda', (tester) async {
      await montar(tester);
      srv.forzadas['PATCH /materiales/m-cem'] = (r) => json({'ok': true});
      await entrar(tester, 'admin@constructx.mx');
      await ir(tester, '/panel/productos');
      expect(find.byKey(const ValueKey('admin-prod-CEM-50KG')), findsOneWidget);

      await tester.tap(find.textContaining(r'$245.00 / bulto'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const ValueKey('precio-nuevo')), '259.90');
      await tester.tap(find.byKey(const ValueKey('guardar-precio')));
      await tester.pumpAndSettle();
      expect(cuerpoDe(peticiones('PATCH', '/materiales/m-cem').single), {'precio_unitario': 259.9});

      await sinAvisos(tester);
      await tester.tap(find.descendant(of: find.byKey(const ValueKey('admin-prod-CEM-50KG')), matching: find.byType(Switch)));
      await tester.pumpAndSettle();
      expect(cuerpoDe(peticiones('PATCH', '/materiales/m-cem').last), {'activo': false});
    });

    testWidgets('usuarios: separa clientes y equipo; desactiva un cliente pero no a sí mismo', (tester) async {
      await montar(tester);
      srv.forzadas['GET /usuarios'] = (r) => json([
            {...ServidorFalso.usuarios['cliente@constructx.mx']!, 'activo': 1, 'total_pedidos': 3, 'total_comprado': 15000},
            {...ServidorFalso.usuarios['admin@constructx.mx']!, 'activo': 1},
            {...ServidorFalso.usuarios['bodega@constructx.mx']!, 'activo': 1},
          ]);
      srv.forzadas['PATCH /usuarios/u-cli'] = (r) => json({...ServidorFalso.usuarios['cliente@constructx.mx']!, 'activo': 0});
      await entrar(tester, 'admin@constructx.mx');
      await ir(tester, '/panel/usuarios');
      expect(find.byKey(const ValueKey('usuario-cliente@constructx.mx')), findsOneWidget);
      expect(find.byKey(const ValueKey('usuario-bodega@constructx.mx')), findsNothing);
      expect(find.textContaining('3 pedido(s)'), findsOneWidget);

      await tester.tap(find.descendant(of: find.byKey(const ValueKey('usuario-cliente@constructx.mx')), matching: find.text('Desactivar')));
      await tester.pumpAndSettle();
      expect(cuerpoDe(peticiones('PATCH', '/usuarios/u-cli').single), {'activo': false});

      await tester.tap(find.text('Equipo interno'));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('usuario-bodega@constructx.mx')), findsOneWidget);
      expect(find.descendant(of: find.byKey(const ValueKey('usuario-admin@constructx.mx')), matching: find.text('Tú')), findsOneWidget);
    });

    testWidgets('reportes: muestra totales y la gráfica, y cambia de periodo', (tester) async {
      await montar(tester);
      srv.forzadas['GET /reportes/ventas'] = (r) {
        final dias = int.parse(r.url.queryParameters['dias']!);
        return json({
          'totales': {'ventas': dias * 1000, 'pedidos': dias, 'ticket_promedio': 1000, 'ingresos_flete': dias * 50},
          'serie': [for (var i = 0; i < dias; i++) {'fecha': '2026-11-${(i + 1).toString().padLeft(2, '0')}', 'pedidos': 1, 'total': 1000}],
          'top_materiales': [{'nombre': 'Cemento gris CPC 30R', 'unidad': 'bulto', 'cantidad': 40, 'importe': 9800}],
        });
      };
      await entrar(tester, 'admin@constructx.mx');
      await tester.tap(find.descendant(of: find.byType(NavigationBar), matching: find.text('Reportes')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('grafica')), findsOneWidget);
      final primero = peticiones('GET', '/reportes/ventas').last.url.queryParameters['dias'];

      await tester.tap(find.text('30 días'));
      await tester.pumpAndSettle();
      expect(primero, isNot('30'));
      expect(peticiones('GET', '/reportes/ventas').last.url.queryParameters['dias'], '30');
      expect(find.text(r'$30,000'), findsWidgets);
    });

    testWidgets('mensajes: marca un mensaje de contacto como leído', (tester) async {
      await montar(tester);
      srv.forzadas['GET /mensajes'] = (r) => json([
            {'id': 'msg1', 'nombre': 'Laura', 'email': 'laura@ejemplo.mx', 'asunto': 'Cotización', 'mensaje': 'Necesito 200 bultos', 'leido': 0, 'created_at': '2026-11-19T10:00:00.000Z'},
          ]);
      srv.forzadas['PATCH /mensajes/msg1'] = (r) => json({'ok': true});
      await entrar(tester, 'admin@constructx.mx');
      await ir(tester, '/panel/mensajes');
      expect(find.text('Necesito 200 bultos'), findsOneWidget);
      await tester.tap(find.text('Marcar como leído'));
      await tester.pumpAndSettle();
      expect(cuerpoDe(peticiones('PATCH', '/mensajes/msg1').single), {'leido': true});
    });

    testWidgets('restablecer datos de demostración: pide confirmar, llama al servidor y cierra la sesión', (tester) async {
      await montar(tester);
      srv.forzadas['POST /admin/demo/restablecer'] = (r) => json({'ok': true, 'mensaje': 'Datos restablecidos'});
      await entrar(tester, 'admin@constructx.mx');
      await ir(tester, '/panel/gestion');
      await tester.drag(find.text('Usuarios'), const Offset(0, -400));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('restablecer-demo')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancelar'));
      await tester.pumpAndSettle();
      expect(peticiones('POST', '/admin/demo/restablecer'), isEmpty);

      await tester.tap(find.byKey(const ValueKey('restablecer-demo')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('confirmar-restablecer')));
      await tester.pumpAndSettle();
      expect(cuerpoDe(peticiones('POST', '/admin/demo/restablecer').single), {'confirmar': 'RESTABLECER'});
      expect(find.textContaining('Se restablecieron los datos'), findsOneWidget);
      expect(find.text('Cuenta'), findsOneWidget); // de vuelta en la tienda, sin sesión
    });
  });

  group('Cliente', () {
    testWidgets('sigue su pedido (chofer y total) y "Volver a pedir" llena el carrito', (tester) async {
      await montar(tester);
      pedido.addAll({'estado': 'EN_RUTA', 'chofer': 'Juan Pérez', 'vehiculo': 'Torton 01', 'fecha_estimada': '2026-11-21'});
      await entrar(tester, 'cliente@constructx.mx');
      await tester.tap(find.text('Mi cuenta'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(find.byKey(const ValueKey('mi-pedido-ABCD1234')), 300, scrollable: find.byType(Scrollable).first);
      await tester.tap(find.byKey(const ValueKey('mi-pedido-ABCD1234')));
      await tester.pumpAndSettle();

      expect(find.text('Folio ABCD1234'), findsOneWidget);
      expect(find.textContaining('Chofer: Juan Pérez · Torton 01'), findsOneWidget);
      expect(find.text(r'$2,973.50'), findsOneWidget);

      await tester.scrollUntilVisible(find.byKey(const ValueKey('repetir')), 300, scrollable: find.byType(Scrollable).first);
      await tester.tap(find.byKey(const ValueKey('repetir')));
      await tester.pumpAndSettle();
      expect(deps.carrito.cantidadDe('m-cem'), 10);
      expect(find.byKey(const ValueKey('linea-CEM-50KG')), findsOneWidget);
    });

    testWidgets('un visitante que abre un pedido es enviado a iniciar sesión', (tester) async {
      await montar(tester);
      await ir(tester, '/pedido/${pedido['uuid']}');
      expect(find.byKey(const ValueKey('enviar-acceso')), findsOneWidget);
      expect(peticiones('GET', '/pedidos/${pedido['uuid']}'), isEmpty);
    });
  });
}
