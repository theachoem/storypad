import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:storypad/core/constants/layout_constants.dart';
import 'package:storypad/core/services/status_bar_frame_service.dart';

enum SpRailSide { left, right }

/// Where a page's own controls go in a side status rail (iPhone Duo): a column on the rail's side, centered on
/// [centerLine], below [statusBlockBottom].
class SpRailPlacement {
  const SpRailPlacement({
    required this.side,
    required this.width,
    required this.centerLine,
    required this.statusBlockBottom,
  });

  final SpRailSide side;

  /// The screen's own inset on that side: the rail's width.
  final double width;

  /// Distance from that edge to the status icons' line.
  final double centerLine;

  /// The status block's bottom, from the top of the screen.
  final double statusBlockBottom;
}

/// Provides the side status rail (iPhone Duo) and where iOS draws the status bar in it, fetched from the platform
/// ([StatusBarFrameService]) and fetched again as the phone folds or rotates. The FAB (`SpFabLocation`) and app bar
/// actions (`SpAppBar`) sit on its line ([railOf]): iOS doesn't center the rail's icons in the side inset it reports,
/// so the inset alone puts them off it.
///
/// Placed in `app.dart`, under the screen's own `MediaQuery`: below it the insets are rewritten (an extra top inset
/// with a rail, a big window's sidebar gutters), so the rail is detected here. Always in the tree, null without one.
class SpStatusBarFrame extends StatefulWidget {
  const SpStatusBarFrame({
    super.key,
    required this.child,
  });

  final Widget child;

  /// iPhone Duo puts the status bar in a rail on one side, reported as that side's inset with none on top. A notched
  /// iPhone reports a top inset in portrait and both sides in landscape, so it never matches.
  static bool hasSideStatusRail(EdgeInsets viewPadding) {
    if (defaultTargetPlatform != TargetPlatform.iOS) return false;

    final EdgeInsets insets = viewPadding;
    return insets.top == 0 && (insets.left > 0) != (insets.right > 0);
  }

  /// The screen's own side insets (a cutout, the Duo's rail), left and right only: below this, on a big window, the
  /// pages' insets also hold the sidebar's gutter (`RootPagesMediaQuery`). Zero without an [SpStatusBarFrame] above.
  static EdgeInsets screenSideInsetsOf(BuildContext context) {
    final _StatusBarFrameScope? scope = context.dependOnInheritedWidgetOfExactType<_StatusBarFrameScope>();
    return scope?.screenSideInsets ?? EdgeInsets.zero;
  }

  /// Where controls go in the side status rail on the context's end side (right, or left in RTL), or null if there's
  /// none there.
  static SpRailPlacement? railOf(BuildContext context) {
    final _StatusBarFrameScope? scope = context.dependOnInheritedWidgetOfExactType<_StatusBarFrameScope>();
    final ({SpRailSide side, double width})? rail = scope?.rail;
    if (rail == null) return null;

    final SpRailSide endSide = Directionality.of(context) == .rtl ? .left : .right;
    if (rail.side != endSide) return null;

    final StatusBarFrame? frame = scope?.frame;
    final double? iconsLine = rail.side == .right ? frame?.centerFromRight : frame?.centerFromLeft;

    // From where iOS draws the status bar when it says; else where the Duo's are measured to be.
    return SpRailPlacement(
      side: rail.side,
      width: rail.width,
      centerLine: math.min(iconsLine ?? LayoutConstants.sideRailIconsLine, rail.width),
      statusBlockBottom: iconsLine != null ? frame!.rect.bottom : LayoutConstants.sideRailStatusBlockBottom,
    );
  }

  @override
  State<SpStatusBarFrame> createState() => _SpStatusBarFrameState();
}

class _SpStatusBarFrameState extends State<SpStatusBarFrame> {
  ({SpRailSide side, double width})? rail;
  StatusBarFrame? frame;

  Size? _size;
  EdgeInsets? _viewPadding;

  /// Bumped on every change of the screen, so a fetch for an earlier one is dropped.
  int _request = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    // Only the size and view padding, so the keyboard's animation doesn't land here on every frame.
    final Size size = MediaQuery.sizeOf(context);
    final EdgeInsets viewPadding = MediaQuery.viewPaddingOf(context);
    if (size == _size && viewPadding == _viewPadding) return;

    _size = size;
    _viewPadding = viewPadding;

    final int request = ++_request;
    rail = _railFrom(viewPadding);
    if (rail != null) {
      // After this frame, by when iOS has laid out its status bar for the new size; and again once a rotation's
      // animation has settled, in case the first read caught it midway.
      WidgetsBinding.instance.addPostFrameCallback((_) => _fetch(request));
      Future.delayed(Durations.long2, () => _fetch(request));
    } else {
      frame = null;
    }
  }

  static ({SpRailSide side, double width})? _railFrom(EdgeInsets viewPadding) {
    if (!SpStatusBarFrame.hasSideStatusRail(viewPadding)) return null;
    return viewPadding.right > 0 ? (side: .right, width: viewPadding.right) : (side: .left, width: viewPadding.left);
  }

  Future<void> _fetch(int request) async {
    final StatusBarFrame? fetched = await StatusBarFrameService.fetch();
    if (!mounted || request != _request || fetched == frame) return;
    setState(() => frame = fetched);
  }

  @override
  Widget build(BuildContext context) {
    return _StatusBarFrameScope(
      rail: rail,
      frame: frame,
      screenSideInsets: EdgeInsets.only(left: _viewPadding?.left ?? 0, right: _viewPadding?.right ?? 0),
      child: widget.child,
    );
  }
}

class _StatusBarFrameScope extends InheritedWidget {
  const _StatusBarFrameScope({
    required this.rail,
    required this.frame,
    required this.screenSideInsets,
    required super.child,
  });

  final ({SpRailSide side, double width})? rail;
  final StatusBarFrame? frame;
  final EdgeInsets screenSideInsets;

  @override
  bool updateShouldNotify(_StatusBarFrameScope oldWidget) {
    return rail != oldWidget.rail || frame != oldWidget.frame || screenSideInsets != oldWidget.screenSideInsets;
  }
}
