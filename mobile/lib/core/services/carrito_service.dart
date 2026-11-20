import 'package:flutter/foundation.dart';

import '../logic/reglas.dart';
import '../models/modelos.dart';
import 'almacen.dart';

class ItemCarrito {
  ItemCarrito(this.material, this.cantidad);
  final MaterialCx material;
  final int cantidad;

  double get importe => dinero(material.precio * cantidad);
}

/// Carrito de fletes. Persiste en el teléfono; se vacía al cerrar sesión.
/// Los importes son vista previa: el servidor recalcula al confirmar.
class CarritoService extends ChangeNotifier {
  CarritoService(this._almacen) {
    _leer();
  }

  static const _clave = 'cx_carrito';
  final Almacen _almacen;
  List<ItemCarrito> _items = [];

  List<ItemCarrito> get items => List.unmodifiable(_items);
  int get lineas => _items.length;
  bool get vacio => _items.isEmpty;
  double get subtotal => dinero(_items.fold(0, (s, i) => s + i.importe));

  int cantidadDe(String materialId) =>
      _items.where((i) => i.material.id == materialId).fold(0, (s, i) => s + i.cantidad);

  void agregar(MaterialCx m, int cantidad) => fijar(m, cantidadDe(m.id) + cantidad);

  void fijar(MaterialCx m, num cantidad) {
    final n = limitarCantidad(cantidad, stock: m.stock);
    final i = _items.indexWhere((x) => x.material.id == m.id);
    if (n <= 0) {
      if (i >= 0) _items.removeAt(i);
    } else if (i >= 0) {
      _items[i] = ItemCarrito(m, n);
    } else {
      _items.add(ItemCarrito(m, n));
    }
    _guardar();
  }

  void quitar(String materialId) {
    _items.removeWhere((i) => i.material.id == materialId);
    _guardar();
  }

  void vaciar() {
    _items = [];
    _guardar();
  }

  /// Actualiza precio/stock con el catálogo más reciente (conserva los que no aparezcan).
  void refrescar(List<MaterialCx> catalogo) {
    if (_items.isEmpty) return;
    final porId = {for (final m in catalogo) m.id: m};
    _items = [
      for (final i in _items)
        if (porId[i.material.id] case final m?) ItemCarrito(m, limitarCantidad(i.cantidad, stock: m.stock)) else i,
    ].where((i) => i.cantidad > 0).toList();
    _guardar();
  }

  /// Líneas para la API: `[{material_id, cantidad}]`.
  List<Map<String, Object>> get lineasApi => [
        for (final i in _items) {'material_id': i.material.id, 'cantidad': i.cantidad},
      ];

  void _leer() {
    final raw = _almacen.leer(_clave);
    if (raw is! List) return;
    _items = [
      for (final e in raw)
        if (e is Map<String, dynamic> && e['material'] is Map<String, dynamic>)
          ItemCarrito(MaterialCx.fromJson(e['material'] as Map<String, dynamic>), (e['cantidad'] as num).toInt()),
    ].where((i) => i.cantidad > 0).toList();
  }

  void _guardar() {
    _almacen.guardar(_clave, [
      for (final i in _items) {'material': i.material.toJson(), 'cantidad': i.cantidad},
    ]);
    notifyListeners();
  }
}
