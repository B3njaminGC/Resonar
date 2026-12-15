import 'package:flutter/material.dart';

import '../core/app_settings.dart';
import 'theme_presets.dart';

class AccentOption {
  const AccentOption(this.name, this.color);
  final String name;
  final Color color;
}

/// Tema de la app: modo (sistema/claro/oscuro/AMOLED) y color de acento.
class AppThemeController extends ChangeNotifier {
  AppThemeController._();

  static final AppThemeController instance = AppThemeController._();

  static const List<AccentOption> accents = [
    AccentOption('Naranja', Color(0xFFFF5722)),
    AccentOption('Violeta', Color(0xFF7C4DFF)),
    AccentOption('Azul', Color(0xFF2979FF)),
    AccentOption('Turquesa', Color(0xFF00BFA5)),
    AccentOption('Verde', Color(0xFF2EB85C)),
    AccentOption('Dorado', Color(0xFFFFB300)),
    AccentOption('Rosa', Color(0xFFE91E63)),
    AccentOption('Rojo', Color(0xFFE53935)),
  ];

  static const Map<String, String> modeLabels = {
    'system': 'Sistema',
    'light': 'Claro',
    'dark': 'Oscuro',
    'amoled': 'AMOLED',
  };

  String _mode = AppSettings.instance.themeMode;
  int _accentIndex = AppSettings.instance.accentIndex;

  String _presetId = AppSettings.instance.themePreset;

  /// El tema completo en uso, o `null` si es el clásico.
  ThemePreset? get preset => themePresetById(_presetId);

  Future<void> setPreset(String id) async {
    final next = themePresetById(id)?.id ?? classicThemeId;
    if (next == _presetId) return;
    _presetId = next;
    notifyListeners();
    await AppSettings.instance.setThemePreset(next);
  }

  String get mode => _mode;
  int get accentIndex => _accentIndex.clamp(0, accents.length - 1);
  Color get accent => preset?.accent ?? accents[accentIndex].color;

  ThemeMode get themeMode => switch (preset) {
    final ThemePreset p => p.brightness == Brightness.dark
        ? ThemeMode.dark
        : ThemeMode.light,
    null => _classicThemeMode,
  };

  ThemeMode get _classicThemeMode => switch (_mode) {
    'light' => ThemeMode.light,
    'dark' || 'amoled' => ThemeMode.dark,
    _ => ThemeMode.system,
  };

  Future<void> setMode(String value) async {
    if (!modeLabels.containsKey(value) || value == _mode) return;
    _mode = value;
    notifyListeners();
    await AppSettings.instance.setThemeMode(value);
  }

  Future<void> setAccent(int index) async {
    if (index == _accentIndex) return;
    _accentIndex = index;
    notifyListeners();
    await AppSettings.instance.setAccentIndex(index);
  }

  /// Arma el [ThemeData] de un tema completo.
  ThemeData _presetTheme(ThemePreset p) {
    final dark = p.brightness == Brightness.dark;
    final raised = Color.alphaBlend(p.text.withValues(alpha: 0.07), p.surface);
    final scheme =
        ColorScheme.fromSeed(
          seedColor: p.accent,
          brightness: p.brightness,
        ).copyWith(
          primary: p.accent,
          onPrimary: p.onAccent,
          surface: p.surface,
          onSurface: p.text,
          surfaceContainer: p.surface,
          surfaceContainerHigh: p.surface,
          surfaceContainerHighest: raised,
        );
    final base = ThemeData(brightness: p.brightness, useMaterial3: true);
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(p.radius),
      side: p.bordered
          ? BorderSide(color: p.text.withValues(alpha: 0.35))
          : BorderSide.none,
    );
    return base.copyWith(
      colorScheme: scheme,
      primaryColor: p.accent,
      scaffoldBackgroundColor: p.background,
      canvasColor: p.background,
      cardColor: p.surface,
      dividerColor: p.text.withValues(alpha: 0.14),
      textTheme: base.textTheme.apply(
        fontFamily: p.fontFamily,
        bodyColor: p.text,
        displayColor: p.text,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: p.appBar,
        foregroundColor: p.onAppBar,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: p.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(p.radius + 4),
          ),
          side: p.bordered
              ? BorderSide(color: p.text.withValues(alpha: 0.35))
              : BorderSide.none,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: p.accent,
          foregroundColor: p.onAccent,
          shape: shape,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: p.accent,
          foregroundColor: p.onAccent,
          shape: shape,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: p.text,
          side: BorderSide(color: p.text.withValues(alpha: 0.4)),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(p.radius),
          ),
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: p.accent,
        foregroundColor: p.onAccent,
        shape: shape,
      ),
      snackBarTheme: _snackBarTheme(
        background: dark ? p.surface : p.text,
        foreground: dark ? p.text : p.surface,
      ),
    );
  }

  ThemeData light() {
    final preset = this.preset;
    if (preset != null) return _presetTheme(preset);
    final scheme = ColorScheme.fromSeed(
      seedColor: accent,
      brightness: Brightness.light,
    ).copyWith(primary: accent, onPrimary: Colors.white);
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: scheme,
      primaryColor: accent,
      scaffoldBackgroundColor: const Color(0xFFF9F9F9),
      cardColor: Colors.white,
      appBarTheme: AppBarTheme(
        backgroundColor: accent,
        foregroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        elevation: 2,
      ),
      snackBarTheme: _snackBarTheme(
        background: const Color(0xFF2B2B2B),
        foreground: Colors.white,
      ),
    );
  }

  /// Avisos chicos y flotantes, no la barra ancha de Material.
  ///
  /// Un aviso es una confirmación ("listo, se agregó"), no algo que haya que
  /// leer: ocupa lo que mide su texto, se queda cerca del borde de abajo y se
  /// va solo. La duración va en `showNotice`, porque el tema no la define.
  static SnackBarThemeData _snackBarTheme({
    required Color background,
    required Color foreground,
  }) => SnackBarThemeData(
    behavior: SnackBarBehavior.floating,
    backgroundColor: background,
    contentTextStyle: TextStyle(color: foreground, fontSize: 13),
    elevation: 3,
    insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.all(Radius.circular(22)),
    ),
    actionTextColor: Colors.white,
  );

  ThemeData dark() {
    final preset = this.preset;
    if (preset != null) return _presetTheme(preset);
    final amoled = _mode == 'amoled';
    final scheme = ColorScheme.fromSeed(
      seedColor: accent,
      brightness: Brightness.dark,
    ).copyWith(primary: accent, onPrimary: Colors.white);
    final base = amoled ? Colors.black : const Color(0xFF121212);
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: amoled
          ? scheme.copyWith(surface: Colors.black)
          : scheme,
      primaryColor: accent,
      scaffoldBackgroundColor: base,
      cardColor: amoled ? const Color(0xFF0B0B0B) : const Color(0xFF1F1F1F),
      canvasColor: base,
      appBarTheme: AppBarTheme(
        // Las barras llevan el color de acento, también en oscuro.
        backgroundColor: accent,
        foregroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
      ),
      snackBarTheme: _snackBarTheme(
        background: amoled ? const Color(0xFF1A1A1A) : const Color(0xFF2E2E2E),
        foreground: Colors.white,
      ),
    );
  }
}
