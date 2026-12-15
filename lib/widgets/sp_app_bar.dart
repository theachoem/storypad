import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:storypad/core/constants/layout_constants.dart';
import 'package:storypad/widgets/sp_rail_controls.dart';

/// Use instead of [AppBar] (same parameters) for a page's or a sheet's bar.
///
/// On a phone with a side status rail (iPhone Duo), it always shows its controls in the rail ([SpRailControls]), on a
/// page or in a sheet: Back or Close on top, the actions below. Everywhere else it's exactly [AppBar]. Where iOS keeps
/// horizontal bars (the inner screen in portrait) there's no rail, so the bar stays as it is. Set [railControls] false
/// to keep a bar's controls in it, as for a bar in a nested navigator that doesn't reach the rail's side (a start-side
/// drawer, a centered dialog).
///
/// In a Cupertino sheet it adds the sheet's Close button itself (see [sheetCloseButton]): last in the bar, on top in
/// the rail.
class SpAppBar extends StatelessWidget implements PreferredSizeWidget {
  const SpAppBar({
    super.key,
    this.leading,
    this.automaticallyImplyLeading = true,
    this.title,
    this.actions,
    this.automaticallyImplyActions = true,
    this.flexibleSpace,
    this.bottom,
    this.elevation,
    this.scrolledUnderElevation,
    this.backgroundColor,
    this.foregroundColor,
    this.centerTitle,
    this.titleSpacing,
    this.toolbarHeight,
    this.forceMaterialTransparency = false,
    this.sheetCloseButton = true,
    this.railControls = true,
    this.railFilled = true,
    this.railFoldsAway = false,
    this.railVisible = true,
  });

  final Widget? leading;
  final bool automaticallyImplyLeading;
  final Widget? title;
  final List<Widget>? actions;
  final bool automaticallyImplyActions;
  final Widget? flexibleSpace;
  final PreferredSizeWidget? bottom;
  final double? elevation;
  final double? scrolledUnderElevation;
  final Color? backgroundColor;
  final Color? foregroundColor;
  final bool? centerTitle;
  final double? titleSpacing;
  final double? toolbarHeight;
  final bool forceMaterialTransparency;

  /// In a Cupertino sheet, whether to add a Close button that closes the whole sheet, in place of the Back button the
  /// bar would imply. False for a bar with its own way to close.
  final bool sheetCloseButton;

  /// Whether the leading button and the actions move to a side status rail (iPhone Duo). False keeps them in the bar.
  final bool railControls;

  /// Whether, in a side status rail, the icon buttons get a soft filled background ([SpRailControls.filled]).
  final bool railFilled;

  /// Whether, once its toolbar folds (no title, its controls in the side rail), the bar takes no height at all, its
  /// top inset included, so the page scrolls right to the screen's top. The page then pads its own scrolling content
  /// with [foldedAwayTopPadding]. False keeps the top inset, as a strip the page scrolls under.
  final bool railFoldsAway;

  /// Whether its controls in the side rail show ([SpRailControls.visible]): false fades them out, for a bar that hides
  /// itself, which doesn't hide them, as they're in the overlay.
  final bool railVisible;

  /// What a page whose bar folds away ([railFoldsAway]) pads its scrolling content's top with: the screen's top inset
  /// and a little more, on iPhone Duo; 0 elsewhere, where the bar doesn't fold.
  static double foldedAwayTopPadding(BuildContext context) {
    if (!SpRailControls.hasRail(context)) return 0;
    return LayoutConstants.sideRailTopPadding + LayoutConstants.sideRailFoldedAwayGap;
  }

  /// Same as [AppBar]'s.
  @override
  Size get preferredSize => Size.fromHeight((toolbarHeight ?? kToolbarHeight) + (bottom?.preferredSize.height ?? 0));

  /// The sheet's Close button, when the bar is in a Cupertino sheet and adds one.
  Widget? _buildSheetCloseButton(BuildContext context) {
    if (!sheetCloseButton || !CupertinoSheetRoute.hasParentSheet(context)) return null;
    return CloseButton(onPressed: () => CupertinoSheetRoute.popSheet(context));
  }

  /// The leading button the bar would show: the given one, or the one [AppBar] implies (a drawer, Back or Close).
  Widget? _resolveLeading(BuildContext context, {required bool impliesLeading}) {
    if (leading != null || !impliesLeading) return leading;
    if (Scaffold.maybeOf(context)?.hasDrawer ?? false) return const DrawerButton();

    final ModalRoute<Object?>? route = ModalRoute.of(context);
    if (!(route?.impliesAppBarDismissal ?? false)) return null;

    return route!.fullscreenDialog ? const CloseButton() : const BackButton();
  }

  @override
  Widget build(BuildContext context) {
    final Widget? sheetCloseButton = _buildSheetCloseButton(context);

    // A sheet is closed with its Close button, so the bar doesn't imply a Back button that pops it.
    final bool impliesLeading = automaticallyImplyLeading && sheetCloseButton == null;

    // Close (a sheet's) and Back go on top in the rail.
    final List<Widget> navigation = [?sheetCloseButton, ?_resolveLeading(context, impliesLeading: impliesLeading)];

    // The end drawer's button, as AppBar implies it with no actions and a Scaffold end drawer: made here, so that in
    // the rail it goes with the actions, and the bar, without its actions there, doesn't imply one of its own.
    final bool impliesEndDrawerButton =
        automaticallyImplyActions && (actions?.isEmpty ?? true) && (Scaffold.maybeOf(context)?.hasEndDrawer ?? false);
    final List<Widget> railActions = [...?actions, if (impliesEndDrawerButton) const EndDrawerButton()];

    final bool hasControls = navigation.isNotEmpty || railActions.isNotEmpty;
    final bool inRail = railControls && hasControls && SpRailControls.hasRail(context);

    // With its controls in the rail and no title, the toolbar would be an empty band: it folds away, leaving the top
    // inset (unless [railFoldsAway]) and the bar's `bottom`, and the page starts below them. A flexible space stays, in
    // what's left of the bar. The Scaffold places the body where the bar ends, but lets the bar fill [preferredSize],
    // fixed before the rail is known: so the bar is given its folded height. (It can't pad the page instead: a Scaffold
    // drops the body's top padding under a bar.)
    final bool foldToolbar = inRail && title == null;
    final bool foldAway = foldToolbar && railFoldsAway;
    final double barHeight = foldToolbar ? (bottom?.preferredSize.height ?? 0) : preferredSize.height;
    final double topInset = foldAway ? 0 : MediaQuery.paddingOf(context).top;

    final Widget appBar = AppBar(
      leading: inRail ? null : leading,
      automaticallyImplyLeading: !inRail && impliesLeading,
      title: title,
      actions: inRail ? null : [...?actions, ?sheetCloseButton],
      automaticallyImplyActions: !inRail && automaticallyImplyActions,
      flexibleSpace: flexibleSpace,
      bottom: bottom,
      elevation: elevation,
      scrolledUnderElevation: scrolledUnderElevation,
      backgroundColor: backgroundColor,
      foregroundColor: foregroundColor,
      centerTitle: centerTitle,
      titleSpacing: titleSpacing,
      toolbarHeight: foldToolbar ? 0 : toolbarHeight,
      primary: !foldAway,
      forceMaterialTransparency: forceMaterialTransparency,
    );

    return SpRailControls(
      navigation: inRail ? navigation : const [],
      actions: inRail ? railActions : const [],
      // Below the bar, should it reach lower than the status block.
      minTop: topInset + barHeight,
      filled: railFilled,
      visible: railVisible,
      child: foldToolbar ? SizedBox(height: topInset + barHeight, child: appBar) : appBar,
    );
  }
}
