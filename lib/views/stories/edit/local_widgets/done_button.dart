part of '../edit_story_view.dart';

class _DoneButton extends StatelessWidget {
  const _DoneButton({
    required this.viewModel,
  });

  final EditStoryViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder(
      valueListenable: viewModel.lastSavedAtNotifier,
      builder: (_, lastSavedAt, child) {
        bool disabled = lastSavedAt == null;
        return Visibility(
          visible:
              (viewModel.flowType == EditingFlowType.create && lastSavedAt != null) ||
              (viewModel.flowType == EditingFlowType.update),
          child: SpFadeIn.bound(
            child: SpRailControls.isInRail(context)
                ? _buildCompactButton(context, disabled: disabled)
                : _buildButton(context, disabled: disabled),
          ),
        );
      },
    );
  }

  Widget _buildIcon({required bool disabled}) {
    return SpAnimatedIcons(
      firstChild: const Icon(SpIcons.save),
      secondChild: const Icon(SpIcons.check),
      showFirst: disabled,
    );
  }

  Widget _buildButton(BuildContext context, {required bool disabled}) {
    return FilledButton.tonalIcon(
      icon: _buildIcon(disabled: disabled),
      label: Text(tr("button.done")),
      // use root context for done, it use for pop.
      // context in this builder will be disposed when readOnly.
      onPressed: disabled ? null : () => viewModel.done(context),
    );
  }

  /// Icon only, for the narrow side rail (iPhone Duo), like iOS's own checkmark Done.
  Widget _buildCompactButton(BuildContext context, {required bool disabled}) {
    return IconButton.filledTonal(
      tooltip: tr("button.done"),
      icon: _buildIcon(disabled: disabled),
      onPressed: disabled ? null : () => viewModel.done(context),
    );
  }
}
