import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_test/flutter_test.dart';
import 'package:storypad_editor/storypad_editor.dart';
import 'package:storypad_editor/testing.dart';
import 'package:super_editor/super_editor.dart';

import '../../support/controller_helpers.dart';

/// Placeholder, checkbox and color hooks on RawEditor.
void main() {
  testWidgets('the placeholder shows while the document is empty', (tester) async {
    final controller = controllerFor('');
    await StoryEditorTester.pump(
      tester,
      controller,
      editor: RawEditor(controller: controller, placeholder: 'Write…'),
    );
    expect(find.text('Write…', findRichText: true), findsOneWidget);

    placeCaret(controller, 0, 0);
    controller.editor.execute([
      InsertTextRequest(documentPosition: controller.selection.value!.extent, textToInsert: 'Hi', attributions: {}),
    ]);
    await tester.pumpAndSettle();
    expect(find.text('Write…', findRichText: true), findsNothing);
  });

  testWidgets('an empty heading line shows its level\'s placeholder, anywhere and only while editing', (tester) async {
    final controller = controllerFor('Intro\n\n## Sub');
    final editor = RawEditor(controller: controller, headingPlaceholder: (level) => 'Heading $level');
    await StoryEditorTester.pump(tester, controller, editor: editor);
    expect(find.text('Heading 2', findRichText: true), findsNothing);

    selectText(controller, 1, 0, 1, 3);
    controller.editor.execute([DeleteContentRequest(documentRange: controller.selection.value!)]);
    await tester.pumpAndSettle();
    expect(find.text('Heading 2', findRichText: true), findsOneWidget);

    final reader = controllerFor('Intro\n\n## Sub', readOnly: true);
    selectText(reader, 1, 0, 1, 3);
    reader.editor.execute([DeleteContentRequest(documentRange: reader.selection.value!)]);
    await StoryEditorTester.pump(
      tester,
      reader,
      editor: RawEditor(controller: reader, headingPlaceholder: (level) => 'Heading $level'),
    );
    expect(find.text('Heading 2', findRichText: true), findsNothing);
  });

  testWidgets('an empty heading on the first line (the title) shows the title placeholder instead', (tester) async {
    final controller = controllerFor('## Sub\n\nbody');
    await StoryEditorTester.pump(
      tester,
      controller,
      editor: RawEditor(
        controller: controller,
        headingPlaceholder: (level) => 'Heading $level',
        titlePlaceholder: 'Title',
      ),
    );

    selectText(controller, 0, 0, 0, 3);
    controller.editor.execute([DeleteContentRequest(documentRange: controller.selection.value!)]);
    await tester.pumpAndSettle();
    expect(find.text('Title', findRichText: true), findsOneWidget);
    expect(find.text('Heading 2', findRichText: true), findsNothing);
  });

  testWidgets('an empty heading follows its alignment: the hint and the caret move before any text is typed', (
    tester,
  ) async {
    final controller = controllerFor('## Sub\n\nbody');
    await StoryEditorTester.pump(
      tester,
      controller,
      editor: RawEditor(controller: controller, titlePlaceholder: 'Title'),
    );

    selectText(controller, 0, 0, 0, 3);
    controller.editor.execute([DeleteContentRequest(documentRange: controller.selection.value!)]);
    await tester.pumpAndSettle();
    final hint = find.text('Title', findRichText: true);
    final emptyLine = find.byWidgetPredicate((widget) => widget is TextComponent && widget.text.toPlainText().isEmpty);

    controller.actions.setAlignment(TextAlign.center);
    await tester.pumpAndSettle();

    final line = tester.getRect(emptyLine);
    final hintParagraph = tester.renderObject<RenderParagraph>(hint);
    final hintText = hintParagraph.getBoxesForSelection(TextSelection(baseOffset: 0, extentOffset: 'Title'.length));
    final hintCenter = tester.getTopLeft(hint).dx + (hintText.first.left + hintText.last.right) / 2;
    expect(hintCenter, moreOrLessEquals(line.center.dx, epsilon: 1));

    final caret = tester.state<TextComponentState>(emptyLine).getOffsetForPosition(const TextNodePosition(offset: 0));
    expect(caret.dx, moreOrLessEquals(line.width / 2, epsilon: 1));
  });

  for (final readOnly in [false, true]) {
    testWidgets('a one-line page follows its alignment${readOnly ? ' (read-only)' : ''}', (tester) async {
      // The page placeholder's builder must leave a lone line with text to the usual components.
      final controller = controllerFor('<div style="text-align:center">\n\nonly line\n\n</div>', readOnly: readOnly);
      await StoryEditorTester.pump(
        tester,
        controller,
        editor: RawEditor(controller: controller, placeholder: 'Body...'),
      );

      final line = find.byWidgetPredicate((widget) => widget is TextComponent);
      expect(tester.widget<TextComponent>(line).textAlign, TextAlign.center);
      final caret = tester.state<TextComponentState>(line).getOffsetForPosition(const TextNodePosition(offset: 0));
      expect(caret.dx, greaterThan(tester.getSize(line).width / 4), reason: 'the text starts off-center to the left');
    });
  }

  testWidgets('an empty page follows its alignment: the placeholder and the caret move', (tester) async {
    final controller = controllerFor('');
    await StoryEditorTester.pump(
      tester,
      controller,
      editor: RawEditor(controller: controller, placeholder: 'Body...'),
    );

    placeCaret(controller, 0, 0);
    controller.actions.setAlignment(TextAlign.right);
    await tester.pumpAndSettle();

    final emptyLine = find.byWidgetPredicate((widget) => widget is TextComponent);
    final line = tester.getRect(emptyLine);
    final hint = find.text('Body...', findRichText: true);
    final hintText = tester
        .renderObject<RenderParagraph>(hint)
        .getBoxesForSelection(TextSelection(baseOffset: 0, extentOffset: 'Body...'.length));
    expect(tester.getTopLeft(hint).dx + hintText.last.right, moreOrLessEquals(line.right, epsilon: 1));

    final caret = tester.state<TextComponentState>(emptyLine).getOffsetForPosition(const TextNodePosition(offset: 0));
    expect(caret.dx, moreOrLessEquals(line.width, epsilon: 2));
  });

  testWidgets('headings line up with paragraphs: no default side padding on any block type', (tester) async {
    final controller = controllerFor('# Title\n\n### Sub\n\nbody\n\n```\ncode\n```');
    // An app setting paragraphs' side padding but not headings' (as StoryPad does) must still get aligned blocks.
    await StoryEditorTester.pump(
      tester,
      controller,
      editor: RawEditor(
        controller: controller,
        spacing: const StoryEditorSpacing(page: EdgeInsets.all(16)),
        styleRules: [
          StyleRule(
            const BlockSelector('paragraph'),
            (document, node) => {Styles.padding: const CascadingPadding.symmetric(vertical: 3, horizontal: 0)},
          ),
        ],
      ),
    );

    double leftOf(String text) => tester
        .getTopLeft(find.byWidgetPredicate((widget) => widget is TextComponent && widget.text.toPlainText() == text))
        .dx;

    final body = leftOf('body');
    expect(leftOf('Title'), body);
    expect(leftOf('Sub'), body);
    expect(leftOf('code'), greaterThanOrEqualTo(body), reason: 'code sits inside its frame, never outside the page');
    expect(leftOf('code') - body, lessThan(24));
  });

  testWidgets('desktop: the drag handle fits inside the editor, even with a narrow left padding', (tester) async {
    final controller = controllerFor('first\n\nsecond');
    await StoryEditorTester.pump(
      tester,
      controller,
      editor: RawEditor(
        controller: controller,
        spacing: const StoryEditorSpacing(page: EdgeInsets.only(left: 12, top: 4)),
      ),
      // Narrower than the default 640 text column, as a story page is: no centering slack on the left.
      size: const Size(400, 800),
    );

    final gesture = await tester.createGesture(kind: PointerDeviceKind.mouse);
    addTearDown(gesture.removePointer);
    await gesture.addPointer(location: Offset.zero);
    final first = find.byWidgetPredicate((widget) => widget is TextComponent && widget.text.toPlainText() == 'first');
    await gesture.moveTo(tester.getCenter(first));
    await tester.pumpAndSettle();

    final handle = tester.getRect(find.byIcon(Icons.drag_indicator));
    final editor = tester.getRect(find.byType(RawEditor));
    expect(handle.left, greaterThanOrEqualTo(editor.left));
    expect(handle.right, lessThanOrEqualTo(tester.getTopLeft(first).dx));
  }, variant: TargetPlatformVariant.only(TargetPlatform.macOS));

  testWidgets('text spans the editor inside its padding: no maximum width, no centering', (tester) async {
    final controller = controllerFor('body');
    await StoryEditorTester.pump(
      tester,
      controller,
      editor: RawEditor(
        controller: controller,
        spacing: const StoryEditorSpacing(page: EdgeInsets.symmetric(horizontal: 10)),
      ),
      size: const Size(1200, 800),
    );

    final text = tester.getRect(
      find.byWidgetPredicate((widget) => widget is TextComponent && widget.text.toPlainText() == 'body'),
    );
    expect(text.left, 10);
    expect(text.right, 1190);
  });

  for (final readOnly in [false, true]) {
    testWidgets('checkboxes can be turned off${readOnly ? ' (read-only)' : ''}', (tester) async {
      final controller = controllerFor('- [ ] task', readOnly: readOnly);
      await StoryEditorTester.pump(
        tester,
        controller,
        editor: RawEditor(controller: controller, checkboxesEnabled: false),
      );

      await tester.tap(find.byType(Checkbox));
      await tester.pumpAndSettle();
      expect(controller.toMarkdown(), '- [ ] task');
    });
  }

  testWidgets('checkboxes toggle by default, also while read-only', (tester) async {
    final controller = controllerFor('- [ ] task', readOnly: true);
    await StoryEditorTester.pump(tester, controller);

    await tester.tap(find.byType(Checkbox));
    await tester.pumpAndSettle();
    expect(controller.toMarkdown(), '- [x] task');
  });

  testWidgets('selection color: given, else the theme\'s', (tester) async {
    final controller = controllerFor('Hello');
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(textSelectionTheme: const TextSelectionThemeData(selectionColor: Color(0x5500FF00))),
        home: Scaffold(body: RawEditor(controller: controller)),
      ),
    );
    expect(
      tester.widget<SuperEditor>(find.byType(SuperEditor)).selectionStyles.selectionColor,
      const Color(0x5500FF00),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: RawEditor(controller: controller, selectionColor: const Color(0x55FF0000)),
        ),
      ),
    );
    expect(
      tester.widget<SuperEditor>(find.byType(SuperEditor)).selectionStyles.selectionColor,
      const Color(0x55FF0000),
    );
  });

  testWidgets('caret color: given, else the theme\'s cursor color', (tester) async {
    final controller = controllerFor('Hello');
    Color caretColor() => tester
        .widget<SuperEditor>(find.byType(SuperEditor))
        .documentOverlayBuilders
        .whereType<DefaultCaretOverlayBuilder>()
        .single
        .caretStyle
        .color;

    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(textSelectionTheme: const TextSelectionThemeData(cursorColor: Color(0xFF00FF00))),
        home: Scaffold(body: RawEditor(controller: controller)),
      ),
    );
    expect(caretColor(), const Color(0xFF00FF00));

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: RawEditor(controller: controller, caretColor: const Color(0xFFFF0000)),
        ),
      ),
    );
    expect(caretColor(), const Color(0xFFFF0000));
  });
}
