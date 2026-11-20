import 'package:material_ui/material_ui.dart';

import 'almacen.dart';

/// Tema claro/oscuro: sigue al sistema hasta que el usuario elige uno.
class TemaService extends ChangeNotifier {
  TemaService(this._almacen) {
    final v = _almacen.leer(_clave);
    if (v == 'light') modo = ThemeMode.light;
    if (v == 'dark') modo = ThemeMode.dark;
  }

  static const _clave = 'cx_tema';
  final Almacen _almacen;
  ThemeMode modo = ThemeMode.system;

  void alternar(Brightness actual) {
    modo = actual == Brightness.dark ? ThemeMode.light : ThemeMode.dark;
    _almacen.guardar(_clave, modo == ThemeMode.dark ? 'dark' : 'light');
    notifyListeners();
  }
}
