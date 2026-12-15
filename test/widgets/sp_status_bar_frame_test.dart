import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:storypad/core/services/status_bar_frame_service.dart';
import 'package:storypad/widgets/sp_status_bar_frame.dart';

/// A side status rail (iPhone Duo) is one side's inset with no top inset; a notched iPhone never looks like one. The
/// FAB centers on the rail's icons' line, measured from the status bar's frame, not on half the inset.
void main() {
  testWidgets('a side status rail: one side\'s inset, none on top, on iOS only', (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;

    expect(SpStatusBarFrame.hasSideStatusRail(const EdgeInsets.only(right: 84, bottom: 34)), isTrue);
    expect(SpStatusBarFrame.hasSideStatusRail(const EdgeInsets.only(left: 84, bottom: 34)), isTrue);

    // Notched iPhone portrait and landscape, iPhone Duo inner portrait, no insets.
    expect(SpStatusBarFrame.hasSideStatusRail(const EdgeInsets.only(top: 59, bottom: 34)), isFalse);
    expect(SpStatusBarFrame.hasSideStatusRail(const EdgeInsets.only(left: 59, right: 59, bottom: 21)), isFalse);
    expect(SpStatusBarFrame.hasSideStatusRail(const EdgeInsets.only(top: 82, bottom: 34)), isFalse);
    expect(SpStatusBarFrame.hasSideStatusRail(EdgeInsets.zero), isFalse);

    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    expect(SpStatusBarFrame.hasSideStatusRail(const EdgeInsets.only(right: 48)), isFalse);

    debugDefaultTargetPlatformOverride = null;
  });

  test('the icons\' line: the status bar\'s center, from the side it sits on', () {
    const size = Size(466, 678);

    // A block at the top of a right-side rail, its center 46 from the right edge.
    const right = StatusBarFrame(rect: Rect.fromLTWH(466 - 46 - 30, 0, 60, 120), sceneSize: size);
    expect(right.centerFromRight, 46);
    expect(right.centerFromLeft, isNull);

    const left = StatusBarFrame(rect: Rect.fromLTWH(16, 0, 60, 120), sceneSize: size);
    expect(left.centerFromLeft, 46);
    expect(left.centerFromRight, isNull);
  });
}
