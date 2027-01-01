import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:play_music_app/core/widgets/intro_splash.dart';

void main() {
  group('IntroTimeline', () {
    test('empieza sin el disco y termina con todo en su lugar', () {
      expect(IntroTimeline.discRise(0), 0);
      expect(IntroTimeline.discRise(1), closeTo(1, 0.001));
      expect(IntroTimeline.arm(0), 0);
      expect(IntroTimeline.arm(1), 1);
      expect(IntroTimeline.splashNotes(0), 1);
      expect(IntroTimeline.splashNotes(1), 0);
      expect(IntroTimeline.overlay(0), 1);
      expect(IntroTimeline.overlay(1), 0);
      expect(IntroTimeline.text(0), 0);
      expect(IntroTimeline.text(1), 1);
    });

    test('las opacidades se mantienen entre 0 y 1', () {
      for (var step = 0; step <= 200; step++) {
        final t = step / 200;
        for (final value in [
          IntroTimeline.text(t),
          IntroTimeline.glow(t),
          IntroTimeline.overlay(t),
          IntroTimeline.splashNotes(t),
          IntroTimeline.armOpacity(t),
          for (var i = 0; i < 3; i++) IntroTimeline.ring(t, i),
        ]) {
          expect(value, inInclusiveRange(0.0, 1.0), reason: 't=$t');
        }
      }
    });

    test('las ondas arrancan una después de la otra', () {
      expect(IntroTimeline.ring(0.6, 0), greaterThan(IntroTimeline.ring(0.6, 2)));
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
