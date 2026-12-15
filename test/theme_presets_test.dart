import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:play_music_app/core/widgets/animated_backdrop.dart';
import 'package:play_music_app/theme/theme_presets.dart';

void main() {
  group('temas', () {
    test('los ids no se repiten y ninguno pisa al clásico', () {
      final ids = [for (final preset in themePresets) preset.id];
      expect(ids.toSet().length, ids.length);
      expect(ids, isNot(contains(classicThemeId)));
    });

    test('un id desconocido o vacío cae en el clásico (null)', () {
      expect(themePresetById('no-existe'), isNull);
      expect(themePresetById(null), isNull);
      expect(themePresetById(classicThemeId), isNull);
      expect(themePresetById('terminal')?.name, 'Terminal');
    });

    test('el texto se lee sobre el fondo y sobre las tarjetas', () {
      for (final preset in themePresets) {
        expect(
          contrastRatio(preset.text, preset.background),
          greaterThanOrEqualTo(4.5),
          reason: '${preset.id}: texto sobre fondo',
        );
        expect(
          contrastRatio(preset.text, preset.surface),
          greaterThanOrEqualTo(4.5),
          reason: '${preset.id}: texto sobre tarjetas',
        );
      }
    });

    test('lo que va sobre el acento y sobre la barra se lee', () {
      for (final preset in themePresets) {
        expect(
          contrastRatio(preset.onAccent, preset.accent),
          greaterThanOrEqualTo(4.5),
          reason: '${preset.id}: texto sobre el acento',
        );
        expect(
          contrastRatio(preset.onAppBar, preset.appBar),
          greaterThanOrEqualTo(4.5),
          reason: '${preset.id}: texto sobre la barra de arriba',
        );
      }
    });

    test('el acento se distingue del fondo', () {
      for (final preset in themePresets) {
        expect(
          contrastRatio(preset.accent, preset.background),
          greaterThanOrEqualTo(3),
          reason: '${preset.id}: acento sobre fondo',
        );
      }
    });

    test('cada tema tiene colores para las manchas', () {
      for (final preset in themePresets) {
        expect(preset.blobColors, isNotEmpty, reason: preset.id);
      }
    });
  });

  group('contrastRatio', () {
    test('blanco sobre negro es 21 y es simétrico', () {
      expect(
        contrastRatio(Colors.white, Colors.black),
        closeTo(21, 0.01),
      );
      expect(
        contrastRatio(Colors.black, Colors.white),
        closeTo(21, 0.01),
      );
    });

    test('un color contra sí mismo es 1', () {
      expect(contrastRatio(Colors.red, Colors.red), closeTo(1, 0.001));
    });
  });

  group('backdropColorsFor', () {
    test('sin tema: tres manchas con el acento', () {
      final colors = backdropColorsFor(
        const Color(0xFF1DB954),
        null,
        alpha: 0.2,
      );
      expect(colors, hasLength(backdropBlobCount));
    });

    test('con tema: usa los colores del tema con la transparencia pedida', () {
      final preset = themePresetById('neon')!;
      final colors = backdropColorsFor(preset.accent, preset, alpha: 0.3);
      expect(colors, hasLength(preset.blobColors.length));
      expect(colors.first.a, closeTo(0.3, 0.01));
    });
  });
}
