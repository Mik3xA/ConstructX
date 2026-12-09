import '../models/modelos.dart';
import 'api_client.dart';

/// Todas las llamadas al backend que usa la app (contrato en docs/api.md).
class ConstructxApi {
  ConstructxApi(this.http);
  final ApiClient http;

  List<T> _lista<T>(dynamic j, T Function(Map<String, dynamic>) f) =>
      (j as List).map((e) => f(e as Map<String, dynamic>)).toList();

  // ---------- Auth ----------
  Future<({String token, Usuario usuario})> login(String email, String password) async {
    final j = await http.post('/auth/login', {'email': email.trim(), 'password': password});
    return (token: j['token'] as String, usuario: Usuario.fromJson(j['user'] as Map<String, dynamic>));
  }

  Future<({String token, Usuario usuario})> registro({
    required String nombre,
    required String email,
    required String password,
    String? telefono,
    String? empresa,
    String? direccion,
  }) async {
    final j = await http.post('/auth/registro', {
      'nombre': nombre,
      'email': email.trim(),
      'password': password,
      'telefono': telefono,
      'empresa': empresa,
      'direccion': direccion,
    });
    return (token: j['token'] as String, usuario: Usuario.fromJson(j['user'] as Map<String, dynamic>));
  }

  Future<Usuario> yo() async => Usuario.fromJson(await http.get('/auth/me') as Map<String, dynamic>);

  Future<Usuario> actualizarPerfil(Map<String, dynamic> cambios) async =>
      Usuario.fromJson(await http.patch('/auth/me', cambios) as Map<String, dynamic>);

  // ---------- Tienda pública ----------
  Future<Catalogo> catalogoPublico({String? categoria, String? q}) async =>
      Catalogo.fromJson(await http.get('/public/catalogo', query: {'categoria': categoria, 'q': q}) as Map<String, dynamic>);

  Future<({MaterialCx producto, List<MaterialCx> relacionados})> producto(String sku) async {
    final j = await http.get('/public/catalogo/${Uri.encodeComponent(sku)}') as Map<String, dynamic>;
    return (
      producto: MaterialCx.fromJson(j['producto'] as Map<String, dynamic>),
      relacionados: _lista(j['relacionados'], MaterialCx.fromJson),
    );
  }

  Future<({TarifaFlete tarifa, int fletes, int clientes, int productos})> info() async {
    final j = await http.get('/public/info') as Map<String, dynamic>;
    final c = j['cifras'] as Map<String, dynamic>;
    return (
      tarifa: TarifaFlete.fromJson(j['tarifa_flete'] as Map<String, dynamic>),
      fletes: (c['fletes_entregados'] as num).toInt(),
      clientes: (c['clientes'] as num).toInt(),
      productos: (c['productos'] as num).toInt(),
    );
  }

  Future<void> contacto({required String nombre, required String email, String? telefono, required String asunto, required String mensaje}) =>
      http.post('/public/contacto', {'nombre': nombre, 'email': email, 'telefono': telefono, 'asunto': asunto, 'mensaje': mensaje});

  // ---------- Cliente ----------
  /// Catálogo con existencias exactas (requiere sesión).
  Future<Catalogo> catalogo() async => Catalogo.fromJson(await http.get('/catalogo') as Map<String, dynamic>);

  Future<Cotizacion> cotizar(List<Map<String, Object>> items) async =>
      Cotizacion.fromJson(await http.post('/pedidos/cotizar', {'items': items}) as Map<String, dynamic>);

  Future<Pedido> crearPedido(Map<String, dynamic> pedido) async =>
      Pedido.fromJson(await http.post('/pedidos', pedido) as Map<String, dynamic>);

  Future<List<Pedido>> pedidos({EstadoPedido? estado}) async =>
      _lista(await http.get('/pedidos', query: {'estado': estado?.api}), Pedido.fromJson);

  Future<Pedido> pedido(String uuid) async => Pedido.fromJson(await http.get('/pedidos/$uuid') as Map<String, dynamic>);

  Future<String> reciboHtml(String uuid) => http.getTexto('/pedidos/$uuid/recibo');

  // ---------- Bodega ----------
  Future<Pedido> cambiarEstado(String uuid, EstadoPedido estado, {String? chofer, String? vehiculo, String? fechaEstimada}) async =>
      Pedido.fromJson(await http.patch('/pedidos/$uuid/estado', {
        'estado': estado.api,
        'chofer': chofer,
        'vehiculo': vehiculo,
        'fecha_estimada': fechaEstimada,
      }) as Map<String, dynamic>);

  Future<List<ItemInventario>> inventario() async => _lista(await http.get('/inventario'), ItemInventario.fromJson);

  Future<void> fijarStockMinimo(String materialId, double minimo) =>
      http.patch('/inventario/$materialId/minimo', {'stock_minimo': minimo});

  /// INGRESO_BODEGA / ENVIO_OBRA / CONSUMO_OBRA. El uuid lo genera la app (idempotente).
  Future<Map<String, dynamic>> registrarMovimiento(Map<String, dynamic> mov) async =>
      await http.post('/movimientos', mov) as Map<String, dynamic>;

  Future<List<Solicitud>> solicitudes({String? estado}) async =>
      _lista(await http.get('/solicitudes', query: {'estado': estado}), Solicitud.fromJson);

  Future<Solicitud> aprobarSolicitud(String id) async =>
      Solicitud.fromJson(await http.patch('/solicitudes/$id/aprobar') as Map<String, dynamic>);

  Future<Solicitud> rechazarSolicitud(String id, String motivo) async =>
      Solicitud.fromJson(await http.patch('/solicitudes/$id/rechazar', {'motivo': motivo}) as Map<String, dynamic>);

  // ---------- Obra (residente) ----------
  Future<List<Proyecto>> proyectos() async => _lista(await http.get('/proyectos'), Proyecto.fromJson);

  Future<Proyecto> proyecto(String id) async => Proyecto.fromJson(await http.get('/proyectos/$id') as Map<String, dynamic>);

  Future<List<MaterialCx>> materiales() async => _lista(await http.get('/materiales'), MaterialCx.fromJson);

  Future<void> actualizarAvance(String faseId, double porcentaje, {String? updatedAt}) =>
      http.patch('/fases/$faseId/avance', {'porcentaje_avance_real': porcentaje, 'updated_at': updatedAt});

  Future<Solicitud> crearSolicitud(Map<String, dynamic> s) async =>
      Solicitud.fromJson(await http.post('/solicitudes', s) as Map<String, dynamic>);

  /// Sincronización offline-first (movimientos, avances y pedidos con uuid).
  Future<Map<String, dynamic>> sync(Map<String, dynamic> lote) async => await http.post('/sync', lote) as Map<String, dynamic>;

  // ---------- Admin ----------
  Future<Dashboard> dashboard() async => Dashboard.fromJson(await http.get('/dashboard') as Map<String, dynamic>);

  Future<Reporte> reporteVentas(int dias) async =>
      Reporte.fromJson(await http.get('/reportes/ventas', query: {'dias': '$dias'}) as Map<String, dynamic>);

  Future<void> revisarAlerta(String id) => http.patch('/alertas/$id/revisar');

  Future<void> actualizarMaterial(String id, Map<String, dynamic> cambios) => http.patch('/materiales/$id', cambios);

  Future<void> crearMaterial(Map<String, dynamic> m) => http.post('/materiales', m);

  Future<List<Usuario>> usuarios({String? rol}) async => _lista(await http.get('/usuarios', query: {'rol': rol}), Usuario.fromJson);

  Future<Usuario> actualizarUsuario(String id, Map<String, dynamic> cambios) async =>
      Usuario.fromJson(await http.patch('/usuarios/$id', cambios) as Map<String, dynamic>);

  Future<void> crearEmpleado(Map<String, dynamic> u) => http.post('/auth/register', u);

  Future<List<Mensaje>> mensajes() async => _lista(await http.get('/mensajes'), Mensaje.fromJson);

  Future<void> marcarMensaje(String id, bool leido) => http.patch('/mensajes/$id', {'leido': leido});

  /// Solo admin: deja la base de datos como recién instalada (datos de demostración).
  Future<void> restablecerDemo() => http.post('/admin/demo/restablecer', {'confirmar': 'RESTABLECER'});
}
