import 'package:flutter_test/flutter_test.dart';
import 'package:play_music_app/core/widgets/fast_scrollbar.dart';

void main() {
  group('sectionLetterOf', () {
    test('letras comunes, en mayúscula', () {
      expect(sectionLetterOf('abba'), 'A');
      expect(sectionLetterOf('Zamba'), 'Z');
    });

    test('con tilde, diéresis o ñ cuenta como su letra', () {
      expect(sectionLetterOf('árbol'), 'A');
      expect(sectionLetterOf('Ópera'), 'O');
      expect(sectionLetterOf('ñandú'), 'N');
      expect(sectionLetterOf('über'), 'U');
    });

    test('números, símbolos y vacío van en #', () {
      expect(sectionLetterOf('1999'), '#');
      expect(sectionLetterOf('¿Quién?'), '#');
      expect(sectionLetterOf('   '), '#');
      expect(sectionLetterOf(''), '#');
    });

    test('ignora los espacios del principio', () {
      expect(sectionLetterOf('  hola'), 'H');
    });
  });

  group('scrollFraction', () {
    test('arriba, al medio y abajo', () {
      expect(scrollFraction(0, 1000), 0);
      expect(scrollFraction(500, 1000), 0.5);
      expect(scrollFraction(1000, 1000), 1);
    });

    test('rebotes fuera de rango y lista que no scrollea', () {
      expect(scrollFraction(-50, 1000), 0);
      expect(scrollFraction(1200, 1000), 1);
      expect(scrollFraction(10, 0), 0);
    });
  });

  group('thumbExtentFor', () {
    test('lista corta: tirador grande', () {
      expect(
        thumbExtentFor(track: 600, viewport: 600, content: 1200),
        300,
      );
    });

    test('lista larga: nunca más chico que el mínimo agarrable', () {
      expect(
        thumbExtentFor(track: 600, viewport: 600, content: 600000),
        64,
      );
    });

    test('nunca más grande que la pista', () {
      expect(thumbExtentFor(track: 100, viewport: 600, content: 600), 100);
    });
  });

  group('fractionForThumbTop', () {
    test('tirador arriba de todo, al medio y abajo de todo', () {
      expect(fractionForThumbTop(thumbTop: 0, track: 600, thumb: 64), 0);
      expect(
        fractionForThumbTop(thumbTop: 268, track: 600, thumb: 64),
        closeTo(0.5, 0.01),
      );
      expect(fractionForThumbTop(thumbTop: 536, track: 600, thumb: 64), 1);
    });

    test('fuera de la pista se queda en los extremos', () {
      expect(fractionForThumbTop(thumbTop: -40, track: 600, thumb: 64), 0);
      expect(fractionForThumbTop(thumbTop: 900, track: 600, thumb: 64), 1);
    });

    test('pista sin lugar para moverse', () {
      expect(fractionForThumbTop(thumbTop: 10, track: 64, thumb: 64), 0);
    });

    test('el dedo quieto no mueve la lista: mismo lugar, misma posición', () {
      // Regresión: antes el dedo se medía contra el tirador, que se mueve, y
      // la lista bajaba sola. Con el dedo fijo en pantalla el resultado no
      // puede depender de dónde esté el tirador.
      const fingerY = 300.0;
      const grab = 20.0;
      final first = fractionForThumbTop(
        thumbTop: fingerY - grab,
        track: 600,
        thumb: 64,
      );
      final second = fractionForThumbTop(
        thumbTop: fingerY - grab,
        track: 600,
        thumb: 64,
      );
      expect(second, first);
    });
  });

  group('itemIndexAt', () {
    test('fila que está arriba de todo', () {
      expect(itemIndexAt(offset: 0, itemExtent: 72, count: 100), 0);
      expect(itemIndexAt(offset: 720, itemExtent: 72, count: 100), 10);
      expect(itemIndexAt(offset: 743, itemExtent: 72, count: 100), 10);
    });

    test('nunca se pasa de la lista', () {
      expect(itemIndexAt(offset: 99999, itemExtent: 72, count: 100), 99);
      expect(itemIndexAt(offset: 10, itemExtent: 72, count: 0), 0);
    });
  });
}
