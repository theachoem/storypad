part of 'templates_view.dart';

class _TemplatesContent extends StatelessWidget {
  const _TemplatesContent(this.viewModel);

  final TemplatesViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    if (viewModel.params.viewingArchives) {
      return Scaffold(
        appBar: SpAppBar(
          title: Text(tr('general.path_type.archives')),
        ),
        body: TemplatesTab(params: viewModel.params),
      );
    }

    if (viewModel.params.onlyMyTemplates) {
      return TemplatesTab(params: viewModel.params);
    }

    return DefaultTabController(
      length: 2,
      initialIndex: viewModel.initialTabIndex,
      child: Builder(
        builder: (context) {
          return Scaffold(
            appBar: buildAppBar(context),
            body: buildBody(context),
          );
        },
      ),
    );
  }

  SpAppBar buildAppBar(BuildContext context) {
    return SpAppBar(
      title: Text(
        viewModel.params.pickMode ? tr("button.choose_template") : tr("paywall_features.templates.title"),
      ),
      bottom: TabBar(
        onTap: (index) {
          if (index == 0 && !context.read<InAppPurchaseProvider>().isProUser) {
            DefaultTabController.of(context).animateTo(1);
            const PaywallRoute(initialFocus: .templates).push(context);
            return;
          }

          viewModel.setCurrentIndex(index);
        },
        tabs: [
          Tab(
            child: Consumer<InAppPurchaseProvider>(
              builder: (context, iapProvider, child) {
                return Text.rich(
                  TextSpan(
                    text: "${tr('general.my_templates')} ",
                    children: [
                      if (!iapProvider.isProUser)
                        const WidgetSpan(
                          alignment: PlaceholderAlignment.middle,
                          child: Icon(
                            SpIcons.lock,
                            size: 16.0,
                          ),
                        ),
                    ],
                  ),
                );
              },
            ),
          ),
          Tab(text: tr('general.gallery')),
        ],
      ),
    );
  }

  Widget buildBody(BuildContext context) {
    return TabBarView(
      physics: context.read<InAppPurchaseProvider>().isProUser ? null : const NeverScrollableScrollPhysics(),
      children: [
        TemplatesTab(params: viewModel.params),
        GalleryTab(params: viewModel.params),
      ],
    );
  }
}
