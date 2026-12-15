import 'package:flutter/material.dart';

/// Qué se dibuja de fondo en la Biblioteca.
enum BackdropStyle {
  /// Manchas de luz que se mueven despacio.
  blobs,

  /// Cuadrícula que se desplaza, estilo terminal.
  grid,

  /// Nada: fondo liso.
  none,
}

/// Un tema completo: colores, tipografía, forma de los elementos y fondo.
///
/// A diferencia del modo (claro/oscuro) y del color de acento, que solo tocan
/// una parte, un tema cambia toda la apariencia. Cada tema trae su propio
/// acento y su propio brillo.
class ThemePreset {
  const ThemePreset({
    required this.id,
    required this.name,
    required this.blurb,
    required this.brightness,
    required this.background,
    required this.surface,
    required this.text,
    required this.accent,
    required this.onAccent,
    required this.appBar,
    required this.onAppBar,
    required this.blobColors,
    this.fontFamily,
    this.radius = 12,
    this.bordered = false,
    this.backdrop = BackdropStyle.blobs,
  });

  final String id;
  final String name;
  final String blurb;
  final Brightness brightness;

  /// Fondo de las pantallas.
  final Color background;

  /// Tarjetas, hojas de abajo y diálogos.
  final Color surface;

  /// Texto principal.
  final Color text;

  /// Color de resalte (botones, selección, barra de abajo).
  final Color accent;

  /// Texto e íconos sobre el acento.
  final Color onAccent;

  /// Barra de arriba y su texto.
  final Color appBar;
  final Color onAppBar;

  /// Colores de las manchas del fondo animado.
  final List<Color> blobColors;

  /// Familia de la tipografía (`null`: la de siempre).
  final String? fontFamily;

  /// Redondez de botones y hojas.
  final double radius;

  /// Si los botones y las hojas llevan un borde fino.
  final bool bordered;

  final BackdropStyle backdrop;
}

/// Id del tema por defecto: el de siempre, con modo claro/oscuro/AMOLED y
/// acento a elección.
const String classicThemeId = 'clasico';

const List<ThemePreset> themePresets = [
  ThemePreset(
    id: 'vintage',
    name: 'Vintage',
    blurb: 'Papel envejecido, tinta marrón y letra con serif.',
    brightness: Brightness.light,
    background: Color(0xFFF1E4CC),
    surface: Color(0xFFFAF1DE),
    text: Color(0xFF3A2917),
    accent: Color(0xFFA8461F),
    onAccent: Color(0xFFFFF6E5),
    appBar: Color(0xFF4A3322),
    onAppBar: Color(0xFFF6E8CC),
    blobColors: [Color(0xFFD9A066), Color(0xFFB5532A), Color(0xFFE6C27A)],
    fontFamily: 'serif',
    radius: 8,
  ),
  ThemePreset(
    id: 'terminal',
    name: 'Terminal',
    blurb: 'Negro y verde fósforo, letra monoespaciada y cuadrícula.',
    brightness: Brightness.dark,
    background: Color(0xFF040A08),
    surface: Color(0xFF0A1612),
    text: Color(0xFFB8FFDC),
    accent: Color(0xFF00F59B),
    onAccent: Color(0xFF00110A),
    appBar: Color(0xFF06120E),
    onAppBar: Color(0xFF00F59B),
    blobColors: [Color(0xFF00F59B), Color(0xFF00B8D4), Color(0xFF00F59B)],
    fontFamily: 'monospace',
    radius: 2,
    bordered: true,
    backdrop: BackdropStyle.grid,
  ),
  ThemePreset(
    id: 'neon',
    name: 'Neón',
    blurb: 'Violeta profundo con magenta y cian, estilo synthwave.',
    brightness: Brightness.dark,
    background: Color(0xFF0E0620),
    surface: Color(0xFF1A0E33),
    text: Color(0xFFF5EBFF),
    accent: Color(0xFFFF2BD6),
    onAccent: Color(0xFF1A0020),
    appBar: Color(0xFF1A0E33),
    onAppBar: Color(0xFFFF8CEB),
    blobColors: [Color(0xFFFF2BD6), Color(0xFF22D3EE), Color(0xFF7C3AED)],
    radius: 18,
  ),
  ThemePreset(
    id: 'papel',
    name: 'Papel',
    blurb: 'Blanco y negro, mucho aire y sin animaciones.',
    brightness: Brightness.light,
    background: Color(0xFFFBFBF8),
    surface: Color(0xFFFFFFFF),
    text: Color(0xFF111111),
    accent: Color(0xFF111111),
    onAccent: Color(0xFFFFFFFF),
    appBar: Color(0xFFFFFFFF),
    onAppBar: Color(0xFF111111),
    blobColors: [Color(0xFF111111)],
    radius: 4,
    bordered: true,
    backdrop: BackdropStyle.none,
  ),
  ThemePreset(
    id: 'vinilo',
    name: 'Vinilo 70s',
    blurb: 'Marrones cálidos, naranja y mostaza, formas bien redondas.',
    brightness: Brightness.dark,
    background: Color(0xFF1F130B),
    surface: Color(0xFF2D1B10),
    text: Color(0xFFFFE9C9),
    accent: Color(0xFFF28C28),
    onAccent: Color(0xFF2A1400),
    appBar: Color(0xFF3A2314),
    onAppBar: Color(0xFFFFD9A0),
    blobColors: [Color(0xFFF28C28), Color(0xFFE0B13A), Color(0xFFB5441E)],
    radius: 28,
  ),
];

/// El tema con ese [id], o `null` para el clásico (y para cualquier id que
/// no exista, por ejemplo uno de una versión futura).
ThemePreset? themePresetById(String? id) {
  for (final preset in themePresets) {
    if (preset.id == id) return preset;
  }
  return null;
}

/// Contraste entre dos colores (1 a 21), según WCAG.
double contrastRatio(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  final light = la > lb ? la : lb;
  final dark = la > lb ? lb : la;
  return (light + 0.05) / (dark + 0.05);
}
