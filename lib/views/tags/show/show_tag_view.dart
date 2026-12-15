import 'package:easy_localization/easy_localization.dart';
import 'package:storypad/widgets/sp_app_bar.dart';
import 'package:storypad/widgets/sp_fab_location.dart';
import 'package:storypad/widgets/sp_icons.dart';
import 'package:storypad/widgets/sp_multi_edit_bottom_nav_bar.dart';
import 'package:storypad/widgets/sp_tap_effect.dart';
import 'package:storypad/widgets/story_list/sp_story_list_multi_edit_wrapper.dart';
import 'package:provider/provider.dart';
import 'package:flutter/material.dart';
import 'package:storypad/core/databases/models/tag_db_model.dart';
import 'package:storypad/core/objects/search_filter_object.dart';
import 'package:storypad/widgets/base_view/base_route.dart';
import 'package:storypad/widgets/story_list/sp_story_list.dart';

import 'show_tag_view_model.dart';

part 'show_tag_content.dart';

class ShowTagRoute extends BaseRoute {
  @override
  String get routeName => 'tags/${tag.id}';

  ShowTagRoute({
    required this.tag,
    required this.storyViewOnly,
  });

  final TagDbModel tag;
  final bool storyViewOnly;

  @override
  Widget buildPage(BuildContext context) => ShowTagView(params: this);
}

class ShowTagView extends StatelessWidget {
  const ShowTagView({
    super.key,
    required this.params,
  });

  final ShowTagRoute params;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<ShowTagViewModel>(
      create: (context) => ShowTagViewModel(params: params),
      builder: (context, child) {
        return _ShowTagContent(Provider.of(context));
      },
    );
  }
}
