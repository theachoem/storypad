import 'package:easy_localization/easy_localization.dart';
import 'package:storypad/core/databases/models/asset_db_model.dart';
import 'package:storypad/core/databases/models/story_db_model.dart';
import 'package:storypad/core/databases/models/template_db_model.dart';
import 'package:storypad/core/extensions/color_scheme_extension.dart';
import 'package:storypad/core/objects/gallery_template_object.dart';
import 'package:storypad/core/objects/story_page_object.dart';
import 'package:storypad/core/objects/story_page_objects_map.dart';
import 'package:storypad/core/services/windowed_detector_service.dart';
import 'package:storypad/core/types/editing_flow_type.dart';
import 'package:storypad/views/stories/local_widgets/story_app_bar_unfocus_area.dart';
import 'package:storypad/views/stories/local_widgets/story_pages_manager.dart';
import 'package:storypad/views/stories/local_widgets/story_header.dart';
import 'package:storypad/views/stories/local_widgets/story_pages_builder.dart';
import 'package:storypad/views/stories/local_widgets/story_share_button.dart';
import 'package:storypad/views/stories/local_widgets/story_theme_button.dart';
import 'package:provider/provider.dart';
import 'package:flutter/material.dart';
import 'package:storypad/widgets/base_view/base_route.dart';
import 'package:storypad/widgets/pages_toolbar/sp_pages_toolbar.dart';
import 'package:storypad/widgets/sp_animated_icon.dart';
import 'package:storypad/widgets/sp_app_bar.dart';
import 'package:storypad/widgets/sp_fade_in.dart';
import 'package:storypad/widgets/sp_icons.dart';
import 'package:storypad/widgets/sp_keyboard_listener.dart';
import 'package:storypad/widgets/sp_rail_controls.dart';
import 'package:storypad/widgets/sp_story_preference_theme.dart';

import 'edit_story_view_model.dart';

part 'edit_story_content.dart';

part 'local_widgets/done_button.dart';

class EditStoryRoute extends BaseRoute {
  final int? id;
  final int? initialYear;
  final int? initialMonth;
  final int? initialDay;
  final AssetDbModel? initialAsset;
  final List<int>? initialTagIds;
  final GalleryTemplateObject? galleryTemplate;
  final TemplateDbModel? template;
  final StoryDbModel? story;
  final int? initialPageIndex;
  final double initialPageScrollOffet;
  final StoryPageObjectsMap? pagesMap;
  final bool autoRequestLocation;

  EditStoryRoute({
    this.id,
    this.initialMonth,
    this.initialYear,
    this.initialDay,
    this.initialAsset,
    this.story,
    this.pagesMap,
    this.initialTagIds,
    this.initialPageIndex,
    this.initialPageScrollOffet = 0,
    this.galleryTemplate,
    this.template,
    this.autoRequestLocation = false,
  }) : assert(initialYear == null || id == null);

  @override
  String get className {
    if (id == null) {
      return "NewStoryRoute";
    } else {
      return "EditStoryRoute";
    }
  }

  @override
  Map<String, String?> get analyticsParameters {
    if (id != null) return {};

    return {
      'year': initialYear.toString(),
      'month': initialMonth.toString(),
      'day': initialDay.toString(),
      'has_initial_tag': initialTagIds?.isNotEmpty == true ? 'true' : 'false',
      'auto_request_location': autoRequestLocation ? 'true' : 'false',
    };
  }

  @override
  String? get routeName {
    if (id == null) {
      return 'stories/new';
    } else {
      return 'stories/$id/edit';
    }
  }

  @override
  Widget buildPage(BuildContext context) => EditStoryView(params: this);
}

class EditStoryView extends StatelessWidget {
  const EditStoryView({
    super.key,
    required this.params,
  });

  final EditStoryRoute params;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<EditStoryViewModel>(
      create: (context) => EditStoryViewModel(params: params, context: context),
      builder: (context, child) {
        final viewModel = Provider.of<EditStoryViewModel>(context);

        return PopScope(
          canPop: false,
          onPopInvokedWithResult: (didPop, result) => viewModel.onPopInvokedWithResult(didPop, result, context),
          child: SpKeyboardListener(
            onKeyEvent: (event) => viewModel.handleKeyEvent(event, context),
            child: SpStoryPreferenceTheme(
              preferences: viewModel.story?.preferences,
              child: _EditStoryContent(viewModel),
            ),
          ),
        );
      },
    );
  }
}
