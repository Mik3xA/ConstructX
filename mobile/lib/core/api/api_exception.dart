/// Error de la API con el mensaje del backend (`{ error, details }`).
class ApiException implements Exception {
  ApiException(this.status, this.mensaje, {this.detalles});

  /// 0 = sin conexión con el servidor.
  final int status;
  final String mensaje;
  final Object? detalles;

  bool get sinConexion => status == 0;

  @override
  String toString() => 'ApiException($status): $mensaje';
}
