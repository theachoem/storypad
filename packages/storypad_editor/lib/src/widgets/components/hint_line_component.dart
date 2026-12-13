import 'package:flutter/material.dart';
import 'package:super_editor/super_editor.dart';

import 'compact_indent.dart';

/// An empty line showing a hint (an empty heading's, an empty page's), laid out like a paragraph: the full line wide, so
/// the line's alignment places the hint and the caret, and indented like one.
///
/// Not super_editor's [TextWithHintComponent]: it leaves the text as narrow as its content and never aligns the hint,
/// so centering or right-aligning an empty title showed nothing until it had text.
class HintLineComponent extends StatefulWidget {
  const HintLineComponent({super.key, required this.viewModel, required this.hintStyle});

  final HintComponentViewModel viewModel;
  final TextStyle hintStyle;

  @override
  State<HintLineComponent> createState() => _HintLineComponentState();
}

class _HintLineComponentState extends State<HintLineComponent>
    with ProxyDocumentComponent<HintLineComponent>, ProxyTextComposable {
  final _textKey = GlobalKey<TextComponentState>();

  @override
  GlobalKey get childDocumentComponentKey => _textKey;

  @override
  TextComposable get childTextComposable => _textKey.currentState!;

  @override
  Widget build(BuildContext context) {
    final viewModel = widget.viewModel;
    return Directionality(
      textDirection: viewModel.textDirection,
      child: Row(
        crossAxisAlignment: .start,
        children: [
          SizedBox(width: CompactIndent.indentStepWidth * viewModel.indent),
          Expanded(
            child: Stack(
              // The line's full width to both: alignment places the hint and the caret within it.
              fit: .passthrough,
              children: [
                if (viewModel.text.isEmpty)
                  IgnorePointer(
                    child: Text(
                      viewModel.hintText,
                      style: widget.hintStyle,
                      textAlign: viewModel.textAlignment,
                      overflow: .ellipsis,
                    ),
                  ),
                TextComponent(
                  key: _textKey,
                  text: viewModel.text,
                  inlineWidgetBuilders: viewModel.inlineWidgetBuilders,
                  textAlign: viewModel.textAlignment,
                  textDirection: viewModel.textDirection,
                  maxLines: viewModel.maxLines,
                  overflow: viewModel.overflow,
                  textStyleBuilder: viewModel.textStyleBuilder,
                  metadata: {'blockType': ?viewModel.blockType},
                  textSelection: viewModel.selection,
                  selectionColor: viewModel.selectionColor,
                  highlightWhenEmpty: viewModel.highlightWhenEmpty,
                  underlines: viewModel.createUnderlines(),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

}
