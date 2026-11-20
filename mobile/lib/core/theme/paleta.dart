import 'package:material_ui/material_ui.dart';

/// Paleta oficial de ConstructX (la misma del frontend web, ver docs/agents.md).
/// Light: beige cálido · Dark: gris carbón MATE (nunca #000000) · Primario: naranja constructivo.
class Paleta {
  // Light
  static const bgClaro = Color(0xFFF7F3ED);
  static const superficieClara = Color(0xFFFFFFFF);
  static const superficie2Clara = Color(0xFFFAF7F2);
  static const bordeClaro = Color(0xFFECE5DA);
  static const textoClaro = Color(0xFF2A241F);
  static const textoSuaveClaro = Color(0xFF6F655B);
  static const naranja = Color(0xFFE2600F);
  static const naranjaSuave = Color(0xFFFDEEE3);
  static const ambar = Color(0xFFB7801F);
  static const ambarSuave = Color(0xFFFBF1DC);
  static const olivo = Color(0xFF66753A);
  static const olivoSuave = Color(0xFFEEF1E2);
  static const peligro = Color(0xFFB93A0B);
  static const peligroSuave = Color(0xFFFDE8DE);
  static const grisCalido = Color(0xFF8C8279);

  // Dark (matte)
  static const bgOscuro = Color(0xFF121212);
  static const superficieOscura = Color(0xFF1E1E1E);
  static const superficie2Oscura = Color(0xFF242220);
  static const bordeOscuro = Color(0xFF2E2B28);
  static const textoOscuro = Color(0xFFF1ECE4); // blanco hueso
  static const textoSuaveOscuro = Color(0xFFB2A89B);
  static const naranjaOscuro = Color(0xFFF07A30);
  static const ambarOscuro = Color(0xFFDDB054);
  static const olivoOscuro = Color(0xFFA9B873);
  static const peligroOscuro = Color(0xFFFF8A5C);

  /// Fondo oscuro de la marca (barras, banners).
  static const carbonMarca = Color(0xFF2B2520);
}

/// Colores semánticos que cambian con el tema (acceso: `context.cx`).
@immutable
class CxColores extends ThemeExtension<CxColores> {
  const CxColores({
    required this.ambar,
    required this.ambarSuave,
    required this.olivo,
    required this.olivoSuave,
    required this.peligro,
    required this.peligroSuave,
    required this.naranjaSuave,
    required this.textoSuave,
    required this.borde,
    required this.superficie2,
  });

  final Color ambar, ambarSuave, olivo, olivoSuave, peligro, peligroSuave, naranjaSuave, textoSuave, borde, superficie2;

  static const claro = CxColores(
    ambar: Paleta.ambar,
    ambarSuave: Paleta.ambarSuave,
    olivo: Paleta.olivo,
    olivoSuave: Paleta.olivoSuave,
    peligro: Paleta.peligro,
    peligroSuave: Paleta.peligroSuave,
    naranjaSuave: Paleta.naranjaSuave,
    textoSuave: Paleta.textoSuaveClaro,
    borde: Paleta.bordeClaro,
    superficie2: Paleta.superficie2Clara,
  );

  static const oscuro = CxColores(
    ambar: Paleta.ambarOscuro,
    ambarSuave: Color(0xFF352B17),
    olivo: Paleta.olivoOscuro,
    olivoSuave: Color(0xFF262A1B),
    peligro: Paleta.peligroOscuro,
    peligroSuave: Color(0xFF3D2016),
    naranjaSuave: Color(0xFF3A2518),
    textoSuave: Paleta.textoSuaveOscuro,
    borde: Paleta.bordeOscuro,
    superficie2: Paleta.superficie2Oscura,
  );

  @override
  CxColores copyWith() => this;

  @override
  CxColores lerp(ThemeExtension<CxColores>? other, double t) => t < 0.5 ? this : (other as CxColores? ?? this);
}

extension CxContexto on BuildContext {
  CxColores get cx => Theme.of(this).extension<CxColores>()!;
  ColorScheme get cs => Theme.of(this).colorScheme;
  TextTheme get tt => Theme.of(this).textTheme;
}
