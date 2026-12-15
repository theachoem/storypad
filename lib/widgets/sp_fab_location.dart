import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:storypad/core/constants/layout_constants.dart';
import 'package:storypad/core/services/windowed_detector_service.dart';
import 'package:storypad/widgets/sp_nested_navigation.dart';
import 'package:storypad/widgets/sp_status_bar_frame.dart';

// On big screen, root view will modify the default padding which pushes FAB too far to the edge.
// This custom FAB location will add extra offset to compensate for that.
//
// Return default location on small screen. Either way, a screen end inset that can hold the FAB takes it (see
// _SpInsetFabLocation).
class SpFabLocation extends StandardFabLocation with FabEndOffsetX, FabFloatOffsetY {
  const SpFabLocation();

  static FloatingActionButtonLocation endFloat(BuildContext context) {
    if (_railLocation(context) case final location?) return location;

    // When in a nested navigation, we want to keep the default behavior as it consider smaller width or nested in a screen.
    if (SpNestedNavigation.maybeOf(context) != null) return FloatingActionButtonLocation.endFloat;

    return WindowedDetectorService.isBigWindow(context) ? const SpFabLocation() : FloatingActionButtonLocation.endFloat;
  }

  /// Docked on the bottom bar's top edge (throwback's question bar), or in the side status rail like [endFloat].
  static FloatingActionButtonLocation endDocked(BuildContext context) {
    return _railLocation(context, docked: true) ?? FloatingActionButtonLocation.endDocked;
  }

  /// In a side status rail (iPhone Duo) on the end side, on its icons' line, like the app bar actions (`SpAppBar`).
  /// In a nested navigator too (the end drawers on a big window): each of the app's reaches the screen's end edge, so
  /// the rail is at its end as well, where its bar's buttons already are. Null when there's no rail, or it's too narrow.
  /// [docked]: on the bottom bar's top edge, as [endDocked], rather than floating above it.
  static FloatingActionButtonLocation? _railLocation(BuildContext context, {bool docked = false}) {
    final double fabSize = LayoutConstants.fabSize(context);
    final SpRailPlacement? rail = SpStatusBarFrame.railOf(context);
    if (rail == null || !_SpInsetFabLocation.fits(rail.width, fabSize)) return null;
    return docked ? _SpInsetDockedFabLocation(fabSize, rail.centerLine) : _SpInsetFabLocation(fabSize, rail.centerLine);
  }

  @override
  double getOffsetX(ScaffoldPrelayoutGeometry scaffoldGeometry, double adjustment) {
    return switch (scaffoldGeometry.textDirection) {
      TextDirection.rtl =>
        _leftOffsetX(scaffoldGeometry, adjustment) +
            LayoutConstants.sidebarInset -
            scaffoldGeometry.minViewPadding.bottom,
      TextDirection.ltr =>
        _rightOffsetX(scaffoldGeometry, adjustment) +
            LayoutConstants.sidebarInset -
            scaffoldGeometry.minViewPadding.bottom,
    };
  }

  /// Calculates x-offset for left-aligned [FloatingActionButtonLocation]s.
  double _leftOffsetX(ScaffoldPrelayoutGeometry scaffoldGeometry, double adjustment) {
    return kFloatingActionButtonMargin + scaffoldGeometry.minInsets.left - adjustment;
  }

  /// Calculates x-offset for right-aligned [FloatingActionButtonLocation]s.
  double _rightOffsetX(ScaffoldPrelayoutGeometry scaffoldGeometry, double adjustment) {
    return scaffoldGeometry.scaffoldSize.width -
        kFloatingActionButtonMargin -
        scaffoldGeometry.minInsets.right -
        scaffoldGeometry.floatingActionButtonSize.width +
        adjustment;
  }

  @override
  String toString() => 'FloatingActionButtonLocation.endFloat';
}

/// When a side status rail (iPhone Duo, 84) on the end side can hold the FAB, the FAB sits in it, below the status
/// block, instead of beside it in the content.
///
/// A standard FAB is centered on [centerLine]: the rail's status icons' line, from where iOS draws them
/// (`SpStatusBarFrame`), folded or open. iOS doesn't center them in the inset it reports, so half the inset is only the
/// fallback. Anything wider (the extended FAB, the home's opened new-story menu) keeps the same edge gap, so it lines
/// up with where the FAB was.
class _SpInsetFabLocation extends StandardFabLocation with FabFloatOffsetY {
  const _SpInsetFabLocation(this.fabSize, this.centerLine);

  /// A standard (not small, large or extended) FAB's size (`LayoutConstants.fabSize`).
  final double fabSize;

  /// Distance from the FAB's screen edge to the line a standard FAB centers on.
  final double centerLine;

  /// Whether an end inset can hold a [fabSize] FAB with a margin on each side.
  static bool fits(double endInset, double fabSize) => endInset >= fabSize + kFloatingActionButtonMargin;

  /// Gap between the screen edge and the FAB: a standard FAB centered on [centerLine].
  double get _edgeGap => math.max(centerLine - fabSize / 2, kFloatingActionButtonMargin / 2);

  @override
  double getOffsetX(ScaffoldPrelayoutGeometry scaffoldGeometry, double adjustment) {
    return switch (scaffoldGeometry.textDirection) {
      .rtl => _edgeGap - adjustment,
      .ltr =>
        scaffoldGeometry.scaffoldSize.width - _edgeGap - scaffoldGeometry.floatingActionButtonSize.width + adjustment,
    };
  }

  @override
  bool operator ==(Object other) =>
      other.runtimeType == runtimeType &&
      other is _SpInsetFabLocation &&
      other.fabSize == fabSize &&
      other.centerLine == centerLine;

  @override
  int get hashCode => Object.hash(fabSize, centerLine);

  @override
  String toString() => 'FloatingActionButtonLocation.endFloat';
}

/// [_SpInsetFabLocation] docked on the bottom bar's top edge, as [FloatingActionButtonLocation.endDocked].
class _SpInsetDockedFabLocation extends _SpInsetFabLocation with FabDockedOffsetY {
  const _SpInsetDockedFabLocation(super.fabSize, super.centerLine);

  @override
  bool operator ==(Object other) =>
      other is _SpInsetDockedFabLocation && other.fabSize == fabSize && other.centerLine == centerLine;

  @override
  int get hashCode => Object.hash(runtimeType, fabSize, centerLine);

  @override
  String toString() => 'FloatingActionButtonLocation.endDocked';
}
