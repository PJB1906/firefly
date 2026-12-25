import 'package:firefly/main.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final still in [false, true]) {
    testWidgets('Entrance and press respect reduced motion $still', (
      tester,
    ) async {
      var taps = 0;
      Widget page(int id) => MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(disableAnimations: still),
          child: MissionEntrance(
            key: ValueKey(id),
            child: Center(child: action('Open', () => taps++)),
          ),
        ),
      );
      await tester.pumpWidget(page(1));
      double opacity() => tester
          .widget<Opacity>(
            find
                .descendant(
                  of: find.byType(MissionEntrance),
                  matching: find.byType(Opacity),
                )
                .first,
          )
          .opacity;
      expect(opacity(), still ? 1 : lessThan(1));
      await tester.pumpAndSettle();
      expect(opacity(), 1);
      await tester.pumpWidget(page(1));
      expect(opacity(), 1);
      await tester.pumpWidget(page(2));
      expect(opacity(), still ? 1 : lessThan(1));
      await tester.pumpAndSettle();
      final touch = await tester.startGesture(
        tester.getCenter(find.text('Open')),
      );
      await tester.pump();
      double scale() =>
          tester.widget<AnimatedScale>(find.byType(AnimatedScale).first).scale;
      expect(scale(), still ? 1 : lessThan(1));
      await touch.up();
      await tester.pumpAndSettle();
      expect(scale(), 1);
      expect(taps, 1);
    });
  }
}
