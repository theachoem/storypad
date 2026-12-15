part of '../home_view.dart';

class _HomeEmpty extends StatelessWidget {
  const _HomeEmpty({
    required this.viewModel,
  });

  final HomeViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    String message = tr(
      'page.home.empty_message',
      namedArgs: {
        "YEAR": viewModel.year.toString(),
      },
    );

    return SingleChildScrollView(
      // Centered in what the screen's side insets leave (the iPhone Duo's rail).
      padding: SpSideInset.paddingOf(context, minimum: 0),
      child: SizedBox(
        height:
            MediaQuery.of(context).size.height -
            MediaQuery.of(context).padding.top -
            viewModel.scrollInfo.appBar(context).getExpandedHeight() -
            MediaQuery.of(context).padding.bottom,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SpTapEffect(
              effects: [
                SpTapEffectType.touchableOpacity,
                SpTapEffectType.scaleDown,
              ],
              onTap: () => SettingsRoute().push(context),
              child: Container(
                padding: const EdgeInsets.all(16.0),
                child: SpLoopAnimationBuilder(
                  loopCount: 10,
                  reverse: false,
                  duration: const Duration(seconds: 8),
                  reverseDuration: const Duration(seconds: 8),
                  builder: (context, value, child) {
                    IconData iconData;

                    if (value <= 0.25) {
                      iconData = SpIcons.theme;
                    } else if (value <= 0.5) {
                      iconData = SpIcons.darkMode;
                    } else if (value <= 0.75) {
                      iconData = SpIcons.lightMode;
                    } else {
                      iconData = SpIcons.font;
                    }

                    return AnimatedSwitcher(
                      switchInCurve: Curves.easeInOutQuad,
                      switchOutCurve: Curves.easeInOutQuad,
                      duration: Durations.long1,
                      transitionBuilder: (child, animation) {
                        return FadeTransition(
                          opacity: animation,
                          child: ScaleTransition(
                            scale: animation,
                            child: child,
                          ),
                        );
                      },
                      child: SpLoopAnimationBuilder(
                        key: ValueKey(iconData),
                        duration: const Duration(seconds: 2),
                        reverseDuration: const Duration(seconds: 2),
                        builder: (context, value, child) {
                          return Icon(
                            iconData,
                            size: 32.0,
                            color: Color.lerp(
                              ColorScheme.of(context).bootstrap.info.color,
                              ColorScheme.of(context).bootstrap.danger.color,
                              value,
                            ),
                          );
                        },
                      ),
                    );
                  },
                ),
              ),
            ),
            Container(
              constraints: const BoxConstraints(maxWidth: 200),
              margin: EdgeInsets.only(bottom: MediaQuery.of(context).padding.bottom + kToolbarHeight),
              child: Text.rich(
                textAlign: TextAlign.center,
                textScaler: MediaQuery.textScalerOf(context),
                TextSpan(
                  style: TextTheme.of(context).bodyLarge,
                  children: [
                    TextSpan(text: message.split("{EDIT_BUTTON}").first),
                    const WidgetSpan(
                      child: Icon(SpIcons.newStory, size: 16.0),
                      alignment: PlaceholderAlignment.middle,
                    ),
                    TextSpan(text: message.split("{EDIT_BUTTON}").last),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
