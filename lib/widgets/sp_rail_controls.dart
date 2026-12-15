import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:storypad/core/extensions/color_scheme_extension.dart';
import 'package:storypad/widgets/sp_status_bar_frame.dart';

/// Shows a bar's or a header's controls in the side status rail (iPhone Duo), as Apple's iPhone Duo guidelines place
/// them: a column below the status block, on the status icons' line, the same as the FAB (`SpFabLocation`), with the
/// [navigation] buttons (Back, Close) on top and the [actions] below, each on a soft filled background (see [filled]).
/// Without a rail
/// it shows nothing, and [child] is all there is.
///
/// To use it: when [hasRail], give your buttons to it and leave them out of your own row; otherwise keep them there and
/// give it none. `SpAppBar` does this for every app bar; a custom header (home's tab bar, the story theme sheet) does
/// it itself.
///
/// The controls are shown through an [OverlayPortal] in the nearest [Overlay], so they keep [child]'s context
/// (providers, theme, popup menus anchoring to them, the route a Back button pops), fade with its route as it's pushed,
/// covered or popped, and in a nested navigator slide and clip with it. They're placed from that overlay's edges: on
/// the rail's line as long as it reaches the screen's top and the rail's side, as the app's all do. A control that's
/// too wide for the rail, like a text button, shows a compact form there with [adaptive] (or checks [isInRail]).
class SpRailControls extends StatefulWidget {
  const SpRailControls({
    super.key,
    this.navigation = const [],
    this.actions = const [],
    this.minTop = 0,
    this.filled = true,
    this.visible = true,
    required this.child,
  });

  /// Back or Close: on top.
  final List<Widget> navigation;

  /// The rest, below [navigation].
  final List<Widget> actions;

  /// The highest the controls start, from the overlay's top, as below a bar taller than the status block. They always
  /// start below the status block.
  final double minTop;

  /// Whether the icon buttons get a soft filled background, so they read as the bar's, apart from the page's content
  /// beside them. False for a button that stands on its own, like home's more button.
  final bool filled;

  /// Whether the controls show: false fades them out and lets taps through, as for a bar that hides (the media
  /// viewer's on tap) or a page that's not the one on screen. They're in the overlay, so they don't fade with the bar.
  final bool visible;

  final Widget child;

  /// Gap between the status block, or [minTop], and the first control.
  static const double _topGap = 8;

  /// Gap between the navigation buttons and the actions below them.
  static const double _groupGap = 8;

  /// Whether each route's drawer is open, by route: set by [onDrawerChanged], so the route's controls hide under it.
  static final Expando<ValueNotifier<bool>> _drawerOpenByRoute = Expando('SpRailControls drawer open');

  static ValueNotifier<bool>? _drawerOpenOf(ModalRoute<Object?>? route) {
    if (route == null) return null;
    return _drawerOpenByRoute[route] ??= ValueNotifier<bool>(false);
  }

  /// Hides the page's controls in the rail while its drawer is open: the rail is drawn above the whole page, drawer
  /// included, and a drawer opens without a route change. Pass to the page's `Scaffold`, from a context in the page:
  /// `onEndDrawerChanged: (isOpened) => SpRailControls.onDrawerChanged(context, isOpened)` (or `onDrawerChanged`).
  static void onDrawerChanged(BuildContext context, bool isOpened) {
    _drawerOpenOf(ModalRoute.of(context))?.value = isOpened;
  }

  /// Whether there's a side status rail for [context]'s controls to go to.
  static bool hasRail(BuildContext context) => SpStatusBarFrame.railOf(context) != null;

  /// Whether [context] is in controls shown in a side status rail, for a control to show a compact form there.
  static bool isInRail(BuildContext context) => context.dependOnInheritedWidgetOfExactType<_RailScope>() != null;

  /// [child] in its own row, [compact] in a side status rail: for a control too wide for the rail, like a text button.
  static Widget adaptive({required Widget child, required Widget compact}) {
    return Builder(builder: (context) => isInRail(context) ? compact : child);
  }

  @override
  State<SpRailControls> createState() => _SpRailControlsState();
}

class _SpRailControlsState extends State<SpRailControls> {
  final OverlayPortalController _controller = OverlayPortalController(debugLabel: 'SpRailControls');

  @override
  void initState() {
    super.initState();
    _controller.show();
  }

  @override
  Widget build(BuildContext context) {
    final bool hasControls = widget.navigation.isNotEmpty || widget.actions.isNotEmpty;
    final SpRailPlacement? rail = hasControls ? SpStatusBarFrame.railOf(context) : null;

    // Always wrapped when there's an overlay, so [child]'s state survives the rail coming and going as the phone folds.
    if (Overlay.maybeOf(context) == null) return widget.child;

    return OverlayPortal(
      controller: _controller,
      overlayChildBuilder: (context) => rail == null ? const SizedBox.shrink() : _buildControls(context, rail),
      child: widget.child,
    );
  }

  Widget _buildControls(BuildContext context, SpRailPlacement rail) {
    final AppBarThemeData appBarTheme = AppBarTheme.of(context);
    final double top = math.max(widget.minTop, rail.statusBlockBottom) + SpRailControls._topGap;

    // As wide as twice the line's distance from the edge, so the column's center is on the line.
    final double width = rail.centerLine * 2;

    final Widget column = Column(
      mainAxisSize: .min,
      children: [
        if (widget.navigation.isNotEmpty)
          IconTheme.merge(
            data: appBarTheme.iconTheme ?? const IconThemeData(),
            child: Column(mainAxisSize: .min, children: widget.navigation),
          ),
        if (widget.navigation.isNotEmpty && widget.actions.isNotEmpty) const SizedBox(height: SpRailControls._groupGap),
        if (widget.actions.isNotEmpty)
          IconTheme.merge(
            data: appBarTheme.actionsIconTheme ?? const IconThemeData(),
            child: Column(mainAxisSize: .min, children: widget.actions),
          ),
      ],
    );

    return Positioned(
      top: top,
      left: rail.side == .left ? 0 : null,
      right: rail.side == .right ? 0 : null,
      width: width,
      child: _buildRouteFade(
        context,
        child: _buildVisibility(
          // No hero flights from the rail: its buttons fade with their page, and a flight would lift one out of that
          // fade at full opacity. Only the rail's buttons: in a bar (any other device) a page's heroes fly as before.
          child: HeroMode(
            enabled: false,
            child: _RailScope(
              child: _buildButtonsTheme(context, child: column),
            ),
          ),
        ),
      ),
    );
  }

  /// Fades the controls out, letting taps through, when not [SpRailControls.visible].
  Widget _buildVisibility({required Widget child}) {
    return IgnorePointer(
      ignoring: !widget.visible,
      child: AnimatedOpacity(
        opacity: widget.visible ? 1 : 0,
        duration: Durations.medium1,
        curve: Curves.ease,
        child: child,
      ),
    );
  }

  /// When [SpRailControls.filled], gives the rail's icon buttons a soft filled background, the same as a selected
  /// `RootSideBar` item's. Any style the page's own theme sets still applies.
  Widget _buildButtonsTheme(BuildContext context, {required Widget child}) {
    if (!widget.filled) return child;

    final ColorScheme colorScheme = ColorScheme.of(context);
    final ButtonStyle filled = IconButton.styleFrom(
      backgroundColor: colorScheme.readOnly.surface2,
      disabledBackgroundColor: colorScheme.onSurface.withValues(alpha: 0.12),
    );

    return IconButtonTheme(
      data: IconButtonThemeData(style: filled.merge(IconButtonTheme.of(context).style)),
      child: child,
    );
  }

  /// Fades with [child]'s route: in as it's pushed, out as another page covers it or it's popped, and out while the
  /// route's drawer is open ([SpRailControls.onDrawerChanged]). Taps pass through until it's fully shown.
  ///
  /// Controls drawn in an overlay of their own, inside the drawer (its nested navigator, or the one home's end drawer
  /// wraps itself in), are the drawer's: they slide with it, so its opening doesn't hide them.
  Widget _buildRouteFade(BuildContext context, {required Widget child}) {
    final ModalRoute<Object?>? route = ModalRoute.of(context);
    final Animation<double>? animation = route?.animation;
    final Animation<double>? secondaryAnimation = route?.secondaryAnimation;
    if (animation == null || secondaryAnimation == null) return child;

    final Widget routeFade = _buildRouteAnimationFade(animation, secondaryAnimation, child: child);
    final bool inRouteOverlay = Overlay.maybeOf(context) == route?.navigator?.overlay;
    if (!inRouteOverlay) return routeFade;

    return ValueListenableBuilder<bool>(
      valueListenable: SpRailControls._drawerOpenOf(route)!,
      child: routeFade,
      builder: (context, drawerOpen, child) {
        return IgnorePointer(
          ignoring: drawerOpen,
          child: AnimatedOpacity(
            opacity: drawerOpen ? 0 : 1,
            duration: Durations.short4,
            child: child,
          ),
        );
      },
    );
  }

  Widget _buildRouteAnimationFade(
    Animation<double> animation,
    Animation<double> secondaryAnimation, {
    required Widget child,
  }) {
    return AnimatedBuilder(
      animation: Listenable.merge([animation, secondaryAnimation]),
      child: child,
      builder: (context, child) {
        final double opacity = (animation.value * (1 - secondaryAnimation.value)).clamp(0.0, 1.0);
        return IgnorePointer(
          ignoring: opacity < 1,
          child: Opacity(opacity: opacity, child: child),
        );
      },
    );
  }
}

/// Marks controls shown in a side status rail, for [SpRailControls.isInRail].
class _RailScope extends InheritedWidget {
  const _RailScope({required super.child});

  @override
  bool updateShouldNotify(_RailScope oldWidget) => false;
}
