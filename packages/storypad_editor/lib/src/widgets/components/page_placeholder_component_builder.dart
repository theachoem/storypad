import 'package:flutter/material.dart';
import 'package:super_editor/super_editor.dart';

import 'hint_line_component.dart';

/// An empty page -- one empty plain line -- shows [hint] in [hintStyle], placed by the line's alignment and indent (see
/// [HintLineComponent]). Shown while read-only too.
///
/// Not super_editor's [HintComponentBuilder]: it took over a page's only line whether or not it had text, and never
/// aligned it, so a one-line page ignored its alignment (even in the read view) until a second line was added.
class PagePlaceholderComponentBuilder extends ParagraphComponentBuilder {
  const PagePlaceholderComponentBuilder({required this.hint, required this.hintStyle});

  final String hint;
  final TextStyle Function(BuildContext context) hintStyle;

  @override
  SingleColumnLayoutComponentViewModel? createViewModel(Document document, DocumentNode node) {
    if (document.length != 1 || node is! ParagraphNode || node.text.isNotEmpty) return null;
    final blockType = node.getMetadataValue(NodeMetadata.blockType);
    if (blockType != null && blockType != paragraphAttribution) return null;
    return HintComponentViewModel.fromParagraphViewModel(
      super.createViewModel(document, node)! as ParagraphComponentViewModel,
      hintText: hint,
    );
  }

  @override
  Widget? createComponent(
    SingleColumnDocumentComponentContext componentContext,
    SingleColumnLayoutComponentViewModel componentViewModel,
  ) {
    if (componentViewModel is! HintComponentViewModel) return null;
    // The line's own style with the placeholder's on top, as super_editor's [TextWithHintComponent] builds it.
    final contentStyle = componentViewModel.textStyleBuilder({?componentViewModel.blockType});
    return HintLineComponent(
      key: componentContext.componentKey,
      viewModel: componentViewModel,
      hintStyle: contentStyle.merge(hintStyle(componentContext.context)),
    );
  }
}
