import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:storypad/core/constants/layout_constants.dart';
import 'package:storypad/widgets/sp_fab_location.dart';
import 'package:storypad/widgets/sp_nested_navigation.dart';
import 'package:storypad/views/root/local_widgets/root_pages_media_query.dart';
import 'package:storypad/widgets/sp_status_bar_frame.dart';

/// [SpFabLocation.endFloat] puts the FAB in a side status rail (iPhone Duo) on the status icons' line, like the bar's
/// buttons: on a page, and in a nested navigator (the end drawers on a big window), which reaches the screen's end
/// edge. Without a rail it's where it always was.
void main() {
  const fabKey = Key('fab');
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

  Widget page({bool docked = false}) {
    return Builder(
      builder: (context) => Scaffold(
        floatingActionButtonLocation: docked ? SpFabLocation.endDocked(context) : SpFabLocation.endFloat(context),
        bottomNavigationBar: docked ? const SizedBox(height: 80) : null,
        floatingActionButton: FloatingActionButton(key: fabKey, onPressed: () {}, child: const Icon(Icons.add)),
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

  double fabCenterX(WidgetTester tester) => tester.getRect(find.byKey(fabKey)).center.dx;

  final iOS = TargetPlatformVariant.only(TargetPlatform.iOS);
  final double railLine = screenSize.width - LayoutConstants.sideRailIconsLine;

  testWidgets('a rail: the FAB on the rail\'s line', (tester) async {
    useDuoScreen(tester);
    await tester.pumpWidget(app(viewPadding: rail, home: page()));
    await settle(tester);

    expect(fabCenterX(tester), closeTo(railLine, 0.5));
  }, variant: iOS);

  testWidgets('a rail, in a nested navigator: the FAB on the rail\'s line too', (tester) async {
    useDuoScreen(tester);
    await tester.pumpWidget(
      app(
        viewPadding: rail,
        home: SpNestedNavigation(initialScreen: page()),
      ),
    );
    await settle(tester);

    expect(fabCenterX(tester), closeTo(railLine, 0.5));
  }, variant: iOS);

  testWidgets('no rail, in a nested navigator: the FAB where it always was', (tester) async {
    useDuoScreen(tester);
    await tester.pumpWidget(
      app(
        viewPadding: noRail,
        home: SpNestedNavigation(initialScreen: page()),
      ),
    );
    await settle(tester);

    final Rect fab = tester.getRect(find.byKey(fabKey));
    expect(fab.right, closeTo(screenSize.width - kFloatingActionButtonMargin, 0.5));
  }, variant: iOS);

  testWidgets('docked, a rail: the FAB on the rail\'s line, on the bottom bar\'s top edge', (tester) async {
    useDuoScreen(tester);
    await tester.pumpWidget(app(viewPadding: rail, home: page(docked: true)));
    await settle(tester);

    expect(fabCenterX(tester), closeTo(railLine, 0.5));
    expect(tester.getRect(find.byKey(fabKey)).center.dy, closeTo(screenSize.height - 80, 0.5));
  }, variant: iOS);

  testWidgets('docked, no rail: on the bottom bar\'s top edge, as before', (tester) async {
    useDuoScreen(tester);
    await tester.pumpWidget(app(viewPadding: noRail, home: page(docked: true)));
    await settle(tester);

    final Rect fab = tester.getRect(find.byKey(fabKey));
    expect(fab.center.dy, closeTo(screenSize.height - 80, 0.5));
  }, variant: iOS);

  testWidgets('big window, a side cutout smaller than the sidebar\'s gutter: the FAB keeps clear of the cutout', (
    tester,
  ) async {
    const bigScreen = Size(1000, 700);
    const cutout = EdgeInsets.only(top: 24, right: 30);
    tester.view.physicalSize = bigScreen;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(size: bigScreen, padding: cutout, viewPadding: cutout),
        child: SpStatusBarFrame(
          child: MaterialApp(
            builder: (context, child) => RootPagesMediaQuery(bigScreen: true, child: child!),
            home: page(),
          ),
        ),
      ),
    );
    await settle(tester);

    final Rect fab = tester.getRect(find.byKey(fabKey));
    expect(fab.right, closeTo(bigScreen.width - kFloatingActionButtonMargin - cutout.right, 0.5));
  });
}
