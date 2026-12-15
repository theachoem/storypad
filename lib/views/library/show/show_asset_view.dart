import 'package:provider/provider.dart';
import 'package:flutter/material.dart';
import 'package:storypad/core/objects/search_filter_object.dart';
import 'package:storypad/widgets/base_view/base_route.dart';
import 'package:storypad/widgets/sp_app_bar.dart';
import 'package:storypad/widgets/story_list/sp_story_list.dart';

import 'show_asset_view_model.dart';

part 'show_asset_content.dart';

class ShowAssetRoute extends BaseRoute {
  ShowAssetRoute({
    required this.assetId,
    required this.storyViewOnly,
  });

  final int assetId;
  final bool storyViewOnly;

  @override
  Widget buildPage(BuildContext context) => ShowAssetView(params: this);
}

class ShowAssetView extends StatelessWidget {
  const ShowAssetView({
    super.key,
    required this.params,
  });

  final ShowAssetRoute params;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<ShowAssetViewModel>(
      create: (context) => ShowAssetViewModel(params: params),
      builder: (context, child) {
        return _ShowAssetContent(Provider.of(context));
      },
    );
  }
}
