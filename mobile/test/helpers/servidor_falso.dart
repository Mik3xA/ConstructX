import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// Backend simulado para pruebas unitarias y de widgets.
/// Responde con la misma forma que el backend real y registra cada petición.
class ServidorFalso {
  final peticiones = <http.Request>[];
  bool sinRed = false;

  /// Simula Wi-Fi sin internet: la petición tarda esto antes de responder.
  Duration? demora;

  /// Respuestas forzadas por "METODO /ruta" (sobrescriben las de abajo).
  final forzadas = <String, http.Response Function(http.Request)>{};

  static const password = 'ConstructX123!';
  static final Map<String, Map<String, dynamic>> usuarios = {
    'admin@constructx.mx': {'id': 'u-admin', 'email': 'admin@constructx.mx', 'rol': 'admin', 'nombre': 'Ana Admin'},
    'bodega@constructx.mx': {'id': 'u-bodega', 'email': 'bodega@constructx.mx', 'rol': 'bodeguero', 'nombre': 'Bruno Bodega'},
    'residente@constructx.mx': {'id': 'u-res', 'email': 'residente@constructx.mx', 'rol': 'residente', 'nombre': 'Rita Residente'},
    'cliente@constructx.mx': {
      'id': 'u-cli', 'email': 'cliente@constructx.mx', 'rol': 'cliente', 'nombre': 'Carlos Cliente',
      'direccion': 'Av. Constitución 1500, Monterrey', 'telefono': '81 1234 5678',
    },
  };

  static final List<Map<String, dynamic>> materiales = [
    {'id': 'm-cem', 'codigo_sku': 'CEM-50KG', 'nombre': 'Cemento gris CPC 30R', 'unidad': 'bulto', 'categoria': 'Cementantes',
      'descripcion': 'Saco de 50 kg', 'precio_unitario': 245, 'imagen_url': '/materiales/cem-50kg.png', 'vendidos': 120},
    {'id': 'm-var', 'codigo_sku': 'VAR-3/8', 'nombre': 'Varilla corrugada 3/8"', 'unidad': 'pieza', 'categoria': 'Acero',
      'descripcion': 'Pieza de 12 m', 'precio_unitario': 168, 'imagen_url': null, 'vendidos': 80},
    {'id': 'm-gra', 'codigo_sku': 'GRA-M3', 'nombre': 'Grava 3/4"', 'unidad': 'm3', 'categoria': 'Agregados',
      'descripcion': 'A granel', 'precio_unitario': 520, 'imagen_url': null, 'vendidos': 5},
  ];

  http.Response _json(Object cuerpo, [int status = 200]) =>
      http.Response.bytes(utf8.encode(jsonEncode(cuerpo)), status, headers: {'content-type': 'application/json'});

  late final MockClient cliente = MockClient((req) async {
    peticiones.add(req);
    if (demora != null) await Future<void>.delayed(demora!);
    if (sinRed) throw http.ClientException('Sin red');
    final clave = '${req.method} ${req.url.path.replaceFirst('/api', '')}';
    final f = forzadas[clave];
    if (f != null) return f(req);
    return _responder(req, clave);
  });

  String? _rolDe(http.Request r) {
    final h = r.headers['authorization'];
    if (h == null) return null;
    final email = h.replaceFirst('Bearer token-', '');
    return usuarios[email]?['rol'] as String?;
  }

  http.Response _responder(http.Request req, String clave) {
    final cuerpo = req.body.isEmpty ? <String, dynamic>{} : jsonDecode(req.body) as Map<String, dynamic>;
    switch (clave) {
      case 'POST /auth/login':
        final u = usuarios[cuerpo['email']];
        if (u == null || cuerpo['password'] != password) return _json({'error': 'Credenciales inválidas'}, 401);
        return _json({'token': 'token-${u['email']}', 'user': u});
      case 'POST /auth/registro':
        final u = {'id': 'u-nuevo', 'email': cuerpo['email'], 'rol': 'cliente', 'nombre': cuerpo['nombre'], 'direccion': cuerpo['direccion']};
        usuarios[cuerpo['email'] as String] = u;
        return _json({'token': 'token-${u['email']}', 'user': u}, 201);
      case 'GET /public/catalogo':
        final cat = req.url.queryParameters['categoria'];
        final lista = materiales.where((m) => cat == null || m['categoria'] == cat).map((m) => {...m, 'disponibilidad': 'DISPONIBLE'}).toList();
        return _json({'categorias': ['Acero', 'Agregados', 'Cementantes'], 'materiales': lista});
      case 'GET /public/info':
        return _json({
          'tarifa_flete': {'base': 450, 'porcentaje': 0.03, 'gratis_desde': 25000},
          'cifras': {'fletes_entregados': 11, 'clientes': 2, 'productos': 3},
        });
      case 'GET /catalogo':
        if (_rolDe(req) == null) return _json({'error': 'Token no proporcionado'}, 401);
        return _json({'categorias': ['Acero'], 'materiales': materiales.map((m) => {...m, 'stock_disponible': 500}).toList()});
      case 'POST /pedidos/cotizar':
        final items = (cuerpo['items'] as List).cast<Map<String, dynamic>>();
        final sub = items.fold<double>(0, (s, i) => s + (materiales.firstWhere((m) => m['id'] == i['material_id'])['precio_unitario'] as num) * (i['cantidad'] as num));
        final flete = sub >= 25000 ? 0 : ((450 + sub * 0.03) * 100).round() / 100;
        return _json({'subtotal': sub, 'costo_flete': flete, 'total_pagar': sub + flete, 'faltantes': []});
      case 'GET /pedidos':
        return _json([]);
      case 'GET /dashboard':
        return _json({
          'kpis': {'avance_global': 10},
          'comercial': {'pedidos_pendientes': 1, 'pedidos_en_ruta': 0, 'ventas_mes': 99086.85, 'pedidos_hoy': 2},
          'pedidos_recientes': [],
          'alertas': [
            {'id': 'a1', 'mensaje': 'Posible merma', 'tarea_nombre': 'Cimientos', 'material_nombre': 'Cemento',
              'consumo_pct': 30, 'avance_pct': 20, 'desviacion_pct': 10, 'proyecto_nombre': 'Torre'},
          ],
          'stock_bajo': [], 'mensajes_sin_leer': 1, 'solicitudes_pendientes': 1,
        });
      case 'GET /inventario':
        return _json([
          for (final m in materiales) {...m, 'material_id': m['id'], 'stock_actual': 30, 'stock_minimo': 45, 'activo': 1},
        ]);
      case 'GET /solicitudes':
        return _json([]);
      case 'GET /proyectos':
        return _json([{'id': 'p1', 'nombre': 'Torre Residencial Norte', 'ubicacion': 'Monterrey'}]);
      case 'GET /proyectos/p1':
        return _json({
          'id': 'p1', 'nombre': 'Torre Residencial Norte', 'ubicacion': 'Monterrey',
          'fases': [
            {'id': 'f1', 'nombre': 'Cimentación', 'porcentaje_avance_real': 20, 'tareas': [
              {'id': 't1', 'nombre': 'Cimientos', 'bom': [
                {'material_id': 'm-cem', 'material_nombre': 'Cemento gris CPC 30R', 'unidad': 'bulto', 'codigo_sku': 'CEM-50KG', 'cantidad_presupuestada': 100, 'cantidad_consumida': 30},
              ]},
            ]},
          ],
        });
      case 'POST /sync':
        final res = {
          'movimientos': {'aplicados': [for (final m in cuerpo['movimientos'] as List) m['uuid']], 'duplicados': [], 'rechazados': []},
          'fases_avance': {'aplicados': [for (final f in cuerpo['fases_avance'] as List) f['fase_id']], 'ignorados': [], 'rechazados': []},
          'pedidos': {'aplicados': [for (final p in cuerpo['pedidos'] as List) p['uuid']], 'duplicados': [], 'rechazados': []},
        };
        return _json({'server_time': '2026-11-19T10:00:00.000Z', 'resultado': res, 'cambios': {}});
      default:
        return _json({'error': 'No simulado: $clave'}, 404);
    }
  }
}
