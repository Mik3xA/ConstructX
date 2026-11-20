import 'package:constructx_app/app/router.dart';
import 'package:constructx_app/core/api/api_client.dart';
import 'package:constructx_app/core/api/constructx_api.dart';
import 'package:constructx_app/core/services/almacen.dart';
import 'package:constructx_app/core/services/auth_service.dart';
import 'package:constructx_app/core/services/carrito_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/servidor_falso.dart';

/// Permisos por rol de la navegación (los mismos que verifyRole en el backend).
void main() {
  late AuthService auth;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    final srv = ServidorFalso();
    final almacen = await Almacen.abrir();
    auth = AuthService(api: ConstructxApi(ApiClient(cliente: srv.cliente, baseUrl: 'http://falso/api')), almacen: almacen, carrito: CarritoService(almacen));
  });

  String? ir(String ruta) => redireccion(auth, Uri.parse(ruta));
  Future<void> como(String email) => auth.login(email, 'ConstructX123!');

  test('visitante: navega la tienda, pero el panel y sus pedidos piden iniciar sesión', () {
    expect(ir('/'), isNull);
    expect(ir('/catalogo'), isNull);
    expect(ir('/carrito'), isNull);
    expect(ir('/panel/dashboard'), '/acceso?volver=%2Fpanel%2Fdashboard');
    expect(ir('/pedido/abc'), startsWith('/acceso'));
  });

  test('cliente: tienda y sus pedidos sí; panel interno no', () async {
    await como('cliente@constructx.mx');
    expect(ir('/carrito'), isNull);
    expect(ir('/pedido/abc'), isNull);
    expect(ir('/panel/dashboard'), '/');
    expect(ir('/panel/fletes'), '/');
    expect(ir('/acceso'), '/');
  });

  test('bodeguero: fletes, inventario y solicitudes; no dashboard ni campo', () async {
    await como('bodega@constructx.mx');
    for (final r in ['/panel/fletes', '/panel/inventario', '/panel/solicitudes', '/panel/cuenta']) {
      expect(ir(r), isNull, reason: r);
    }
    for (final r in ['/panel/dashboard', '/panel/reportes', '/panel/usuarios', '/panel/campo']) {
      expect(ir(r), '/panel/fletes', reason: r);
    }
    expect(ir('/'), '/panel/fletes', reason: 'el personal trabaja en su panel');
  });

  test('residente: campo y solicitudes; no fletes ni admin', () async {
    await como('residente@constructx.mx');
    expect(ir('/panel/campo'), isNull);
    expect(ir('/panel/solicitudes'), isNull);
    expect(ir('/panel/fletes'), '/panel/campo');
    expect(ir('/panel/productos'), '/panel/campo');
  });

  test('admin: acceso total al panel', () async {
    await como('admin@constructx.mx');
    for (final r in permisosPanel.keys) {
      expect(ir(r), isNull, reason: r);
    }
  });
}
