import 'dart:io';

import 'package:constructx_app/core/data/empresa.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('el nombre de archivo del SKU coincide con el del servidor', () {
    expect(Fotos.archivo('VAR-3/8'), 'var-3-8');
    expect(Fotos.archivo('CEM-50KG'), 'cem-50kg');
    expect(Fotos.deSku('MAL-6X6'), 'asset:assets/materiales/mal-6x6.png');
  });

  test('las rutas del servidor se resuelven con la ilustración local', () {
    expect(Fotos.resolver('/materiales/cem-50kg.png'), 'asset:assets/materiales/cem-50kg.png');
    expect(Fotos.resolver('https://mi-foto.mx/a.jpg'), 'https://mi-foto.mx/a.jpg');
    expect(Fotos.resolver(''), isNull);
    expect(Fotos.resolver(null), isNull);
  });

  test('todas las ilustraciones referenciadas existen en assets/', () {
    final rutas = [...Fotos.hero, ...Fotos.categoria.values, ...Fotos.deCategoria.values, Fotos.camion];
    for (final r in rutas) {
      expect(File(r.substring('asset:'.length)).existsSync(), isTrue, reason: r);
    }
  });
}
