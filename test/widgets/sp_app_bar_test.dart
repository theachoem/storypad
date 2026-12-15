import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:storypad/core/constants/layout_constants.dart';
import 'package:storypad/widgets/sp_app_bar.dart';
import 'package:storypad/widgets/sp_nested_navigation.dart';
import 'package:storypad/widgets/sp_rail_controls.dart';
import 'package:storypad/widgets/sp_status_bar_frame.dart';

/// A bar's controls always move into a side status rail (iPhone Duo), on a page or in a sheet: a column below the bar,
/// on the status icons' line (where it's measured to be, as tests can't ask iOS where it draws them), Back or Close on
/// top and the actions below. Without a rail, or opted out, they stay in the bar. A Cupertino
/// sheet's bar gets a Close button.
void main() {
  const actionKey = Key('action');
  const screenSize = Size(466, 678);
  const rail = EdgeInsets.only(right: 84, bottom: 34);

  /// [appTop]: the top inset the app adds on its own (app.dart does, with a rail), after the rail is read.
  Widget app({required EdgeInsets viewPadding, required Widget home, double appTop = 0}) {
    return MediaQuery(
      data: MediaQueryData(size: screenSize, padding: viewPadding, viewPadding: viewPadding),
      child: SpStatusBarFrame(
        child: MaterialApp(
          home: home,
          builder: (context, child) {
            final MediaQueryData data = MediaQuery.of(context);
            return MediaQuery(
              data: data.copyWith(
                padding: data.padding.copyWith(top: data.padding.top + appTop),
                viewPadding: data.viewPadding.copyWith(top: data.viewPadding.top + appTop),
              ),
              child: child!,
            );
          },
        ),
      ),
    );
  }

  Widget page({bool railControls = true}) {
    return Scaffold(
      appBar: SpAppBar(
        title: const Text('Title'),
        railControls: railControls,
        actions: [
          IconButton(key: actionKey, onPressed: () {}, icon: const Icon(Icons.edit)),
          SpRailControls.adaptive(child: const Text('Done'), compact: const Icon(Icons.check)),
        ],
      ),
    );
  }

  Finder actionInBar() => find.descendant(of: find.byType(AppBar), matching: find.byKey(actionKey));
  Finder backInBar() => find.descendant(of: find.byType(AppBar), matching: find.byType(BackButton));

  Finder closeInBar() => find.descendant(of: find.byType(AppBar), matching: find.byType(CloseButton));

  /// A home page that opens [page] in a Cupertino sheet.
  Widget sheetOpening(Widget page) {
    return Builder(
      builder: (context) => Scaffold(
        body: TextButton(
          onPressed: () => showCupertinoSheet<void>(context: context, scrollableBuilder: (_, _) => page),
          child: const Text('sheet'),
        ),
      ),
    );
  }

  /// A home page that pushes [page], so it has a Back button.
  Widget pushing(Widget page) {
    return Builder(
      builder: (context) => Scaffold(
        body: TextButton(
          onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page)),
          child: const Text('push'),
        ),
      ),
    );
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

  Widget untitledPage({bool railFoldsAway = false}) {
    return Scaffold(
      appBar: SpAppBar(
        railFoldsAway: railFoldsAway,
        actions: [IconButton(key: actionKey, onPressed: () {}, icon: const Icon(Icons.edit))],
      ),
      body: Builder(
        builder: (context) => Text('body ${SpAppBar.foldedAwayTopPadding(context)}'),
      ),
    );
  }

  Finder body() => find.textContaining('body');

  testWidgets('a rail, no title: the empty toolbar folds away, leaving the top inset', (tester) async {
    useDuoScreen(tester);
    await tester.pumpWidget(app(viewPadding: rail, appTop: 16, home: untitledPage()));
    await settle(tester);

    expect(actionInBar(), findsNothing);
    expect(tester.getTopLeft(body()).dy, 16);
  }, variant: iOS);

  testWidgets('a rail, no title, folding away: no bar at all, and the page is told what to pad', (tester) async {
    useDuoScreen(tester);
    await tester.pumpWidget(app(viewPadding: rail, appTop: 16, home: untitledPage(railFoldsAway: true)));
    await settle(tester);

    expect(actionInBar(), findsNothing);
    expect(tester.getTopLeft(body()).dy, 0);
    expect(find.text('body ${LayoutConstants.sideRailTopPadding + LayoutConstants.sideRailFoldedAwayGap}'), findsOne);
  }, variant: iOS);

  testWidgets('no rail, no title, folding away asked: the bar keeps its height, the page pads nothing', (tester) async {
    useDuoScreen(tester);
    await tester.pumpWidget(
      app(viewPadding: const EdgeInsets.only(top: 59, bottom: 34), home: untitledPage(railFoldsAway: true)),
    );
    await settle(tester);

    expect(actionInBar(), findsOneWidget);
    expect(tester.getTopLeft(body()).dy, 59 + kToolbarHeight);
    expect(find.text('body 0.0'), findsOne);
  }, variant: iOS);

  testWidgets('a rail, with a title: the toolbar keeps its height for it', (tester) async {
    useDuoScreen(tester);
    await tester.pumpWidget(app(viewPadding: rail, home: page()));
    await settle(tester);

    expect(actionInBar(), findsNothing);
    expect(tester.getRect(find.byType(AppBar)).height, kToolbarHeight);
  }, variant: iOS);

  Widget heroPage() {
    return Scaffold(
      appBar: SpAppBar(
        actions: [
          Hero(
            tag: 'action',
            child: IconButton(key: actionKey, onPressed: () {}, icon: const Icon(Icons.edit)),
          ),
        ],
      ),
    );
  }

  bool heroEnabled(WidgetTester tester) => find
      .ancestor(of: find.byKey(actionKey), matching: find.byType(HeroMode))
      .evaluate()
      .every((e) => (e.widget as HeroMode).enabled);

  testWidgets('a rail: its buttons\' heroes don\'t fly', (tester) async {
    useDuoScreen(tester);
    await tester.pumpWidget(app(viewPadding: rail, home: heroPage()));
    await settle(tester);

    expect(actionInBar(), findsNothing);
    expect(heroEnabled(tester), isFalse);
  }, variant: iOS);

  testWidgets('no rail: the bar\'s heroes fly as before', (tester) async {
    useDuoScreen(tester);
    await tester.pumpWidget(app(viewPadding: const EdgeInsets.only(top: 59, bottom: 34), home: heroPage()));
    await settle(tester);

    expect(actionInBar(), findsOneWidget);
    expect(heroEnabled(tester), isTrue);
  }, variant: iOS);

  Widget drawerPage({required bool withActions}) {
    return Scaffold(
      endDrawer: const Drawer(child: Text('drawer')),
      appBar: SpAppBar(
        title: const Text('Title'),
        actions: withActions ? [IconButton(key: actionKey, onPressed: () {}, icon: const Icon(Icons.edit))] : null,
      ),
    );
  }

  Finder endDrawerButtonInBar() => find.descendant(of: find.byType(AppBar), matching: find.byType(EndDrawerButton));

  testWidgets('a rail, an end drawer and actions: no implied end drawer button, in the bar or the rail', (
    tester,
  ) async {
    useDuoScreen(tester);
    await tester.pumpWidget(app(viewPadding: rail, home: drawerPage(withActions: true)));
    await settle(tester);

    expect(actionInBar(), findsNothing);
    expect(find.byKey(actionKey), findsOneWidget);
    expect(find.byType(EndDrawerButton), findsNothing);
  }, variant: iOS);

  testWidgets('a rail, an end drawer and no actions: its implied button in the rail, and it opens the drawer', (
    tester,
  ) async {
    useDuoScreen(tester);
    await tester.pumpWidget(app(viewPadding: rail, home: drawerPage(withActions: false)));
    await settle(tester);

    expect(endDrawerButtonInBar(), findsNothing);
    expect(find.byType(EndDrawerButton), findsOneWidget);

    await tester.tap(find.byType(EndDrawerButton));
    await settle(tester);
    expect(find.text('drawer'), findsOneWidget);
  }, variant: iOS);

  testWidgets('no rail, an end drawer and no actions: the bar implies its button, as AppBar does', (tester) async {
    useDuoScreen(tester);
    await tester.pumpWidget(
      app(viewPadding: const EdgeInsets.only(top: 59, bottom: 34), home: drawerPage(withActions: false)),
    );
    await settle(tester);

    expect(endDrawerButtonInBar(), findsOneWidget);
  }, variant: iOS);

  testWidgets('no rail: the actions stay in the bar', (tester) async {
    useDuoScreen(tester);
    await tester.pumpWidget(app(viewPadding: const EdgeInsets.only(top: 59, bottom: 34), home: page()));
    await settle(tester);

    expect(actionInBar(), findsOneWidget);
    expect(find.text('Done'), findsOneWidget);
    expect(find.byIcon(Icons.check), findsNothing);
  }, variant: iOS);

  testWidgets('a rail: the actions move to it, below the bar, centered on its line', (tester) async {
    useDuoScreen(tester);
    await tester.pumpWidget(app(viewPadding: rail, home: page()));
    await settle(tester);

    expect(find.byKey(actionKey), findsOneWidget);
    expect(actionInBar(), findsNothing);

    final Rect action = tester.getRect(find.byKey(actionKey));
    expect(action.center.dx, closeTo(screenSize.width - LayoutConstants.sideRailIconsLine, 0.5));
    expect(action.top, greaterThan(LayoutConstants.sideRailStatusBlockBottom));

    // An action too wide for the rail shows its compact form there.
    expect(find.text('Done'), findsNothing);
    expect(find.byIcon(Icons.check), findsOneWidget);
  }, variant: iOS);

  testWidgets('no rail, a pushed page: Back stays in the bar', (tester) async {
    useDuoScreen(tester);
    await tester.pumpWidget(app(viewPadding: const EdgeInsets.only(top: 59, bottom: 34), home: pushing(page())));
    await tester.tap(find.text('push'));
    await settle(tester);

    expect(backInBar(), findsOneWidget);
    expect(actionInBar(), findsOneWidget);
  }, variant: iOS);

  testWidgets('a rail, a pushed page: Back moves to the rail\'s top, the actions below it', (tester) async {
    useDuoScreen(tester);
    await tester.pumpWidget(app(viewPadding: rail, home: pushing(page())));
    await tester.tap(find.text('push'));
    await settle(tester);

    expect(find.byType(BackButton), findsOneWidget);
    expect(backInBar(), findsNothing);

    final Rect back = tester.getRect(find.byType(BackButton));
    final Rect action = tester.getRect(find.byKey(actionKey));
    expect(back.center.dx, closeTo(screenSize.width - LayoutConstants.sideRailIconsLine, 0.5));
    expect(back.top, greaterThan(LayoutConstants.sideRailStatusBlockBottom));
    expect(action.top, greaterThan(back.bottom));

    await tester.tap(find.byType(BackButton));
    await settle(tester);
    expect(find.text('push'), findsOneWidget);
  }, variant: iOS);

  testWidgets('a rail, opted out: the actions stay in the bar', (tester) async {
    useDuoScreen(tester);
    await tester.pumpWidget(app(viewPadding: rail, home: page(railControls: false)));
    await settle(tester);

    expect(actionInBar(), findsOneWidget);
  }, variant: iOS);

  testWidgets('a rail, in a nested navigator: the controls move to the rail too', (tester) async {
    useDuoScreen(tester);
    await tester.pumpWidget(
      app(
        viewPadding: rail,
        home: SpNestedNavigation(initialScreen: page()),
      ),
    );
    await settle(tester);

    expect(actionInBar(), findsNothing);
    final Rect action = tester.getRect(find.byKey(actionKey));
    expect(action.center.dx, closeTo(screenSize.width - LayoutConstants.sideRailIconsLine, 0.5));
    expect(action.top, greaterThan(LayoutConstants.sideRailStatusBlockBottom));
  }, variant: iOS);

  testWidgets('no rail, in a nested navigator: the controls stay in the bar', (tester) async {
    useDuoScreen(tester);
    await tester.pumpWidget(
      app(
        viewPadding: const EdgeInsets.only(top: 59, bottom: 34),
        home: SpNestedNavigation(initialScreen: page()),
      ),
    );
    await settle(tester);

    expect(actionInBar(), findsOneWidget);
  }, variant: iOS);

  testWidgets('no rail, a Cupertino sheet: Close is last in the bar, no Back', (tester) async {
    useDuoScreen(tester);
    await tester.pumpWidget(app(viewPadding: const EdgeInsets.only(top: 59, bottom: 34), home: sheetOpening(page())));
    await tester.tap(find.text('sheet'));
    await settle(tester);

    expect(closeInBar(), findsOneWidget);
    expect(find.byType(BackButton), findsNothing);
    expect(tester.getRect(closeInBar()).left, greaterThan(tester.getRect(actionInBar()).right));

    await tester.tap(closeInBar());
    await settle(tester);
    expect(find.byType(CloseButton), findsNothing);
  }, variant: iOS);

  testWidgets('a rail, a Cupertino sheet: Close moves to the rail\'s top, the actions below it', (tester) async {
    useDuoScreen(tester);
    await tester.pumpWidget(app(viewPadding: rail, home: sheetOpening(page())));
    await tester.tap(find.text('sheet'));
    await settle(tester);

    expect(find.byType(BackButton), findsNothing);
    expect(closeInBar(), findsNothing);
    expect(actionInBar(), findsNothing);

    final Rect close = tester.getRect(find.byType(CloseButton));
    final Rect action = tester.getRect(find.byKey(actionKey));
    expect(close.center.dx, closeTo(screenSize.width - LayoutConstants.sideRailIconsLine, 0.5));
    expect(close.top, greaterThan(LayoutConstants.sideRailStatusBlockBottom));
    expect(action.top, greaterThan(close.bottom));
    expect(find.byIcon(Icons.check), findsOneWidget);

    await tester.tap(find.byType(CloseButton));
    await settle(tester);
    expect(find.text('sheet'), findsOneWidget);
    expect(find.byType(CloseButton), findsNothing);
  }, variant: iOS);

  testWidgets('Android, even with the same insets: everything stays in the bar', (tester) async {
    useDuoScreen(tester);
    await tester.pumpWidget(app(viewPadding: rail, home: pushing(page())));
    await tester.tap(find.text('push'));
    await settle(tester);

    expect(actionInBar(), findsOneWidget);
    expect(backInBar(), findsOneWidget);
    expect(find.text('Done'), findsOneWidget);
  }, variant: TargetPlatformVariant.only(TargetPlatform.android));

  testWidgets('a regular iPhone in landscape (top 0, both sides inset): everything stays in the bar', (tester) async {
    useDuoScreen(tester);
    const landscape = EdgeInsets.only(left: 59, right: 59, bottom: 21);
    await tester.pumpWidget(app(viewPadding: landscape, home: pushing(page())));
    await tester.tap(find.text('push'));
    await settle(tester);

    expect(actionInBar(), findsOneWidget);
    expect(backInBar(), findsOneWidget);
    expect(find.text('Done'), findsOneWidget);
  }, variant: iOS);
}
