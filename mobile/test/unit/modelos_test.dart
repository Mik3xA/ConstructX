import 'package:constructx_app/core/models/modelos.dart';
import 'package:flutter_test/flutter_test.dart';

/// Respuestas con la forma exacta del backend (ver docs/api.md).
void main() {
  test('Material público: disponibilidad sin cifra de stock', () {
    final m = MaterialCx.fromJson({
      'id': 'm1', 'codigo_sku': 'CEM-50KG', 'nombre': 'Cemento', 'unidad': 'bulto', 'categoria': 'Cementantes',
      'precio_unitario': 245, 'imagen_url': 'https://x', 'disponibilidad': 'POCAS', 'vendidos': 120,
    });
    expect(m.stock, isNull);
    expect(m.disponibilidad, Disponibilidad.pocas);
    expect(m.precio, 245.0);
    expect(m.vendidos, 120);
  });

  test('Material autenticado: disponibilidad derivada del stock', () {
    MaterialCx con(num s) => MaterialCx.fromJson({'id': 'x', 'codigo_sku': 'A', 'nombre': 'A', 'unidad': 'u', 'precio_unitario': 1, 'stock_disponible': s});
    expect(con(0).disponibilidad, Disponibilidad.agotado);
    expect(con(10).disponibilidad, Disponibilidad.pocas);
    expect(con(500).disponibilidad, Disponibilidad.disponible);
  });

  test('Pedido con detalles, chofer y fechas', () {
    final p = Pedido.fromJson({
      'uuid': '97be59cc-1111-4111-8111-111111111111',
      'cliente_id': 'c1', 'cliente_nombre': 'Carlos', 'cliente_email': 'c@x.mx',
      'subtotal': 809, 'costo_flete': 474.27, 'total_pagar': 1283.27, 'estado': 'EN_RUTA',
      'direccion_entrega': 'Av. 1', 'chofer': 'Jorge', 'vehiculo': 'Torton', 'fecha_estimada': '2026-11-20',
      'timestamp': '2026-11-13T15:54:00.000Z', 'recibo_enviado_at': '2026-11-13T15:54:01.000Z',
      'detalles': [
        {'material_id': 'm1', 'material_nombre': 'Grava', 'unidad': 'm3', 'cantidad': 1, 'precio_unitario': 520, 'subtotal': 520},
      ],
    });
    expect(p.folio, '97BE59CC');
    expect(p.estado, EstadoPedido.enRuta);
    expect(p.detalles.single.nombre, 'Grava');
    expect(p.total, 1283.27);
    expect(p.chofer, 'Jorge');
  });

  test('Usuario y roles', () {
    final u = Usuario.fromJson({'id': '1', 'email': 'a@b.mx', 'rol': 'bodeguero', 'nombre': 'Bruno', 'activo': 0});
    expect(u.rol, Rol.bodeguero);
    expect(u.rol.esPersonal, isTrue);
    expect(u.activo, isFalse);
    expect(Rol.cliente.esPersonal, isFalse);
  });

  test('Reporte de ventas', () {
    final r = Reporte.fromJson({
      'serie': [
        {'fecha': '2026-11-12', 'pedidos': 1, 'total': 5033.5},
        {'fecha': '2026-11-13', 'pedidos': 0, 'total': 0},
      ],
      'totales': {'pedidos': 1, 'ventas': 5033.5, 'ticket_promedio': 5033.5, 'ingresos_flete': 600, 'clientes': 1},
      'top_materiales': [
        {'nombre': 'Cemento', 'unidad': 'bulto', 'categoria': 'Cementantes', 'cantidad': 20, 'importe': 4900},
      ],
    });
    expect(r.serie, hasLength(2));
    expect(r.top.single.importe, 4900);
  });

  test('Proyecto se puede guardar y leer del caché (modo sin señal)', () {
    final p = Proyecto.fromJson({
      'id': 'p1', 'nombre': 'Torre', 'ubicacion': 'MTY',
      'fases': [
        {'id': 'f1', 'nombre': 'Cimentación', 'porcentaje_avance_real': 20, 'tareas': [
          {'id': 't1', 'nombre': 'Cimientos', 'bom': [
            {'material_id': 'm1', 'material_nombre': 'Cemento', 'unidad': 'bulto', 'codigo_sku': 'CEM', 'cantidad_presupuestada': 100, 'cantidad_consumida': 30},
          ]},
        ]},
      ],
    });
    final copia = Proyecto.fromJson(p.toJson());
    expect(copia.fases.single.tareas.single.bom.single.consumido, 30);
    expect(copia.fases.single.avance, 20);
  });
}
