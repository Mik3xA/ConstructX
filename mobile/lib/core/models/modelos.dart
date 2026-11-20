// Modelos de datos que corresponden a las respuestas del backend (ver docs/api.md).
// Los números pueden llegar como int o double: siempre se convierten con [_n].

double _n(Object? v) => v == null ? 0 : (v is num ? v.toDouble() : double.tryParse('$v') ?? 0);
int _i(Object? v) => v == null ? 0 : (v is num ? v.toInt() : int.tryParse('$v') ?? 0);
String? _s(Object? v) => v?.toString();

enum Rol { admin, bodeguero, residente, cliente }

Rol rolDesde(String v) => Rol.values.firstWhere((r) => r.name == v, orElse: () => Rol.cliente);

extension RolTexto on Rol {
  String get etiqueta => switch (this) {
        Rol.admin => 'Administrador',
        Rol.bodeguero => 'Almacén central',
        Rol.residente => 'Residente de obra',
        Rol.cliente => 'Cliente',
      };
  bool get esPersonal => this != Rol.cliente;
}

class Usuario {
  Usuario({
    required this.id,
    required this.email,
    required this.rol,
    required this.nombre,
    this.telefono,
    this.empresa,
    this.direccion,
    this.activo = true,
    this.totalPedidos = 0,
    this.totalComprado = 0,
  });

  final String id, email, nombre;
  final Rol rol;
  final String? telefono, empresa, direccion;
  final bool activo;
  final int totalPedidos;
  final double totalComprado;

  factory Usuario.fromJson(Map<String, dynamic> j) => Usuario(
        id: j['id'] as String,
        email: j['email'] as String,
        rol: rolDesde(j['rol'] as String),
        nombre: j['nombre'] as String,
        telefono: _s(j['telefono']),
        empresa: _s(j['empresa']),
        direccion: _s(j['direccion']),
        activo: j['activo'] == null ? true : (j['activo'] == 1 || j['activo'] == true),
        totalPedidos: _i(j['total_pedidos']),
        totalComprado: _n(j['total_comprado']),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'email': email,
        'rol': rol.name,
        'nombre': nombre,
        'telefono': telefono,
        'empresa': empresa,
        'direccion': direccion,
      };
}

enum Disponibilidad { disponible, pocas, agotado }

class MaterialCx {
  MaterialCx({
    required this.id,
    required this.sku,
    required this.nombre,
    required this.unidad,
    required this.categoria,
    required this.precio,
    this.descripcion,
    this.imagenUrl,
    this.stock,
    this.disponibilidadPublica,
    this.vendidos = 0,
  });

  final String id, sku, nombre, unidad, categoria;
  final double precio;
  final String? descripcion, imagenUrl;

  /// Solo llega con sesión iniciada; el público recibe [disponibilidadPublica].
  final double? stock;
  final Disponibilidad? disponibilidadPublica;
  final double vendidos;

  Disponibilidad get disponibilidad {
    if (disponibilidadPublica != null) return disponibilidadPublica!;
    final s = stock ?? 0;
    if (s <= 0) return Disponibilidad.agotado;
    if (s < 50) return Disponibilidad.pocas;
    return Disponibilidad.disponible;
  }

  factory MaterialCx.fromJson(Map<String, dynamic> j) => MaterialCx(
        id: (j['id'] ?? j['material_id']) as String,
        sku: (j['codigo_sku'] ?? '') as String,
        nombre: j['nombre'] as String,
        unidad: (j['unidad'] ?? '') as String,
        categoria: (j['categoria'] ?? 'General') as String,
        precio: _n(j['precio_unitario']),
        descripcion: _s(j['descripcion']),
        imagenUrl: _s(j['imagen_url']),
        stock: j.containsKey('stock_disponible') ? _n(j['stock_disponible']) : null,
        disponibilidadPublica: switch (j['disponibilidad']) {
          'DISPONIBLE' => Disponibilidad.disponible,
          'POCAS' => Disponibilidad.pocas,
          'AGOTADO' => Disponibilidad.agotado,
          _ => null,
        },
        vendidos: _n(j['vendidos']),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'codigo_sku': sku,
        'nombre': nombre,
        'unidad': unidad,
        'categoria': categoria,
        'precio_unitario': precio,
        'descripcion': descripcion,
        'imagen_url': imagenUrl,
        if (stock != null) 'stock_disponible': stock,
        if (disponibilidadPublica != null) 'disponibilidad': disponibilidadPublica!.name.toUpperCase(),
      };
}

class Catalogo {
  Catalogo(this.categorias, this.materiales);
  final List<String> categorias;
  final List<MaterialCx> materiales;

  factory Catalogo.fromJson(Map<String, dynamic> j) => Catalogo(
        (j['categorias'] as List).cast<String>(),
        (j['materiales'] as List).map((e) => MaterialCx.fromJson(e as Map<String, dynamic>)).toList(),
      );
}

class TarifaFlete {
  const TarifaFlete({this.base = 450, this.porcentaje = 0.03, this.gratisDesde = 25000});
  final double base, porcentaje, gratisDesde;

  factory TarifaFlete.fromJson(Map<String, dynamic> j) =>
      TarifaFlete(base: _n(j['base']), porcentaje: _n(j['porcentaje']), gratisDesde: _n(j['gratis_desde']));
}

class Faltante {
  Faltante(this.materialId, this.nombre, this.solicitado, this.disponible);
  final String materialId, nombre;
  final double solicitado, disponible;

  factory Faltante.fromJson(Map<String, dynamic> j) =>
      Faltante(j['material_id'] as String, j['material_nombre'] as String, _n(j['solicitado']), _n(j['disponible']));
}

class Cotizacion {
  Cotizacion(this.subtotal, this.costoFlete, this.total, this.faltantes);
  final double subtotal, costoFlete, total;
  final List<Faltante> faltantes;

  factory Cotizacion.fromJson(Map<String, dynamic> j) => Cotizacion(
        _n(j['subtotal']),
        _n(j['costo_flete']),
        _n(j['total_pagar']),
        ((j['faltantes'] as List?) ?? []).map((e) => Faltante.fromJson(e as Map<String, dynamic>)).toList(),
      );
}

enum EstadoPedido { pendiente, enRuta, entregado }

EstadoPedido estadoPedidoDesde(String v) => switch (v) {
      'EN_RUTA' => EstadoPedido.enRuta,
      'ENTREGADO' => EstadoPedido.entregado,
      _ => EstadoPedido.pendiente,
    };

extension EstadoPedidoApi on EstadoPedido {
  String get api => switch (this) {
        EstadoPedido.pendiente => 'PENDIENTE',
        EstadoPedido.enRuta => 'EN_RUTA',
        EstadoPedido.entregado => 'ENTREGADO',
      };
  String get etiqueta => switch (this) {
        EstadoPedido.pendiente => 'Pendiente',
        EstadoPedido.enRuta => 'En ruta',
        EstadoPedido.entregado => 'Entregado',
      };
}

class DetallePedido {
  DetallePedido(this.materialId, this.nombre, this.unidad, this.cantidad, this.precio, this.subtotal, this.imagenUrl);
  final String materialId, nombre, unidad;
  final double cantidad, precio, subtotal;
  final String? imagenUrl;

  factory DetallePedido.fromJson(Map<String, dynamic> j) => DetallePedido(
        j['material_id'] as String,
        j['material_nombre'] as String,
        (j['unidad'] ?? '') as String,
        _n(j['cantidad']),
        _n(j['precio_unitario']),
        _n(j['subtotal']),
        _s(j['imagen_url']),
      );
}

class Pedido {
  Pedido({
    required this.uuid,
    required this.clienteId,
    required this.clienteNombre,
    required this.subtotal,
    required this.costoFlete,
    required this.total,
    required this.estado,
    required this.direccion,
    required this.timestamp,
    this.clienteEmail,
    this.clienteEmpresa,
    this.telefono,
    this.notas,
    this.chofer,
    this.vehiculo,
    this.fechaEstimada,
    this.entregadoAt,
    this.reciboEnviadoAt,
    this.detalles = const [],
    this.totalLineas = 0,
    this.duplicado = false,
  });

  final String uuid, clienteId, clienteNombre, direccion;
  final double subtotal, costoFlete, total;
  final EstadoPedido estado;
  final DateTime timestamp;
  final String? clienteEmail, clienteEmpresa, telefono, notas, chofer, vehiculo, fechaEstimada;
  final DateTime? entregadoAt, reciboEnviadoAt;
  final List<DetallePedido> detalles;
  final int totalLineas;
  final bool duplicado;

  String get folio => uuid.substring(0, 8).toUpperCase();

  factory Pedido.fromJson(Map<String, dynamic> j) => Pedido(
        uuid: j['uuid'] as String,
        clienteId: (j['cliente_id'] ?? '') as String,
        clienteNombre: (j['cliente_nombre'] ?? '') as String,
        clienteEmail: _s(j['cliente_email']),
        clienteEmpresa: _s(j['cliente_empresa']),
        subtotal: _n(j['subtotal']),
        costoFlete: _n(j['costo_flete']),
        total: _n(j['total_pagar']),
        estado: estadoPedidoDesde((j['estado'] ?? 'PENDIENTE') as String),
        direccion: (j['direccion_entrega'] ?? '') as String,
        telefono: _s(j['telefono_contacto']),
        notas: _s(j['notas']),
        chofer: _s(j['chofer']),
        vehiculo: _s(j['vehiculo']),
        fechaEstimada: _s(j['fecha_estimada']),
        entregadoAt: j['entregado_at'] == null ? null : DateTime.parse(j['entregado_at'] as String),
        reciboEnviadoAt: j['recibo_enviado_at'] == null ? null : DateTime.parse(j['recibo_enviado_at'] as String),
        timestamp: DateTime.parse(j['timestamp'] as String),
        detalles: ((j['detalles'] as List?) ?? []).map((e) => DetallePedido.fromJson(e as Map<String, dynamic>)).toList(),
        totalLineas: _i(j['total_lineas']),
        duplicado: j['duplicado'] == true,
      );
}

class ItemInventario {
  ItemInventario(this.material, this.stockActual, this.stockMinimo, this.activo);
  final MaterialCx material;
  final double stockActual, stockMinimo;
  final bool activo;

  bool get stockBajo => stockActual <= stockMinimo;

  factory ItemInventario.fromJson(Map<String, dynamic> j) => ItemInventario(
        MaterialCx.fromJson({...j, 'id': j['material_id']}),
        _n(j['stock_actual']),
        _n(j['stock_minimo']),
        j['activo'] == null || j['activo'] == 1 || j['activo'] == true,
      );
}

enum EstadoSolicitud { pendiente, aprobada, rechazada }

class Solicitud {
  Solicitud({
    required this.id,
    required this.proyectoNombre,
    required this.materialId,
    required this.materialNombre,
    required this.unidad,
    required this.cantidad,
    required this.estado,
    required this.solicitante,
    required this.stockDisponible,
    required this.creada,
    this.notas,
    this.motivoRechazo,
    this.atendidoPor,
  });

  final String id, proyectoNombre, materialId, materialNombre, unidad, solicitante;
  final double cantidad, stockDisponible;
  final EstadoSolicitud estado;
  final DateTime creada;
  final String? notas, motivoRechazo, atendidoPor;

  factory Solicitud.fromJson(Map<String, dynamic> j) => Solicitud(
        id: j['id'] as String,
        proyectoNombre: (j['proyecto_nombre'] ?? '') as String,
        materialId: j['material_id'] as String,
        materialNombre: j['material_nombre'] as String,
        unidad: (j['unidad'] ?? '') as String,
        cantidad: _n(j['cantidad']),
        estado: switch (j['estado']) {
          'APROBADA' => EstadoSolicitud.aprobada,
          'RECHAZADA' => EstadoSolicitud.rechazada,
          _ => EstadoSolicitud.pendiente,
        },
        solicitante: (j['solicitante_nombre'] ?? '') as String,
        stockDisponible: _n(j['stock_disponible']),
        creada: DateTime.parse(j['created_at'] as String),
        notas: _s(j['notas']),
        motivoRechazo: _s(j['motivo_rechazo']),
        atendidoPor: _s(j['atendido_por_nombre']),
      );
}

class LineaBom {
  LineaBom(this.materialId, this.nombre, this.unidad, this.sku, this.presupuestado, this.consumido);
  final String materialId, nombre, unidad, sku;
  final double presupuestado, consumido;

  factory LineaBom.fromJson(Map<String, dynamic> j) => LineaBom(
        j['material_id'] as String,
        j['material_nombre'] as String,
        (j['unidad'] ?? '') as String,
        (j['codigo_sku'] ?? '') as String,
        _n(j['cantidad_presupuestada']),
        _n(j['cantidad_consumida']),
      );

  Map<String, dynamic> toJson() => {
        'material_id': materialId,
        'material_nombre': nombre,
        'unidad': unidad,
        'codigo_sku': sku,
        'cantidad_presupuestada': presupuestado,
        'cantidad_consumida': consumido,
      };
}

class Tarea {
  Tarea(this.id, this.nombre, this.bom);
  final String id, nombre;
  final List<LineaBom> bom;

  factory Tarea.fromJson(Map<String, dynamic> j) => Tarea(
        j['id'] as String,
        j['nombre'] as String,
        ((j['bom'] as List?) ?? []).map((e) => LineaBom.fromJson(e as Map<String, dynamic>)).toList(),
      );

  Map<String, dynamic> toJson() => {'id': id, 'nombre': nombre, 'bom': bom.map((b) => b.toJson()).toList()};
}

class Fase {
  Fase(this.id, this.nombre, this.avance, this.tareas);
  final String id, nombre;
  final double avance;
  final List<Tarea> tareas;

  factory Fase.fromJson(Map<String, dynamic> j) => Fase(
        j['id'] as String,
        j['nombre'] as String,
        _n(j['porcentaje_avance_real']),
        ((j['tareas'] as List?) ?? []).map((e) => Tarea.fromJson(e as Map<String, dynamic>)).toList(),
      );

  Map<String, dynamic> toJson() =>
      {'id': id, 'nombre': nombre, 'porcentaje_avance_real': avance, 'tareas': tareas.map((t) => t.toJson()).toList()};
}

class Proyecto {
  Proyecto(this.id, this.nombre, this.ubicacion, {this.fases = const []});
  final String id, nombre;
  final String? ubicacion;
  final List<Fase> fases;

  factory Proyecto.fromJson(Map<String, dynamic> j) => Proyecto(
        j['id'] as String,
        j['nombre'] as String,
        _s(j['ubicacion']),
        fases: ((j['fases'] as List?) ?? []).map((e) => Fase.fromJson(e as Map<String, dynamic>)).toList(),
      );

  Map<String, dynamic> toJson() => {'id': id, 'nombre': nombre, 'ubicacion': ubicacion, 'fases': fases.map((f) => f.toJson()).toList()};
}

class Alerta {
  Alerta(this.id, this.mensaje, this.tarea, this.material, this.consumo, this.avance, this.desviacion, this.proyecto);
  final String id, mensaje, tarea, material, proyecto;
  final double consumo, avance, desviacion;

  factory Alerta.fromJson(Map<String, dynamic> j) => Alerta(
        j['id'] as String,
        (j['mensaje'] ?? '') as String,
        (j['tarea_nombre'] ?? '') as String,
        (j['material_nombre'] ?? '') as String,
        _n(j['consumo_pct']),
        _n(j['avance_pct']),
        _n(j['desviacion_pct']),
        (j['proyecto_nombre'] ?? '') as String,
      );
}

class StockBajo {
  StockBajo(this.nombre, this.unidad, this.actual, this.minimo);
  final String nombre, unidad;
  final double actual, minimo;

  factory StockBajo.fromJson(Map<String, dynamic> j) =>
      StockBajo(j['nombre'] as String, (j['unidad'] ?? '') as String, _n(j['stock_actual']), _n(j['stock_minimo']));
}

class Dashboard {
  Dashboard({
    required this.ventasMes,
    required this.pedidosPendientes,
    required this.pedidosEnRuta,
    required this.pedidosHoy,
    required this.avanceGlobal,
    required this.alertas,
    required this.recientes,
    required this.stockBajo,
    required this.mensajesSinLeer,
    required this.solicitudesPendientes,
  });

  final double ventasMes, avanceGlobal;
  final int pedidosPendientes, pedidosEnRuta, pedidosHoy, mensajesSinLeer, solicitudesPendientes;
  final List<Alerta> alertas;
  final List<Pedido> recientes;
  final List<StockBajo> stockBajo;

  factory Dashboard.fromJson(Map<String, dynamic> j) {
    final c = j['comercial'] as Map<String, dynamic>;
    final k = j['kpis'] as Map<String, dynamic>;
    return Dashboard(
      ventasMes: _n(c['ventas_mes']),
      pedidosPendientes: _i(c['pedidos_pendientes']),
      pedidosEnRuta: _i(c['pedidos_en_ruta']),
      pedidosHoy: _i(c['pedidos_hoy']),
      avanceGlobal: _n(k['avance_global']),
      alertas: (j['alertas'] as List).map((e) => Alerta.fromJson(e as Map<String, dynamic>)).toList(),
      recientes: (j['pedidos_recientes'] as List).map((e) => Pedido.fromJson(e as Map<String, dynamic>)).toList(),
      stockBajo: ((j['stock_bajo'] as List?) ?? []).map((e) => StockBajo.fromJson(e as Map<String, dynamic>)).toList(),
      mensajesSinLeer: _i(j['mensajes_sin_leer']),
      solicitudesPendientes: _i(j['solicitudes_pendientes']),
    );
  }
}

class PuntoVenta {
  PuntoVenta(this.fecha, this.pedidos, this.total);
  final DateTime fecha;
  final int pedidos;
  final double total;
}

class Reporte {
  Reporte(this.serie, this.ventas, this.pedidos, this.ticket, this.ingresosFlete, this.top);
  final List<PuntoVenta> serie;
  final double ventas, ticket, ingresosFlete;
  final int pedidos;
  final List<({String nombre, String unidad, double cantidad, double importe})> top;

  factory Reporte.fromJson(Map<String, dynamic> j) {
    final t = j['totales'] as Map<String, dynamic>;
    return Reporte(
      (j['serie'] as List)
          .map((e) => PuntoVenta(DateTime.parse(e['fecha'] as String), _i(e['pedidos']), _n(e['total'])))
          .toList(),
      _n(t['ventas']),
      _i(t['pedidos']),
      _n(t['ticket_promedio']),
      _n(t['ingresos_flete']),
      (j['top_materiales'] as List)
          .map((e) => (
                nombre: e['nombre'] as String,
                unidad: (e['unidad'] ?? '') as String,
                cantidad: _n(e['cantidad']),
                importe: _n(e['importe']),
              ))
          .toList(),
    );
  }
}

class Mensaje {
  Mensaje(this.id, this.nombre, this.email, this.telefono, this.asunto, this.mensaje, this.leido, this.fecha);
  final String id, nombre, email, asunto, mensaje;
  final String? telefono;
  final bool leido;
  final DateTime fecha;

  factory Mensaje.fromJson(Map<String, dynamic> j) => Mensaje(
        j['id'] as String,
        j['nombre'] as String,
        j['email'] as String,
        _s(j['telefono']),
        j['asunto'] as String,
        j['mensaje'] as String,
        j['leido'] == 1 || j['leido'] == true,
        DateTime.parse(j['created_at'] as String),
      );
}
