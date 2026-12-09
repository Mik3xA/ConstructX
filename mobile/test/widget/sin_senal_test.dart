import 'package:constructx_app/app/app.dart';
import 'package:constructx_app/core/api/api_client.dart';
import 'package:constructx_app/core/api/constructx_api.dart';
import 'package:constructx_app/core/services/almacen.dart';
import 'package:constructx_app/features/comun/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/servidor_falso.dart';

/// Misión 7 de la guía (residente sin internet) y avisos fluidos al navegar.
void main() {
  setUpAll(() => initializeDateFormatting('es_MX'));

  late ServidorFalso srv;
  late Dependencias deps;

  /// Abre la app. Con [conservarDatos] simula cerrar y volver a abrir la app en el mismo teléfono.
  Future<void> abrirApp(WidgetTester tester, {bool conservarDatos = false}) async {
    tester.view.physicalSize = const Size(412 * 3, 915 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    if (!conservarDatos) {
      SharedPreferences.setMockInitialValues({});
      srv = ServidorFalso();
    }
    deps = Dependencias(api: ConstructxApi(ApiClient(cliente: srv.cliente, baseUrl: 'http://falso/api')), almacen: await Almacen.abrir());
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(ConstructxApp(deps: deps, tiempoReal: false));
    await tester.pumpAndSettle();
  }

  Future<void> entrar(WidgetTester tester, String email) async {
    await tester.tap(find.text('Cuenta'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('ir-ingresar')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const ValueKey('email')), email);
    await tester.enterText(find.byKey(const ValueKey('password')), 'ConstructX123!');
    await tester.tap(find.byKey(const ValueKey('enviar-acceso')));
    await tester.pumpAndSettle();
  }

  Future<void> enviarReporte(WidgetTester tester, String cantidad) async {
    await tester.enterText(find.byKey(const ValueKey('consumo-CEM-50KG')), cantidad);
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.byKey(const ValueKey('enviar-reporte')), 300, scrollable: find.byType(Scrollable).first);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('enviar-reporte')));
  }

  group('Residente sin internet (misión 7)', () {
    testWidgets('cierra y abre la app SIN señal: ve su obra guardada, reporta y se envía al volver la señal', (tester) async {
      await abrirApp(tester);
      await entrar(tester, 'residente@constructx.mx');
      expect(find.text('Torre Residencial Norte'), findsOneWidget);
      expect(find.byKey(const ValueKey('aviso-sin-senal')), findsNothing);

      // Modo avión y la app se vuelve a abrir (iPhone la recarga al regresar a ella)
      srv.sinRed = true;
      await abrirApp(tester, conservarDatos: true);
      expect(find.text('Reporte de campo'), findsOneWidget, reason: 'la sesión sigue y abre en Campo');
      expect(find.text('Torre Residencial Norte'), findsOneWidget, reason: 'usa la obra guardada');
      expect(find.textContaining('Sin señal: puedes seguir trabajando'), findsOneWidget);
      expect(find.text('No hay conexión con el servidor.'), findsNothing, reason: 'no debe pedir internet');

      await enviarReporte(tester, '5');
      await tester.pumpAndSettle();
      expect(find.text('Guardado sin conexión'), findsOneWidget);
      expect(deps.sync.pendientes, 1);
      await tester.scrollUntilVisible(find.byKey(const ValueKey('aviso-sin-senal')), -300, scrollable: find.byType(Scrollable).first);
      await tester.pumpAndSettle();
      expect(find.textContaining('1 registro(s) esperando señal'), findsOneWidget);

      // Regresa la señal: se envía y la pantalla se actualiza sola (sin aviso amarillo)
      srv.sinRed = false;
      await deps.sync.sincronizar();
      await tester.pumpAndSettle();
      expect(deps.sync.pendientes, 0);
      expect(find.byKey(const ValueKey('aviso-sin-senal')), findsNothing);
      expect(srv.peticiones.where((r) => r.url.path.endsWith('/sync')).length, 1, reason: 'se envía una sola vez');
    });

    testWidgets('Wi-Fi sin internet: si el servidor no contesta en 12 s, el reporte se guarda en la cola', (tester) async {
      await abrirApp(tester);
      await entrar(tester, 'residente@constructx.mx');
      srv.demora = const Duration(seconds: 40);
      await enviarReporte(tester, '3');
      await tester.pump(const Duration(seconds: 13));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Guardado sin conexión'), findsOneWidget);
      expect(deps.sync.pendientes, 1);
      await tester.pump(const Duration(seconds: 40)); // deja terminar la petición colgada
      await tester.pumpAndSettle();
    });
  });

  group('Avisos fluidos', () {
    testWidgets('un aviso nuevo reemplaza al anterior al instante (no hacen fila)', (tester) async {
      await abrirApp(tester);
      mostrarAviso('Primero');
      await tester.pump(const Duration(milliseconds: 300));
      mostrarAviso('Segundo');
      await tester.pump(const Duration(milliseconds: 250));
      expect(find.text('Primero'), findsNothing);
      expect(find.text('Segundo'), findsOneWidget);
      await tester.pumpAndSettle();
    });

    testWidgets('el aviso se va solo en menos de 3 segundos y entra rápido', (tester) async {
      await abrirApp(tester);
      mostrarAviso('Rápido');
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.text('Rápido'), findsOneWidget);
      // Entra (0.2 s) + se lee (2.8 s) + sale (0.1 s): en total ~3.1 s
      for (var t = 0; t < 3400; t += 100) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(find.text('Rápido'), findsNothing);
    });

    testWidgets('al cambiar de pantalla se quita el aviso ya leído y no reaparece en la nueva vista', (tester) async {
      await abrirApp(tester);
      mostrarAviso('Ya lo leí');
      await tester.pump(const Duration(milliseconds: 1200));
      await tester.tap(find.descendant(of: find.byType(NavigationBar), matching: find.text('Catálogo')));
      await tester.pumpAndSettle();
      expect(find.text('Ya lo leí'), findsNothing);
    });

    testWidgets('un aviso recién mostrado sí acompaña al cambio de pantalla (p. ej. "Agregado al carrito")', (tester) async {
      await abrirApp(tester);
      mostrarAviso('Recién mostrado');
      await tester.pump(const Duration(milliseconds: 100));
      await tester.tap(find.descendant(of: find.byType(NavigationBar), matching: find.text('Catálogo')));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Recién mostrado'), findsOneWidget);
      await tester.pumpAndSettle();
    });
  });
}
