import 'dart:async';

import 'package:constructx_app/core/api/api_client.dart';
import 'package:constructx_app/core/api/api_exception.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  test('despertar(): avisa al servidor (GET /api/health) y nunca lanza error', () async {
    final rutas = <String>[];
    final ok = ApiClient(baseUrl: 'http://srv/api', cliente: MockClient((r) async {
      rutas.add('${r.method} ${r.url.path}');
      return http.Response('{"status":"ok"}', 200);
    }));
    ok.despertar();
    await Future<void>.delayed(Duration.zero);
    expect(rutas, ['GET /api/health']);

    // Sin red tampoco rompe la app.
    ApiClient(baseUrl: 'http://srv/api', cliente: MockClient((r) async => throw http.ClientException('sin red'))).despertar();
    await Future<void>.delayed(const Duration(milliseconds: 10));
  });

  testWidgets('servidor dormido: si tarda más del límite, el mensaje dice que espere y reintente', (tester) async {
    // testWidgets usa un reloj simulado: no hay que esperar 30 s de verdad.
    final c = ApiClient(baseUrl: 'http://srv/api', cliente: MockClient((r) => Completer<http.Response>().future));
    Object? error;
    unawaited(c.get('/catalogo').then((_) {}, onError: (Object e) => error = e));
    await tester.pump(ApiClient.tiempoMaximo - const Duration(seconds: 1));
    expect(error, isNull, reason: 'antes del límite sigue esperando');
    await tester.pump(const Duration(seconds: 2));
    expect(error, isA<ApiException>().having((e) => e.sinConexion, 'sinConexion', true));
    expect((error as ApiException).mensaje, contains('despertando'));
  });
}
