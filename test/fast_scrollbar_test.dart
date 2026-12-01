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
        52,
      );
    });

    test('nunca más grande que la pista', () {
      expect(thumbExtentFor(track: 100, viewport: 600, content: 600), 100);
    });
  });

  group('fractionFromDrag', () {
    test('el dedo al centro del tirador marca la posición', () {
      expect(fractionFromDrag(dy: 26, track: 600, thumb: 52), 0);
      expect(fractionFromDrag(dy: 600 - 26, track: 600, thumb: 52), 1);
      expect(fractionFromDrag(dy: 300, track: 600, thumb: 52), closeTo(0.5, 1e-9));
    });

    test('fuera de la pista se queda en los extremos', () {
      expect(fractionFromDrag(dy: -40, track: 600, thumb: 52), 0);
      expect(fractionFromDrag(dy: 900, track: 600, thumb: 52), 1);
    });

    test('pista sin lugar para moverse', () {
      expect(fractionFromDrag(dy: 10, track: 52, thumb: 52), 0);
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
