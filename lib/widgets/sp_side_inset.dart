import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Keeps [child] clear of the screen's side insets: the iPhone Duo's status rail, a notch in landscape. It's padded at
/// each side by [minimum] or the screen's inset there, whichever is more, as a `ListTile` pads its content, so it lines
/// up with the list rows around it.
///
/// Use it for anything that reaches the screen's side and isn't a `ListTile`: a list (`ListView`) leaves the side
/// insets to each of its rows, and a `ListTile` applies them itself, but a row of your own with a fixed padding runs
/// under the rail. For a scroll view's own padding, use [paddingOf].
class SpSideInset extends StatelessWidget {
  const SpSideInset({
    super.key,
    this.minimum = 16.0,
    required this.child,
  });

  /// The side padding where the screen has no inset, or less than this.
  final double minimum;

  final Widget child;

  /// The side padding [SpSideInset] gives: [minimum] or the screen's inset at each side, whichever is more. For a
  /// scroll view's `padding`, with the top and bottom it needs: `SpSideInset.paddingOf(context).copyWith(top: 16.0)`.
  static EdgeInsets paddingOf(BuildContext context, {double minimum = 16.0}) {
    final EdgeInsets insets = MediaQuery.paddingOf(context);
    return EdgeInsets.only(left: math.max(minimum, insets.left), right: math.max(minimum, insets.right));
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      bottom: false,
      minimum: EdgeInsets.symmetric(horizontal: minimum),
      child: child,
    );
  }
}
