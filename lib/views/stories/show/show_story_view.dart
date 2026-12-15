import 'package:easy_localization/easy_localization.dart';
import 'package:provider/provider.dart';
import 'package:storypad/core/databases/models/story_db_model.dart';
import 'package:storypad/core/objects/story_page_object.dart';
import 'package:storypad/core/services/windowed_detector_service.dart';
import 'package:storypad/views/stories/local_widgets/story_pages_manager.dart';
import 'package:storypad/views/stories/local_widgets/story_header.dart';
import 'package:storypad/views/stories/local_widgets/story_pages_builder.dart';
import 'package:storypad/views/stories/local_widgets/story_share_button.dart';
import 'package:storypad/views/stories/local_widgets/story_theme_button.dart';
import 'package:flutter/material.dart';
import 'package:storypad/widgets/base_view/base_route.dart';
import 'package:storypad/widgets/sp_animated_icon.dart';
import 'package:storypad/widgets/sp_icons.dart';
import 'package:storypad/widgets/sp_keyboard_listener.dart';
import 'package:storypad/widgets/sp_rail_controls.dart';
import 'package:storypad/widgets/sp_story_preference_theme.dart';
import 'package:storypad/widgets/sp_app_bar.dart';

import 'show_story_view_model.dart';

part 'show_story_content.dart';

class ShowStoryRoute extends BaseRoute {
  final int id;
  final StoryDbModel? story;

  ShowStoryRoute({
    required this.id,
    required this.story,
  });

  @override
  String get routeName {
    return 'stories/$id/show';
  }

  @override
  Widget buildPage(BuildContext context) => ShowStoryView(params: this);
}

class ShowStoryView extends StatelessWidget {
  const ShowStoryView({
    super.key,
    required this.params,
  });

  final ShowStoryRoute params;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<ShowStoryViewModel>(
      create: (context) => ShowStoryViewModel(params: params),
      builder: (context, child) {
        final viewModel = Provider.of<ShowStoryViewModel>(context);

        return PopScope(
          canPop: !viewModel.pagesManager.managingPage,
          onPopInvokedWithResult: (didPop, result) => viewModel.onPopInvokedWithResult(didPop, result, context),
          child: SpKeyboardListener(
            onKeyEvent: (event) => viewModel.handleKeyEvent(event, context),
            child: SpStoryPreferenceTheme(
              preferences: viewModel.story?.preferences,
              child: _ShowStoryContent(viewModel),
            ),
          ),
        );
      },
    );
  }
}
