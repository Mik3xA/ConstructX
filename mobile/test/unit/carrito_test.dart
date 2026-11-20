import 'package:constructx_app/core/models/modelos.dart';
import 'package:constructx_app/core/services/almacen.dart';
import 'package:constructx_app/core/services/carrito_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

MaterialCx mat(String id, double precio, {double? stock}) =>
    MaterialCx(id: id, sku: 'SKU-$id', nombre: 'Material $id', unidad: 'pieza', categoria: 'Acero', precio: precio, stock: stock);

void main() {
  late Almacen almacen;
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    almacen = await Almacen.abrir();
  });

  test('agrega, agrupa y calcula el subtotal', () {
    final c = CarritoService(almacen);
    c.agregar(mat('a', 245), 3);
    c.agregar(mat('b', 168), 10);
    c.agregar(mat('a', 245), 2);
    expect(c.lineas, 2);
    expect(c.cantidadDe('a'), 5);
    expect(c.subtotal, 5 * 245 + 10 * 168);
    expect(c.lineasApi, [
      {'material_id': 'a', 'cantidad': 5},
      {'material_id': 'b', 'cantidad': 10},
    ]);
  });

  test('no permite más que el stock conocido y elimina en 0', () {
    final c = CarritoService(almacen);
    c.fijar(mat('a', 10, stock: 4), 9);
    expect(c.cantidadDe('a'), 4);
    c.fijar(mat('a', 10, stock: 4), 0);
    expect(c.vacio, isTrue);
  });

  test('persiste en el teléfono', () {
    CarritoService(almacen).agregar(mat('a', 99), 2);
    final otra = CarritoService(almacen);
    expect(otra.cantidadDe('a'), 2);
    expect(otra.items.single.material.nombre, 'Material a');
  });

  test('refrescar actualiza precio/stock y conserva lo que no aparece', () {
    final c = CarritoService(almacen)
      ..agregar(mat('a', 100), 8)
      ..agregar(mat('b', 50), 1);
    c.refrescar([mat('a', 120, stock: 5)]);
    expect(c.items.firstWhere((i) => i.material.id == 'a').material.precio, 120);
    expect(c.cantidadDe('a'), 5);
    expect(c.cantidadDe('b'), 1);
  });

  test('vaciar deja el carrito en cero (también en el almacenamiento)', () {
    final c = CarritoService(almacen)..agregar(mat('a', 10), 3);
    c.vaciar();
    expect(c.subtotal, 0);
    expect(CarritoService(almacen).vacio, isTrue);
  });
}
