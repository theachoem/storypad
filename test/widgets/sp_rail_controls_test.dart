import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:storypad/core/constants/layout_constants.dart';
import 'package:storypad/widgets/sp_rail_controls.dart';
import 'package:storypad/widgets/sp_status_bar_frame.dart';

/// A custom header's controls (home's more button, the story theme sheet's) go to the side status rail (iPhone Duo)
/// through [SpRailControls]: on the status icons' line, below the status block, navigation on top. Without a rail it
/// shows nothing. They keep the header's context, so a button there still reaches the page's [Scaffold].
void main() {
  const screenSize = Size(466, 678);
  const rail = EdgeInsets.only(right: 84, bottom: 34);
  const noRail = EdgeInsets.only(top: 59, bottom: 34);

  Widget app({required EdgeInsets viewPadding, required Widget home}) {
    return MediaQuery(
      data: MediaQueryData(size: screenSize, padding: viewPadding, viewPadding: viewPadding),
      child: SpStatusBarFrame(
        child: MaterialApp(home: home),
      ),
    );
  }

  /// A page whose header shows a more button itself without a rail, or gives it to [SpRailControls] with one, as home's
  /// tab bar does. The button opens the page's end drawer.
  Widget pageScaffold(BuildContext pageContext, {required bool filled}) {
    return Scaffold(
      // As home's end drawer on iPhone Duo: an overlay of its own, with a button of its own for the rail.
      endDrawer: Drawer(
        child: Overlay.wrap(
          child: Builder(
            builder: (context) {
              final bool hasRail = SpRailControls.hasRail(context);
              final Widget drawerButton = IconButton(
                key: const Key('drawer button'),
                icon: const Icon(Icons.dark_mode),
                onPressed: () {},
              );
              return SpRailControls(
                actions: [if (hasRail) drawerButton],
                child: Row(children: [const Text('drawer'), if (!hasRail) drawerButton]),
              );
            },
          ),
        ),
      ),
      onEndDrawerChanged: (isOpened) => SpRailControls.onDrawerChanged(pageContext, isOpened),
      body: Builder(
        builder: (context) {
          final bool hasRail = SpRailControls.hasRail(context);
          final Widget more = Builder(
            builder: (context) => IconButton(
              key: const Key('more'),
              icon: const Icon(Icons.more_vert),
              onPressed: () => Scaffold.of(context).openEndDrawer(),
            ),
          );

          return SpRailControls(
            filled: filled,
            navigation: [if (hasRail) const CloseButton()],
            actions: [if (hasRail) more],
            child: Row(children: [const Text('header'), if (!hasRail) more]),
          );
        },
      ),
    );
  }

  Widget page({bool filled = true}) {
    return Builder(builder: (context) => pageScaffold(context, filled: filled));
  }

  void useDuoScreen(WidgetTester tester) {
    tester.view.physicalSize = screenSize;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  Future<void> settle(WidgetTester tester) async {
    await tester.pumpAndSettle();
    // Let `SpStatusBarFrame`'s second fetch, after a rotation settles, run out.
    await tester.pump(const Duration(seconds: 1));
  }

  final iOS = TargetPlatformVariant.only(TargetPlatform.iOS);

  /// How opaque the rail button [key] shows: every fade around it, together.
  double opacityOf(WidgetTester tester, Key key) {
    return find
        .ancestor(of: find.byKey(key), matching: find.byType(AnimatedOpacity))
        .evaluate()
        .map((element) => (element.widget as AnimatedOpacity).opacity)
        .fold(1.0, (a, b) => a * b);
  }

  testWidgets('no rail: nothing in the rail, the header keeps its button', (tester) async {
    useDuoScreen(tester);
    await tester.pumpWidget(app(viewPadding: noRail, home: page()));
    await settle(tester);

    expect(find.byIcon(Icons.more_vert), findsOneWidget);
    expect(find.byType(CloseButton), findsNothing);
  }, variant: iOS);

  testWidgets('a rail: navigation on top, actions below, on the line, below the status block', (tester) async {
    useDuoScreen(tester);
    await tester.pumpWidget(app(viewPadding: rail, home: page()));
    await settle(tester);

    // Only in the rail, not also in the header's row.
    expect(find.byKey(const Key('more')), findsOneWidget);
    final Rect close = tester.getRect(find.byType(CloseButton));
    final Rect more = tester.getRect(find.byKey(const Key('more')));
    expect(close.center.dx, closeTo(screenSize.width - LayoutConstants.sideRailIconsLine, 0.5));
    expect(more.center.dx, closeTo(screenSize.width - LayoutConstants.sideRailIconsLine, 0.5));
    expect(close.top, greaterThan(LayoutConstants.sideRailStatusBlockBottom));
    expect(more.top, greaterThan(close.bottom));
  }, variant: iOS);

  testWidgets('a rail: a button there still reaches the page\'s Scaffold', (tester) async {
    useDuoScreen(tester);
    await tester.pumpWidget(app(viewPadding: rail, home: page()));
    await settle(tester);

    await tester.tap(find.byKey(const Key('more')));
    await settle(tester);
    expect(find.text('drawer'), findsOneWidget);
  }, variant: iOS);

  testWidgets('a rail: the buttons hide while the page\'s drawer is open', (tester) async {
    useDuoScreen(tester);
    await tester.pumpWidget(app(viewPadding: rail, home: page()));
    await settle(tester);

    double opacityOfMore() => opacityOf(tester, const Key('more'));

    expect(opacityOfMore(), 1);

    await tester.tap(find.byKey(const Key('more')));
    await settle(tester);
    expect(find.text('drawer'), findsOneWidget);
    expect(opacityOfMore(), 0);

    // The drawer's own rail button, in its own overlay, shows: on the line, and not faded with the page's.
    final Finder drawerButton = find.byKey(const Key('drawer button'));
    expect(tester.getRect(drawerButton).center.dx, closeTo(screenSize.width - LayoutConstants.sideRailIconsLine, 0.5));
    expect(opacityOf(tester, const Key('drawer button')), 1);

    Navigator.of(tester.element(find.text('drawer'))).pop();
    await settle(tester);
    expect(find.text('drawer'), findsNothing);
    expect(opacityOfMore(), 1);
  }, variant: iOS);

  testWidgets('a rail, not visible: the buttons fade out and let taps through', (tester) async {
    useDuoScreen(tester);
    Widget header({required bool visible}) {
      return Scaffold(
        body: SpRailControls(
          visible: visible,
          actions: [IconButton(key: const Key('share'), onPressed: () {}, icon: const Icon(Icons.share))],
          child: const Text('header'),
        ),
      );
    }

    await tester.pumpWidget(app(viewPadding: rail, home: header(visible: true)));
    await settle(tester);
    expect(opacityOf(tester, const Key('share')), 1);

    await tester.pumpWidget(app(viewPadding: rail, home: header(visible: false)));
    await settle(tester);
    expect(opacityOf(tester, const Key('share')), 0);
    expect(find.byKey(const Key('share')).hitTestable(), findsNothing);
  }, variant: iOS);

  testWidgets('a rail: buttons get a soft background, unless not filled', (tester) async {
    useDuoScreen(tester);
    Color? backgroundOfMore() {
      final BuildContext more = tester.element(find.byKey(const Key('more')));
      return IconButtonTheme.of(more).style?.backgroundColor?.resolve({});
    }

    await tester.pumpWidget(app(viewPadding: rail, home: page()));
    await settle(tester);
    expect(backgroundOfMore(), isNotNull);

    await tester.pumpWidget(app(viewPadding: rail, home: page(filled: false)));
    await settle(tester);
    expect(backgroundOfMore(), isNull);
  }, variant: iOS);

  testWidgets('Android, even with the same insets: nothing in the rail', (tester) async {
    useDuoScreen(tester);
    await tester.pumpWidget(app(viewPadding: rail, home: page()));
    await settle(tester);

    expect(find.byIcon(Icons.more_vert), findsOneWidget);
    expect(find.byType(CloseButton), findsNothing);
  }, variant: TargetPlatformVariant.only(TargetPlatform.android));
}
