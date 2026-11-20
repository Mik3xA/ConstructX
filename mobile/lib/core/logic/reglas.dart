// Reglas de negocio PURAS del lado de la app (sin UI ni red): se prueban en test/unit.
//
// IMPORTANTE: el backend es la fuente de verdad. Estas funciones sirven para dar
// retroalimentación inmediata (vista previa) y para trabajar sin conexión; al confirmar,
// el servidor recalcula precios, flete, stock y la regla de merma.

import 'package:intl/intl.dart';

import '../models/modelos.dart';

/// Redondeo monetario a 2 decimales.
double dinero(double n) => (n * 100).roundToDouble() / 100;

/// Tarifa de flete: base + % del subtotal; gratis desde cierto monto (igual que pedidos.service.js).
double calcularFlete(double subtotal, TarifaFlete t) {
  if (subtotal <= 0 || subtotal >= t.gratisDesde) return 0;
  return dinero(t.base + subtotal * t.porcentaje);
}

/// Vista previa de la regla INTOCABLE:  Consumo% > Avance% + 5  ⇒  posible merma.
/// (La decisión real y la alerta las genera alertas.service.js en el backend.)
({double consumoPct, double desviacion, bool alerta}) evaluarDesviacion({
  required double consumido,
  required double presupuestado,
  required double avancePct,
  double tolerancia = 5,
}) {
  final consumoPct = presupuestado > 0 ? consumido / presupuestado * 100 : 0.0;
  return (
    consumoPct: dinero(consumoPct),
    desviacion: dinero(consumoPct - avancePct),
    alerta: consumoPct > avancePct + tolerancia,
  );
}

/// Los fletes solo avanzan: PENDIENTE → EN_RUTA → ENTREGADO.
EstadoPedido? siguienteEstado(EstadoPedido e) => switch (e) {
      EstadoPedido.pendiente => EstadoPedido.enRuta,
      EstadoPedido.enRuta => EstadoPedido.entregado,
      EstadoPedido.entregado => null,
    };

/// Cantidad válida para el carrito: entero ≥ 0, limitado al stock si se conoce.
int limitarCantidad(num cantidad, {double? stock}) {
  var n = cantidad.isFinite ? cantidad.floor() : 0;
  if (n < 0) n = 0;
  if (stock != null && n > stock) n = stock.floor();
  return n;
}

final _email = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');
bool emailValido(String v) => _email.hasMatch(v.trim());
bool passwordValida(String v) => v.length >= 8;

final NumberFormat _mxn = NumberFormat.currency(locale: 'es_MX', symbol: r'$', decimalDigits: 2);
final NumberFormat _mxn0 = NumberFormat.currency(locale: 'es_MX', symbol: r'$', decimalDigits: 0);
final NumberFormat _num = NumberFormat.decimalPattern('es_MX');

String mxn(num v, {bool sinCentavos = false}) => (sinCentavos ? _mxn0 : _mxn).format(v);
String numero(num v) => _num.format(v);
String fechaCorta(DateTime d) => DateFormat('d MMM y, HH:mm', 'es_MX').format(d.toLocal());
String fechaDia(DateTime d) => DateFormat('EEE d MMM', 'es_MX').format(d.toLocal());
