import 'dart:convert';

import 'package:constructx_app/app/app.dart';
import 'package:constructx_app/core/api/api_client.dart';
import 'package:constructx_app/core/api/constructx_api.dart';
import 'package:constructx_app/core/services/almacen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/servidor_falso.dart';

/// Pruebas de la app completa (pantallas + navegación + roles) contra un backend simulado,
/// en tamaño de teléfono.
void main() {
  setUpAll(() => initializeDateFormatting('es_MX'));

  late ServidorFalso srv;
  late Dependencias deps;

  Future<void> montar(WidgetTester tester) async {
    tester.view.physicalSize = const Size(412 * 3, 915 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({});
    srv = ServidorFalso();
    deps = Dependencias(api: ConstructxApi(ApiClient(cliente: srv.cliente, baseUrl: 'http://falso/api')), almacen: await Almacen.abrir());
    await tester.pumpWidget(ConstructxApp(deps: deps, tiempoReal: false));
    await tester.pumpAndSettle();
  }

  Future<void> entrar(WidgetTester tester, String email, {String password = 'ConstructX123!'}) async {
    await tester.tap(find.text('Cuenta'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('ir-ingresar')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const ValueKey('email')), email);
    await tester.enterText(find.byKey(const ValueKey('password')), password);
    await tester.tap(find.byKey(const ValueKey('enviar-acceso')));
    await tester.pumpAndSettle();
  }

  Future<void> irAbajo(WidgetTester tester, Finder f) async {
    await tester.scrollUntilVisible(f, 300, scrollable: find.byType(Scrollable).first);
    await tester.pumpAndSettle();
  }

  testWidgets('visitante: la app abre en la tienda; agrega al carrito y el carrito le pide crear cuenta', (tester) async {
    await montar(tester);
    expect(find.text('Material de construcción, directo a tu obra'), findsOneWidget);
    expect(find.text('Cuenta'), findsOneWidget);

    await irAbajo(tester, find.byKey(const ValueKey('agregar-CEM-50KG')));
    await tester.tap(find.byKey(const ValueKey('agregar-CEM-50KG')));
    await tester.pumpAndSettle();
    expect(deps.carrito.cantidadDe('m-cem'), 1);
    expect(find.descendant(of: find.byType(Badge), matching: find.text('1')), findsOneWidget);

    await tester.tap(find.text('Carrito'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('linea-CEM-50KG')), findsOneWidget);
    expect(find.byKey(const ValueKey('gate-registro')), findsOneWidget);
    expect(find.text('Crea tu cuenta para hacer tu pedido'), findsOneWidget);
    // 245 + flete (450 + 3% de 245 = 457.35)
    expect(find.text(r'$457.35'), findsOneWidget);
  });

  testWidgets('catálogo: filtra por categoría y abre la ficha del producto', (tester) async {
    await montar(tester);
    await tester.tap(find.text('Catálogo'));
    await tester.pumpAndSettle();
    expect(find.text('3 producto(s)'), findsOneWidget);
    await tester.tap(find.widgetWithText(ChoiceChip, 'Acero'));
    await tester.pumpAndSettle();
    expect(find.text('1 producto(s)'), findsOneWidget);
    expect(srv.peticiones.last.url.queryParameters['categoria'], 'Acero');
  });

  testWidgets('credenciales inválidas muestran el mensaje del servidor', (tester) async {
    await montar(tester);
    await entrar(tester, 'admin@constructx.mx', password: 'incorrecta');
    expect(find.byKey(const ValueKey('error-acceso')), findsOneWidget);
    expect(find.text('Credenciales inválidas'), findsOneWidget);
  });

  testWidgets('cada rol entra a SU panel con SUS pestañas', (tester) async {
    await montar(tester);
    final casos = {
      'admin@constructx.mx': (['Dashboard', 'Fletes', 'Reportes', 'Gestión'], 'Panel de control'),
      'bodega@constructx.mx': (['Fletes', 'Inventario', 'Solicitudes'], 'Pedidos de flete'),
      'residente@constructx.mx': (['Campo', 'Solicitudes'], 'Reporte de campo'),
    };
    for (final MapEntry(key: email, value: (pestanas, titulo)) in casos.entries) {
      await entrar(tester, email);
      expect(find.text(titulo), findsWidgets, reason: email);
      final barra = find.byType(NavigationBar);
      for (final p in pestanas) {
        expect(find.descendant(of: barra, matching: find.text(p)), findsOneWidget, reason: '$email debe ver $p');
      }
      for (final p in {'Dashboard', 'Inventario', 'Campo', 'Reportes'}.difference(pestanas.toSet())) {
        expect(find.descendant(of: barra, matching: find.text(p)), findsNothing, reason: '$email NO debe ver $p');
      }
      await deps.auth.logout();
      await tester.pumpAndSettle();
    }
  });

  testWidgets('admin: dashboard con la alerta de merma y sus KPIs', (tester) async {
    await montar(tester);
    await entrar(tester, 'admin@constructx.mx');
    expect(find.text(r'$99,087'), findsOneWidget);
    await irAbajo(tester, find.textContaining('Posible merma o robo en Cimientos: Cemento'));
    expect(find.textContaining('Desviación +10.0%'), findsOneWidget);
  });

  testWidgets('cliente: inicia sesión desde el carrito, regresa al carrito y confirma el pedido', (tester) async {
    await montar(tester);
    srv.forzadas['POST /pedidos'] = (req) {
      final b = jsonDecode(req.body) as Map<String, dynamic>;
      return http.Response.bytes(
        utf8.encode(jsonEncode({
          'uuid': b['uuid'], 'cliente_id': 'u-cli', 'cliente_nombre': 'Carlos Cliente', 'cliente_email': 'cliente@constructx.mx',
          'subtotal': 735, 'costo_flete': 472.05, 'total_pagar': 1207.05, 'estado': 'PENDIENTE',
          'direccion_entrega': b['direccion_entrega'], 'timestamp': '2026-11-19T10:00:00.000Z',
          'detalles': [{'material_id': 'm-cem', 'material_nombre': 'Cemento', 'unidad': 'bulto', 'cantidad': 3, 'precio_unitario': 245, 'subtotal': 735}],
        })),
        201,
        headers: {'content-type': 'application/json'},
      );
    };
    await irAbajo(tester, find.byKey(const ValueKey('agregar-CEM-50KG')));
    for (var i = 0; i < 3; i++) {
      await tester.tap(find.byKey(const ValueKey('agregar-CEM-50KG')));
      await tester.pumpAndSettle();
    }
    await tester.tap(find.text('Carrito'));
    await tester.pumpAndSettle();
    await irAbajo(tester, find.text('Ya tengo cuenta · Ingresar'));
    await tester.tap(find.text('Ya tengo cuenta · Ingresar'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const ValueKey('email')), 'cliente@constructx.mx');
    await tester.enterText(find.byKey(const ValueKey('password')), 'ConstructX123!');
    await tester.tap(find.byKey(const ValueKey('enviar-acceso')));
    await tester.pumpAndSettle(const Duration(milliseconds: 500));

    // De vuelta en el carrito, con la dirección del perfil y la cotización del servidor
    expect(find.byKey(const ValueKey('linea-CEM-50KG')), findsOneWidget);
    expect(find.text('Av. Constitución 1500, Monterrey'), findsOneWidget);
    await irAbajo(tester, find.byKey(const ValueKey('confirmar')));
    expect(find.text(r'$1,207.05'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('confirmar')));
    await tester.pumpAndSettle();

    expect(find.text('¡Listo! Tu flete está en preparación'), findsOneWidget);
    expect(deps.carrito.vacio, isTrue);
    final pedido = srv.peticiones.lastWhere((r) => r.url.path == '/api/pedidos');
    final body = jsonDecode(pedido.body) as Map<String, dynamic>;
    expect(body['uuid'], isNotEmpty, reason: 'el UUID lo genera la app (idempotencia)');
    expect(body['items'], [{'material_id': 'm-cem', 'cantidad': 3}]);
  });

  testWidgets('BUG corregido: al cerrar sesión el carrito queda en cero', (tester) async {
    await montar(tester);
    await entrar(tester, 'cliente@constructx.mx');
    await tester.tap(find.text('Inicio'));
    await tester.pumpAndSettle();
    await irAbajo(tester, find.byKey(const ValueKey('agregar-CEM-50KG')));
    await tester.tap(find.byKey(const ValueKey('agregar-CEM-50KG')));
    await tester.pumpAndSettle();
    expect(deps.carrito.lineas, 1);
    await tester.pump(const Duration(seconds: 3)); // el aviso "Agregado" desaparece solo
    await tester.pumpAndSettle();

    await tester.tap(find.text('Mi cuenta'));
    await tester.pumpAndSettle();
    await irAbajo(tester, find.byKey(const ValueKey('cerrar-sesion')));
    await tester.tap(find.byKey(const ValueKey('cerrar-sesion')));
    await tester.pumpAndSettle();
    expect(deps.carrito.vacio, isTrue);
    expect(find.byType(Badge).evaluate().where((e) => (e.widget as Badge).isLabelVisible), isEmpty);
  });

  testWidgets('residente: ve el aviso de merma y, sin señal, el reporte queda en la cola', (tester) async {
    await montar(tester);
    await entrar(tester, 'residente@constructx.mx');
    expect(find.text('Torre Residencial Norte'), findsOneWidget);
    // 30 de 100 bultos (30%) con 20% de avance => supera avance + 5
    expect(find.byKey(const ValueKey('aviso-merma')), findsOneWidget);

    srv.sinRed = true;
    await tester.enterText(find.byKey(const ValueKey('consumo-CEM-50KG')), '5');
    await tester.pumpAndSettle();
    await irAbajo(tester, find.byKey(const ValueKey('enviar-reporte')));
    await tester.tap(find.byKey(const ValueKey('enviar-reporte')));
    await tester.pumpAndSettle();
    expect(find.text('Guardado sin conexión'), findsOneWidget);
    expect(deps.sync.pendientes, 1);

    // En "Cuenta" se ve la cola y al volver la señal se sincroniza
    await tester.tap(find.descendant(of: find.byType(NavigationBar), matching: find.text('Cuenta')));
    await tester.pumpAndSettle();
    expect(find.text('1 operación(es) sin enviar'), findsOneWidget);
    srv.sinRed = false;
    await tester.tap(find.text('Sincronizar'));
    await tester.pumpAndSettle();
    expect(find.text('Todo sincronizado'), findsOneWidget);
    expect(deps.sync.pendientes, 0);
  });
}
