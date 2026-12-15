part of 'mood_calendar_view.dart';

class _CalendarStoriesContent extends StatelessWidget {
  const _CalendarStoriesContent(this.viewModel);

  final MoodCalendarViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: SpAppBar(
        automaticallyImplyLeading: false,
        automaticallyImplyActions: false,
        // Under the calendar's own bar, which has the sheet's Close.
        sheetCloseButton: false,
        toolbarHeight: viewModel.params.hasMultipleSegments ? 12.0 : 2.0,
        bottom: viewModel.tags?.isNotEmpty == true
            ? PreferredSize(
                preferredSize: const Size.fromHeight(34.0 + 12.0),
                child: Column(
                  crossAxisAlignment: .start,
                  mainAxisAlignment: .start,
                  children: [
                    SizedBox(
                      width: .infinity,
                      child: SpScrollableChoiceChips<TagDbModel>(
                        choices: viewModel.tags ?? [],
                        storiesCount: (TagDbModel tag) =>
                            viewModel.tagSelected(tag) ? viewModel.currentFilterStoriesCount : null,
                        toLabel: (TagDbModel tag) => tag.title,
                        selected: (TagDbModel tag) => viewModel.tagSelected(tag),
                        onToggle: (TagDbModel tag) => viewModel.selectTag(tag),
                      ),
                    ),
                    const SizedBox(height: 12.0),
                  ],
                ),
              )
            : null,
      ),
      floatingActionButtonLocation: SpFabLocation.endFloat(context),
      floatingActionButton: SpFadeIn.fromBottom(
        delay: Durations.medium1,
        child: FloatingActionButton(
          heroTag: null,
          tooltip: tr("button.new_story"),
          child: const Icon(SpIcons.newStory),
          onPressed: () => viewModel.goToNewPage(context),
        ),
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          if (constraints.maxWidth > 700) {
            return buildBigScreenView(context);
          } else {
            return buildSmallScreenView(context);
          }
        },
      ),
    );
  }

  Widget buildBigScreenView(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: MediaQuery.paddingOf(context).left + 16.0,
        right: MediaQuery.paddingOf(context).right,
      ),
      child: MediaQuery(
        data: MediaQuery.of(context).copyWith(padding: MediaQuery.paddingOf(context).copyWith(left: 0, right: 0)),
        child: Row(
          crossAxisAlignment: .start,
          spacing: 0,
          children: [
            Flexible(
              child: Container(
                padding: const EdgeInsets.all(8.0),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(8.0),
                  border: Border.all(
                    color: Theme.of(context).dividerColor,
                  ),
                ),
                child: buildCalendar(context, showBottomBorder: false, scrollable: true),
              ),
            ),
            Flexible(child: buildStoryList()),
          ],
        ),
      ),
    );
  }

  Widget buildSmallScreenView(BuildContext context) {
    return NestedScrollView(
      controller: PrimaryScrollController.maybeOf(context),
      headerSliverBuilder: (context, _) {
        return [
          SliverPadding(
            padding: MediaQuery.paddingOf(context).copyWith(top: 0, bottom: 0),
            sliver: SliverToBoxAdapter(
              child: buildCalendar(context, showBottomBorder: true),
            ),
          ),
        ];
      },
      body: buildStoryList(),
    );
  }

  Widget buildStoryList() {
    // Get the number of days in the current month
    // DateTime(year, month, 0) returns the last day of the previous month
    // So DateTime(year, month + 1, 0) gives us the last day of the current month
    // For example: DateTime(2025, 1, 0) = Dec 31, 2024 (last day of Dec)
    //              DateTime(2025, 2, 0) = Jan 31, 2025 (last day of Jan)
    final daysInMonth = DateTime(viewModel.year, viewModel.month + 1, 0).day;

    return PageView.builder(
      onPageChanged: (index) {
        // Index 0 = show all (selectedDay = null), Index 1+ = specific day
        if (index == 0) {
          viewModel.onPageChanged(viewModel.year, viewModel.month, null);
        } else {
          viewModel.onPageChanged(viewModel.year, viewModel.month, index);
        }
      },
      controller: viewModel.pageController,
      itemCount: daysInMonth + 1, // +1 for "all" page
      itemBuilder: (context, index) {
        // Index 0 shows all stories for the month
        if (index == 0) {
          return SpStoryList.withQuery(
            key: ValueKey(jsonEncode(viewModel.searchFilter.toDatabaseFilter())),
            disableMultiEdit: true,
            watch: viewModel,
            filter: viewModel.searchFilter,
          );
        }

        // Index 1+ shows stories for specific day
        final day = index;
        final filter = SearchFilterObject(
          years: {viewModel.year},
          month: viewModel.month,
          day: day,
          types: {PathType.docs},
          tagIds: viewModel.selectedTagId != null ? {viewModel.selectedTagId!} : {},
          assetId: null,
        );

        return SpStoryList.withQuery(
          key: ValueKey(jsonEncode(filter.toDatabaseFilter())),
          disableMultiEdit: true,
          watch: viewModel,
          filter: SearchFilterObject(
            years: {viewModel.year},
            month: viewModel.month,
            day: day,
            types: {PathType.docs},
            tagIds: viewModel.selectedTagId != null ? {viewModel.selectedTagId!} : {},
            assetId: null,
          ),
        );
      },
    );
  }

  Widget buildCalendar(
    BuildContext context, {
    required bool showBottomBorder,
    bool scrollable = false,
  }) {
    final firstDayOfWeek = context.select(
      (DevicePreferencesProvider provider) => provider.preferences.firstDayOfWeek,
    );

    Widget child = SpCalendar(
      showBottomBorder: showBottomBorder,
      initialYear: viewModel.year,
      initialMonth: viewModel.month,
      firstDayOfWeek: firstDayOfWeek,
      onMonthChanged: viewModel.onMonthChanged,
      controller: viewModel.calendarController,
      cellBuilder: (context, date, isDisplayMonth) {
        List<String>? feelings = isDisplayMonth ? viewModel.feelingsMapByDay[date.day] : null;

        return SpCalendarDateCell(
          feelingVisibleIndexNotifier: date.day.isEven
              ? viewModel.evenFeelingVisibleIndexNotifier
              : viewModel.oddFeelingVisibleIndexNotifier,
          date: date,
          selectedYear: viewModel.year,
          selectedMonth: viewModel.month,
          selectedDay: viewModel.selectedDay,
          feelings: feelings,
          isDisplayMonth: isDisplayMonth,
          onTap: isDisplayMonth
              ? () => viewModel.selectDay(
                  viewModel.year,
                  viewModel.month,
                  viewModel.selectedDay == date.day ? null : date.day,
                )
              : null,
        );
      },
    );

    if (scrollable) {
      return SingleChildScrollView(child: child);
    } else {
      return child;
    }
  }
}
