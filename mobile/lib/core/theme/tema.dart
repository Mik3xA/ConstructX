import 'package:material_ui/material_ui.dart';
import 'paleta.dart';

/// Temas Light (por defecto) y Dark matte. La app sigue al sistema y el usuario puede fijarlo.
class Tema {
  static ThemeData claro() => _base(
        brightness: Brightness.light,
        primario: Paleta.naranja,
        fondo: Paleta.bgClaro,
        superficie: Paleta.superficieClara,
        texto: Paleta.textoClaro,
        borde: Paleta.bordeClaro,
        extras: CxColores.claro,
        sobrePrimario: Colors.white,
      );

  static ThemeData oscuro() => _base(
        brightness: Brightness.dark,
        primario: Paleta.naranjaOscuro,
        fondo: Paleta.bgOscuro,
        superficie: Paleta.superficieOscura,
        texto: Paleta.textoOscuro,
        borde: Paleta.bordeOscuro,
        extras: CxColores.oscuro,
        sobrePrimario: const Color(0xFF1B120B),
      );

  static ThemeData _base({
    required Brightness brightness,
    required Color primario,
    required Color fondo,
    required Color superficie,
    required Color texto,
    required Color borde,
    required CxColores extras,
    required Color sobrePrimario,
  }) {
    final esquema = ColorScheme.fromSeed(seedColor: primario, brightness: brightness).copyWith(
      primary: primario,
      onPrimary: sobrePrimario,
      surface: superficie,
      onSurface: texto,
      secondary: extras.ambar,
      error: extras.peligro,
      outline: borde,
      outlineVariant: borde,
    );
    final radio = BorderRadius.circular(12);
    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: esquema,
      scaffoldBackgroundColor: fondo,
      extensions: [extras],
      appBarTheme: AppBarTheme(
        backgroundColor: superficie,
        foregroundColor: texto,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0.5,
        titleTextStyle: TextStyle(color: texto, fontSize: 19, fontWeight: FontWeight.w800, letterSpacing: -0.3),
      ),
      cardTheme: CardThemeData(
        color: superficie,
        elevation: 0,
        margin: EdgeInsets.zero,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18), side: BorderSide(color: borde)),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: primario,
          foregroundColor: sobrePrimario,
          minimumSize: const Size(48, 48),
          textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
          shape: RoundedRectangleBorder(borderRadius: radio),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: texto,
          minimumSize: const Size(48, 48),
          side: BorderSide(color: borde),
          textStyle: const TextStyle(fontWeight: FontWeight.w700),
          shape: RoundedRectangleBorder(borderRadius: radio),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: superficie,
        border: OutlineInputBorder(borderRadius: radio, borderSide: BorderSide(color: borde)),
        enabledBorder: OutlineInputBorder(borderRadius: radio, borderSide: BorderSide(color: borde)),
        focusedBorder: OutlineInputBorder(borderRadius: radio, borderSide: BorderSide(color: primario, width: 2)),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: superficie,
        indicatorColor: extras.naranjaSuave,
        surfaceTintColor: Colors.transparent,
        labelTextStyle: WidgetStatePropertyAll(TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: texto)),
      ),
      navigationRailTheme: NavigationRailThemeData(backgroundColor: superficie, indicatorColor: extras.naranjaSuave),
      chipTheme: ChipThemeData(side: BorderSide(color: borde), shape: const StadiumBorder()),
      dividerTheme: DividerThemeData(color: borde, space: 1),
      snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
    );
  }
}
