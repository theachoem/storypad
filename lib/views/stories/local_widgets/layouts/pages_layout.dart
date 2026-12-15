part of '../story_pages_builder.dart';

class _PagesLayout extends StatefulWidget {
  const _PagesLayout({
    required this.builder,
  });

  final StoryPagesBuilder builder;

  @override
  State<_PagesLayout> createState() => _PagesLayoutState();
}

class _PagesLayoutState extends State<_PagesLayout> {
  final ValueNotifier<double> pageOffset = ValueNotifier(0.0);

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _setPageOffset();
    });

    widget.builder.pageController.addListener(_setPageOffset);
  }

  void _setPageOffset() {
    pageOffset.value = widget.builder.pageController.offset;
  }

  @override
  void dispose() {
    pageOffset.dispose();
    widget.builder.pageController.removeListener(_setPageOffset);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PageView.builder(
      controller: widget.builder.pageController,
      itemCount: widget.builder.pages.length,
      itemBuilder: (context, index) {
        return Stack(
          children: [
            SingleChildScrollView(
              clipBehavior: Clip.none,
              padding: EdgeInsets.only(top: widget.builder.padding.top),
              child: Column(
                children: [
                  if (widget.builder.headerBuilder != null)
                    // The width only, here in the scroll view: around the whole page view, the keyboard resizing
                    // it would rebuild every page on each frame of its animation.
                    LayoutBuilder(
                      builder: (context, constraints) => buildHeader(
                        pageIndex: index,
                        screenWidth: constraints.maxWidth,
                        padding: EdgeInsets.only(
                          left: widget.builder.padding.left,
                          right: widget.builder.padding.right,
                        ),
                      ),
                    ),
                  Container(
                    padding: EdgeInsets.only(
                      left: widget.builder.padding.left,
                      right: widget.builder.padding.right,
                    ),
                    constraints: const BoxConstraints(minHeight: 180),
                    child: widget.builder.buildPage(
                      widget.builder.pages[index],
                      context,
                      smallPage: false,
                    ),
                  ),
                  widget.builder._buildAddButton(),
                  widget.builder._buildBottomSafeArea(),
                ],
              ),
            ),
            buildPageNumber(index, context),
          ],
        );
      },
    );
  }

  Widget buildHeader({
    required int pageIndex,
    required double screenWidth,
    required EdgeInsetsGeometry padding,
  }) {
    return ValueListenableBuilder(
      valueListenable: pageOffset,
      child: Padding(
        padding: padding,
        child: widget.builder.headerBuilder!(widget.builder.pages[pageIndex]),
      ),
      builder: (context, offset, child) {
        SpPageViewDatas datas = SpPageViewDatas.fromOffset(
          itemIndex: pageIndex,
          controller: widget.builder.pageController,
          width: screenWidth,
        );

        return Column(
          children: [
            Transform(
              transform: Matrix4.identity()
                ..spTranslate(datas.translateX1)
                ..spTranslate(datas.translateX2),
              child: Opacity(
                opacity: datas.opacity,
                child: child!,
              ),
            ),
            Transform(
              transform: Matrix4.identity()..spTranslate(offset - pageIndex * screenWidth),
              child: Opacity(
                opacity: datas.opacity,
                child: const Padding(
                  padding: EdgeInsetsGeometry.only(top: 8.0),
                  child: Divider(height: 1, indent: 0.0, endIndent: 0.0),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget buildPageNumber(int index, BuildContext context) {
    // Its own context for the padding, so the keyboard's animation rebuilds the number, not the pages.
    return Builder(
      builder: (context) => Positioned(
        // Clear of the screen's side inset (the iPhone Duo's rail), as the pages are.
        right: widget.builder.padding.right + 16.0,
        bottom: MediaQuery.paddingOf(context).bottom + 16.0,
        child: Text.rich(
          TextSpan(
            text: "${index + 1}",
            style: TextTheme.of(context).bodySmall,
            children: [
              TextSpan(
                text: " / ${widget.builder.storyContent.richPages?.length}",
                style: TextTheme.of(
                  context,
                ).bodySmall?.copyWith(color: ColorScheme.of(context).onSurface.withValues(alpha: 0.5)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
