import 'dart:io';
import 'dart:math' as math;

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:storypad/app_theme.dart';
import 'package:storypad/core/constants/layout_constants.dart';
import 'package:storypad/core/constants/locale_constants.dart';
import 'package:storypad/core/services/windowed_detector_service.dart';
import 'package:storypad/core/types/font_size_option.dart';
import 'package:storypad/core/types/time_format_option.dart';
import 'package:storypad/providers/device_preferences_provider.dart';
import 'package:storypad/views/root/root_view.dart';
import 'package:storypad/widgets/sp_status_bar_frame.dart';

class App extends StatelessWidget {
  const App({
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return EasyLocalization(
      path: 'translations',
      supportedLocales: kSupportedLocales,
      fallbackLocale: kFallbackLocale,
      startLocale: kFallbackLocale,
      child: AppTheme(
        builder: (context, preferences, theme, darkTheme, themeMode) {
          MediaQueryData mediaQuery = MediaQuery.of(context);
          TextScaler textScaler = switch (preferences.fontSize) {
            null => MediaQuery.textScalerOf(context),
            FontSizeOption.small => const TextScaler.linear(0.85),
            FontSizeOption.normal => const TextScaler.linear(1.0),
            FontSizeOption.large => const TextScaler.linear(1.15),
            FontSizeOption.extraLarge => const TextScaler.linear(1.3),
          };

          double topMainMenuPadding = 0;

          // Add padding for macOS main menu bar.
          if (Platform.isMacOS) topMainMenuPadding = 24;

          // Add extra top padding for iPadOS windowed mode main menu bar.
          // In big window mode, the sidebar is present, so top menu padding has minimal UI impact.
          // For big windows, apply only a smaller top padding.
          if (Platform.isIOS && WindowedDetectorService.isWindowed(context)) {
            topMainMenuPadding = WindowedDetectorService.isBigWindow(context) ? 8 : 36;
          }

          // A side status rail (iPhone Duo) leaves no top inset: keep the top bar off the rounded corner.
          if (SpStatusBarFrame.hasSideStatusRail(mediaQuery.viewPadding)) {
            topMainMenuPadding = LayoutConstants.sideRailTopPadding;
          }

          final app = MediaQuery(
            data: mediaQuery.copyWith(
              padding: mediaQuery.padding.copyWith(top: mediaQuery.padding.top + topMainMenuPadding),
              viewPadding: mediaQuery.viewPadding.copyWith(top: mediaQuery.viewPadding.top + topMainMenuPadding),
              viewInsets: _nonNegative(mediaQuery.viewInsets),
              textScaler: textScaler,
              alwaysUse24HourFormat:
                  context.read<DevicePreferencesProvider>().timeFormatOf(context) == TimeFormatOption.h24,
            ),
            child: MaterialApp(
              debugShowCheckedModeBanner: false,
              themeMode: themeMode,
              theme: theme,
              darkTheme: darkTheme,
              home: const RootView(),
              localizationsDelegates: [
                ...EasyLocalization.of(context)!.delegates,
                DefaultCupertinoLocalizations.delegate,
                DefaultMaterialLocalizations.delegate,
                DefaultWidgetsLocalizations.delegate,
              ],
              supportedLocales: context.supportedLocales,
              locale: context.locale,
            ),
          );

          return SpStatusBarFrame(child: app);
        },
      ),
    );
  }

  /// iOS can report a keyboard inset below zero while the keyboard animates (its spring curve) or in iPad multitasking,
  /// and `CupertinoAlertDialog` asserts its padding (the inset plus its own) isn't negative.
  static EdgeInsets _nonNegative(EdgeInsets insets) {
    if (insets.isNonNegative) return insets;
    return EdgeInsets.fromLTRB(
      math.max(0, insets.left),
      math.max(0, insets.top),
      math.max(0, insets.right),
      math.max(0, insets.bottom),
    );
  }
}
