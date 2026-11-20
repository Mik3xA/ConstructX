import 'package:constructx_app/core/logic/reglas.dart';
import 'package:constructx_app/core/models/modelos.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

void main() {
  setUpAll(() => initializeDateFormatting('es_MX'));
  const tarifa = TarifaFlete();

  group('Costo del flete (igual que pedidos.service.js)', () {
    test(r'base $450 + 3% del subtotal', () {
      expect(calcularFlete(2450, tarifa), 523.5);
      expect(calcularFlete(2415, tarifa), 522.45);
    });
    test(r'gratis desde $25,000', () {
      expect(calcularFlete(25000, tarifa), 0);
      expect(calcularFlete(28900, tarifa), 0);
      expect(calcularFlete(24999.99, tarifa), greaterThan(0));
    });
    test('sin materiales no hay flete', () => expect(calcularFlete(0, tarifa), 0));
  });

  group('Regla de merma: Consumo% > Avance% + 5', () {
    test('ejemplo de flujo_negocio.md: 30 de 100 con 20% de avance => +10%, alerta', () {
      final r = evaluarDesviacion(consumido: 30, presupuestado: 100, avancePct: 20);
      expect(r.alerta, isTrue);
      expect(r.desviacion, 10);
      expect(r.consumoPct, 30);
    });
    test('justo en la tolerancia (25 vs 20) NO es alerta', () {
      expect(evaluarDesviacion(consumido: 25, presupuestado: 100, avancePct: 20).alerta, isFalse);
    });
    test('apenas arriba (25.01 vs 20) SÍ es alerta', () {
      expect(evaluarDesviacion(consumido: 25.01, presupuestado: 100, avancePct: 20).alerta, isTrue);
    });
    test('presupuesto 0 no divide entre cero', () {
      final r = evaluarDesviacion(consumido: 10, presupuestado: 0, avancePct: 0);
      expect(r.consumoPct, 0);
      expect(r.alerta, isFalse);
    });
  });

  test('los fletes solo avanzan', () {
    expect(siguienteEstado(EstadoPedido.pendiente), EstadoPedido.enRuta);
    expect(siguienteEstado(EstadoPedido.enRuta), EstadoPedido.entregado);
    expect(siguienteEstado(EstadoPedido.entregado), isNull);
  });

  test('cantidades del carrito: enteras, no negativas y limitadas al stock', () {
    expect(limitarCantidad(3.7), 3);
    expect(limitarCantidad(-2), 0);
    expect(limitarCantidad(50, stock: 12), 12);
    expect(limitarCantidad(5, stock: null), 5);
  });

  test('validaciones de acceso', () {
    expect(emailValido('cliente@constructx.mx'), isTrue);
    expect(emailValido('sin-arroba'), isFalse);
    expect(passwordValida('1234567'), isFalse);
    expect(passwordValida('12345678'), isTrue);
  });

  test('formato en pesos mexicanos', () {
    expect(mxn(2937.45), r'$2,937.45');
    expect(mxn(109084.95, sinCentavos: true), r'$109,085');
  });
}
