import 'dart:ui';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:storypad/app_theme.dart';
import 'package:storypad/core/extensions/matrix_4_extension.dart';
import 'package:storypad/providers/device_preferences_provider.dart';
import 'package:storypad/providers/in_app_purchase_provider.dart';
import 'package:storypad/views/home/home_view_model.dart' show HomeViewModel;
import 'package:storypad/views/home/local_widgets/end_drawer/home_end_drawer_state.dart';
import 'package:storypad/views/home/years/home_years_view.dart' show HomeYearsRoute, HomeYearsView;
import 'package:storypad/views/paywall/paywall_view.dart';
import 'package:storypad/widgets/side_items/side_items.dart';
import 'package:storypad/widgets/sp_fade_in.dart';
import 'package:storypad/widgets/sp_pro_badge.dart';
import 'package:storypad/widgets/sp_rail_controls.dart';
import 'package:storypad/widgets/sp_tap_effect.dart';
import 'package:storypad/widgets/sp_theme_mode_icon.dart';

class HomeEndDrawer extends StatelessWidget {
  const HomeEndDrawer({
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final viewModel = Provider.of<HomeViewModel>(context);
    final iapProvider = Provider.of<InAppPurchaseProvider>(context);

    if (viewModel.endDrawerState == HomeEndDrawerState.showYearsView) {
      if (viewModel.showFadeInYearEndDrawer) {
        return Material(
          color: ColorScheme.of(context).surface,
          child: SpFadeIn(
            builder: (context, animation, child) {
              return SpFadeIn(
                child: AnimatedBuilder(
                  animation: animation,
                  child: child,
                  builder: (context, child) {
                    return Transform(
                      transform: Matrix4.identity()..spTranslate(lerpDouble(24.0, 0, animation.value)!, 0.0),
                      child: child,
                    );
                  },
                ),
              );
            },
            child: HomeYearsView(
              params: HomeYearsRoute(viewModel: viewModel),
            ),
          ),
        );
      } else {
        return HomeYearsView(
          params: HomeYearsRoute(viewModel: viewModel),
        );
      }
    }

    final sideItems = SideItems.getEndDrawerItems(context, viewModel);

    // On iPhone Duo the light/dark button goes to the side rail; the Pro badge, too wide for it, stays in the bar.
    final bool hasRail = SpRailControls.hasRail(context);

    return SpRailControls(
      actions: [if (hasRail) _buildThemeModeButton(context)],
      child: _buildScaffold(context, sideItems: sideItems, isProUser: iapProvider.isProUser, hasRail: hasRail),
    );
  }

  Widget _buildThemeModeButton(BuildContext context) {
    return IconButton(
      tooltip: AppTheme.isDarkMode(context) ? tr("general.theme_mode.light") : tr("general.theme_mode.dark"),
      icon: SpThemeModeIcon(parentContext: context),
      onPressed: () => context.read<DevicePreferencesProvider>().toggleThemeMode(context),
    );
  }

  Widget _buildScaffold(
    BuildContext context, {
    required List<BaseSideItem> sideItems,
    required bool isProUser,
    required bool hasRail,
  }) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        forceMaterialTransparency: true,
        automaticallyImplyLeading: false,
        actions: [
          if (isProUser)
            SpTapEffect(
              onTap: () => const PaywallRoute().push(context),
              child: const Padding(
                padding: EdgeInsets.symmetric(vertical: 12.0),
                child: SpProBadge(),
              ),
            ),
          if (!hasRail) _buildThemeModeButton(context),
        ],
      ),
      body: ListView(
        controller: PrimaryScrollController.maybeOf(context),
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.only(
          top: MediaQuery.of(context).padding.top,
          // Not clear of the side rail (iPhone Duo): the drawer is too narrow to give up its width, and its tiles, short
          // with nothing at their end, can run under it.
          bottom: MediaQuery.of(context).padding.bottom + 16.0,
        ),
        children: sideItems.map((item) {
          if (item is CustomSideItem) {
            return item.builder(context);
          } else if (item is ListTileSideItem) {
            return ListTile(
              leading: item.icon,
              title: Text(item.title),
              subtitle: item.subtitle != null ? Text(item.subtitle!) : null,
              onTap: () => item.onTap(context),
            );
          }
          return const SizedBox.shrink();
        }).toList(),
      ),
    );
  }
}
