import 'package:flutter/foundation.dart';

/// Configuración de conexión con el backend Node.js.
///
/// Se puede fijar al compilar:  `flutter run --dart-define=API_URL=http://192.168.1.50:3000`
/// Por defecto:
///  - Emulador Android: 10.0.2.2 (así ve el emulador al "localhost" de tu computadora).
///  - Web, iOS (simulador) y escritorio: localhost.
class Config {
  static const String _definida = String.fromEnvironment('API_URL');

  static String get servidor {
    if (_definida.isNotEmpty) return limpiar(_definida);
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) return 'http://10.0.2.2:3000';
    return 'http://localhost:3000';
  }

  static String get api => '$servidor/api';

  /// Acepta la dirección con o sin "/" o "/api" al final (evita pedir /api/api/...).
  static String limpiar(String url) => url.trim().replaceFirst(RegExp(r'/+$'), '').replaceFirst(RegExp(r'/api$'), '');

  /// Cada cuánto se intenta enviar la cola offline.
  static const Duration intervaloSync = Duration(seconds: 10);

  /// Si guardar algo que puede esperar tarda más que esto, se guarda en la cola sin conexión.
  static const Duration limiteEnvioEnCola = Duration(seconds: 12);
}
