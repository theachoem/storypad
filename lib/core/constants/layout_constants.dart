import 'package:flutter/material.dart';

/// Sizes the app places its own chrome with (the big window's sidebar, the FAB).
///
/// Screen insets aren't here: notches, the home indicator and the iPhone Duo's status rail come from
/// the platform through `MediaQuery`, so they follow each device. What's left is our own layout, or Material's, which
/// doesn't change per device. Read them from here rather than writing the number, so one can become per-device or
/// fetched from the platform later without touching its callers.
abstract final class LayoutConstants {
  /// The big window's gutter on each side, clear of `RootSideBar`: every root page is inset this much
  /// (`RootPagesMediaQuery`), or by the screen's own inset if that's bigger.
  static const double sidebarInset = 88;

  /// Extra top inset when the status bar is a side rail (iPhone Duo): iOS reports no top inset, so a top-start back
  /// button would sit under the screen's rounded corner. iOS doesn't expose the corner radius, so this is fixed.
  static const double sideRailTopPadding = 16;

  /// What a page whose bar folds away on iPhone Duo (`SpAppBar.railFoldsAway`) leaves above its content, below the top
  /// inset ([sideRailTopPadding]), so it doesn't start tight under the screen's top.
  static const double sideRailFoldedAwayGap = 16;

  /// Where the iPhone Duo draws its status icons in the side rail: the line through their center, from the screen edge,
  /// and the bottom of their block, from the top. iOS reports only the rail's inset (84), not this (its status bar
  /// frame gave nothing usable there), and doesn't center the icons in the inset. Measured on the iOS 27 simulator
  /// (cover screen, portrait: icons centered 48 from the edge, block ending at 157). Used when the platform can't say
  /// (`SpStatusBarFrame.railOf`).
  static const double sideRailIconsLine = 48;
  static const double sideRailStatusBlockBottom = 160;

  /// How much of the screen's top a sheet that changes the page behind it (the story theme sheet) leaves clear, so the
  /// changes show while picking them: about what a regular iPhone leaves above that sheet's full content, so only short
  /// screens (the iPhone Duo's cover, an iPhone SE) cap it.
  static const double pagePeekAboveSheet = 160;

  /// Material's standard [FloatingActionButton] size (Flutter doesn't export it), unless the theme sets its own.
  static const double _defaultFabSize = 56;

  /// The standard FAB's size: the theme's, or Material's.
  static double fabSize(BuildContext context) {
    return Theme.of(context).floatingActionButtonTheme.sizeConstraints?.minWidth ?? _defaultFabSize;
  }
}
