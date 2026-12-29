import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:play_music_app/theme/theme_presets.dart';

/// Revisa la página web (`site/`), que se publica en GitHub Pages.
void main() {
  final html = File('site/index.html').readAsStringSync();
  final js = File('site/app.js').readAsStringSync();

  test('los archivos y secciones enlazados existen', () {
    final refs = RegExp(
      r'(?:href|src)="([^"]+)"',
    ).allMatches(html).map((m) => m.group(1)!);
    for (final ref in refs) {
      if (ref.startsWith('https://') || ref == './') continue;
      if (ref.startsWith('#')) {
        expect(html, contains('id="${ref.substring(1)}"'), reason: ref);
      } else {
        expect(File('site/$ref').existsSync(), isTrue, reason: ref);
      }
    }
  });

  test('ofrece la descarga y dice que se desarrolla con Claude', () {
    expect(
      html,
      contains('https://github.com/B3njaminGC/Resonar/releases/latest'),
    );
    expect(html, contains('Claude (Anthropic)'));
  });

  test('los temas de la página son los de la app', () {
    String hex(int argb) =>
        '#${(argb & 0xFFFFFF).toRadixString(16).padLeft(6, '0')}';
    for (final tema in themePresets) {
      final linea = js
          .split('\n')
          .firstWhere((l) => l.contains('"id": "${tema.id}"'), orElse: () => '');
      expect(linea, isNotEmpty, reason: 'falta ${tema.id} en app.js');
      expect(linea, contains('"nombre": "${tema.name}"'));
      expect(linea, contains('"fondo": "${hex(tema.background.toARGB32())}"'));
      expect(linea, contains('"acento": "${hex(tema.accent.toARGB32())}"'));
    }
  });
}
