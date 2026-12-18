import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:play_music_app/core/widgets/intro_splash.dart';

void main() {
  group('IntroTimeline', () {
    test('empieza con el logo en el centro y termina con todo visible o apagado', () {
      expect(IntroTimeline.logoLift(0), 0);
      expect(IntroTimeline.logoLift(1), 1);
      expect(IntroTimeline.overlay(0), 1);
      expect(IntroTimeline.overlay(1), 0);
      expect(IntroTimeline.text(0), 0);
      expect(IntroTimeline.text(1), 1);
      expect(IntroTimeline.barsEnvelope(0), 0);
      expect(IntroTimeline.barsEnvelope(1), 0);
    });

    test('todo se mantiene entre 0 y 1 en cualquier momento', () {
      for (var step = 0; step <= 200; step++) {
        final t = step / 200;
        for (final value in [
          IntroTimeline.logoLift(t),
          IntroTimeline.text(t),
          IntroTimeline.glow(t),
          IntroTimeline.overlay(t),
          IntroTimeline.barsEnvelope(t),
          for (var i = 0; i < 3; i++) IntroTimeline.ring(t, i),
          for (var i = 0; i < 9; i++) IntroTimeline.bar(t, i),
        ]) {
          expect(value, inInclusiveRange(0.0, 1.0), reason: 't=$t');
        }
      }
    });

    test('las barras se mueven en el medio de la animación', () {
      final a = IntroTimeline.bar(0.5, 0);
      final b = IntroTimeline.bar(0.5, 4);
      expect(a, greaterThan(0));
      expect(a, isNot(b));
    });

    test('los anillos arrancan uno después del otro', () {
      expect(IntroTimeline.ring(0.2, 0), greaterThan(IntroTimeline.ring(0.2, 2)));
    });
  });

  group('IntroGate', () {
    testWidgets('se muestra una vez y después deja ver la app', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: IntroGate(
            enabled: true,
            accent: Colors.teal,
            child: Text('app'),
          ),
        ),
      );
      expect(find.byType(IntroSplash), findsOneWidget);
      await tester.pump(IntroTimeline.duration + const Duration(milliseconds: 100));
      await tester.pump();
      expect(find.byType(IntroSplash), findsNothing);
      expect(find.text('app'), findsOneWidget);

      // En el mismo arranque no vuelve a aparecer.
      await tester.pumpWidget(
        const MaterialApp(
          home: IntroGate(
            enabled: true,
            accent: Colors.teal,
            child: Text('otra'),
          ),
        ),
      );
      expect(find.byType(IntroSplash), findsNothing);
    });
  });
}
