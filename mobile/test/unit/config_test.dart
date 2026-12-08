import 'package:flutter_test/flutter_test.dart';
import 'package:constructx_app/core/config.dart';

void main() {
  test('API_URL se acepta con o sin "/" o "/api" al final', () {
    for (final u in [
      'https://constructx-api.onrender.com',
      'https://constructx-api.onrender.com/',
      'https://constructx-api.onrender.com/api',
      'https://constructx-api.onrender.com/api/',
      ' https://constructx-api.onrender.com/api ',
    ]) {
      expect(Config.limpiar(u), 'https://constructx-api.onrender.com', reason: u);
    }
  });
}
