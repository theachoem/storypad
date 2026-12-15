import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:storypad/widgets/sp_side_inset.dart';

/// [SpSideInset] pads its child at each side by its minimum or the screen's inset there, whichever is more (as a
/// `ListTile` pads its content), so a row of its own lines up with list rows and stays clear of the iPhone Duo's rail.
void main() {
  const screenSize = Size(466, 678);

  Widget app({required EdgeInsets padding, required Widget child}) {
    return MediaQuery(
      data: MediaQueryData(size: screenSize, padding: padding, viewPadding: padding),
      child: Directionality(textDirection: .ltr, child: child),
    );
  }

  const Key childKey = Key('child');

  void useScreen(WidgetTester tester) {
    tester.view.physicalSize = screenSize;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  testWidgets('no side inset: the minimum on each side', (tester) async {
    useScreen(tester);
    await tester.pumpWidget(
      app(
        padding: EdgeInsets.zero,
        child: const SpSideInset(child: SizedBox.expand(key: childKey)),
      ),
    );

    final Rect rect = tester.getRect(find.byKey(childKey));
    expect(rect.left, 16);
    expect(rect.right, screenSize.width - 16);
  });

  testWidgets('a side inset bigger than the minimum (the Duo\'s rail): the inset on that side', (tester) async {
    useScreen(tester);
    await tester.pumpWidget(
      app(
        padding: const EdgeInsets.only(right: 84),
        child: const SpSideInset(child: SizedBox.expand(key: childKey)),
      ),
    );

    final Rect rect = tester.getRect(find.byKey(childKey));
    expect(rect.left, 16);
    expect(rect.right, screenSize.width - 84);
  });

  testWidgets('minimum 0: only the insets, and the child no longer sees them', (tester) async {
    useScreen(tester);
    late EdgeInsets inner;
    await tester.pumpWidget(
      app(
        padding: const EdgeInsets.only(right: 84),
        child: SpSideInset(
          minimum: 0,
          child: Builder(
            builder: (context) {
              inner = MediaQuery.paddingOf(context);
              return const SizedBox.expand(key: childKey);
            },
          ),
        ),
      ),
    );

    final Rect rect = tester.getRect(find.byKey(childKey));
    expect(rect.left, 0);
    expect(rect.right, screenSize.width - 84);
    expect(inner.right, 0);
  });

  testWidgets('paddingOf: the same sides, for a scroll view\'s padding', (tester) async {
    useScreen(tester);
    late EdgeInsets padding;
    await tester.pumpWidget(
      app(
        padding: const EdgeInsets.only(right: 84),
        child: Builder(
          builder: (context) {
            padding = SpSideInset.paddingOf(context);
            return const SizedBox();
          },
        ),
      ),
    );

    expect(padding, const EdgeInsets.only(left: 16, right: 84));
  });
}
