import 'dart:ui' show SemanticsAction, Tristate;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:family_grocery_planner/ui/components/buttons/springy_button.dart';

void main() {
  Widget buildHarness(Widget child) {
    return MaterialApp(
      home: Scaffold(
        body: Center(child: child),
      ),
    );
  }

  group('SpringyButton accessibility and tap latency', () {
    testWidgets(
      'exposes button semantics and activates on SemanticsAction.tap',
      (tester) async {
        final handle = tester.ensureSemantics();
        try {
          var tapCount = 0;
          await tester.pumpWidget(
            buildHarness(
              SpringyButton(
                semanticLabel: 'Save item',
                onTap: () => tapCount++,
                child: const Icon(Icons.check),
              ),
            ),
          );

          final node = tester.getSemantics(find.byType(SpringyButton));
          final data = node.getSemanticsData();
          expect(data.flagsCollection.isButton, isTrue);
          expect(data.flagsCollection.isEnabled, Tristate.isTrue);
          expect(data.hasAction(SemanticsAction.tap), isTrue);
          expect(data.label, 'Save item');

          tester.semantics.tap(find.semantics.byLabel('Save item'));
          await tester.pump();

          expect(tapCount, 1);
        } finally {
          handle.dispose();
        }
      },
    );

    testWidgets(
      'pointer tap fires onTap immediately and exactly once',
      (tester) async {
        var tapCount = 0;
        final pressedStates = <bool>[];
        await tester.pumpWidget(
          buildHarness(
            SpringyButton(
              onTap: () => tapCount++,
              onPressedChanged: pressedStates.add,
              child: const SizedBox(
                width: 120,
                height: 44,
                child: Center(child: Text('Submit')),
              ),
            ),
          ),
        );

        await tester.tap(find.text('Submit'));
        await tester.pump();

        expect(tapCount, 1);
        expect(pressedStates, [true, false]);

        await tester.pumpAndSettle();
        expect(tapCount, 1);
      },
    );

    testWidgets(
      'disabled SpringyButton exposes disabled button semantics without tap action',
      (tester) async {
        final handle = tester.ensureSemantics();
        try {
          await tester.pumpWidget(
            buildHarness(
              const SpringyButton(
                semanticLabel: 'Save item',
                onTap: null,
                child: Text('Save'),
              ),
            ),
          );

          final node = tester.getSemantics(find.byType(SpringyButton));
          final data = node.getSemanticsData();
          expect(data.flagsCollection.isButton, isTrue);
          expect(data.flagsCollection.isEnabled, Tristate.isFalse);
          expect(data.hasAction(SemanticsAction.tap), isFalse);
        } finally {
          handle.dispose();
        }
      },
    );
  });
}
