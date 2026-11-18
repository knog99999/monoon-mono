import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monoon/designsystem/widgets/glass_surface.dart';

Future<void> _pump(WidgetTester tester, {bool highContrast = false}) =>
    tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(highContrast: highContrast),
          child: Scaffold(
            body: Center(
              child: GlassSurface(
                borderRadius: BorderRadius.circular(20),
                child: const SizedBox(
                  width: 200,
                  height: 60,
                  child: Text('내용'),
                ),
              ),
            ),
          ),
        ),
      ),
    );

BoxDecoration _decorationOf(WidgetTester tester) =>
    tester
            .widget<DecoratedBox>(
              find.descendant(
                of: find.byType(GlassSurface),
                matching: find.byType(DecoratedBox),
              ),
            )
            .decoration
        as BoxDecoration;

void main() {
  testWidgets('뒤의 화면을 흐리게 하고 바탕은 반투명하다', (tester) async {
    await _pump(tester);

    final filter = tester.widget<BackdropFilter>(find.byType(BackdropFilter));
    expect(filter.enabled, isTrue);
    expect(_decorationOf(tester).color!.a, closeTo(0.5, 0.2));
    expect(find.text('내용'), findsOneWidget);
  });

  testWidgets('흐림은 유리의 둥근 모양 안에만 적용된다', (tester) async {
    await _pump(tester);

    final clip = tester.widget<ClipRRect>(
      find.ancestor(
        of: find.byType(BackdropFilter),
        matching: find.byType(ClipRRect),
      ),
    );
    expect(clip.borderRadius, BorderRadius.circular(20));
  });

  testWidgets('기기에서 고대비를 켜면 비치지 않는 바탕과 테두리로 바꾼다', (tester) async {
    await _pump(tester, highContrast: true);

    final filter = tester.widget<BackdropFilter>(find.byType(BackdropFilter));
    final decoration = _decorationOf(tester);
    final scheme = Theme.of(
      tester.element(find.byType(GlassSurface)),
    ).colorScheme;

    expect(filter.enabled, isFalse);
    expect(decoration.color, scheme.surface);
    expect(decoration.color!.a, 1);
    expect((decoration.border! as Border).top.color, scheme.outline);
  });
}
