// flutter_markdown_plus and flutter_html still read their theme and
// localizations from package:flutter/material.dart.
// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart' as legacy;
import 'package:flutter_test/flutter_test.dart';
import 'package:searchlight_highlight_example/main.dart';

void main() {
  testWidgets('legacy Material widgets find their localizations', (
    tester,
  ) async {
    await tester.pumpWidget(const HighlightValidationApp());

    final context = tester.element(find.byType(HighlightValidationScreen));
    expect(legacy.MaterialLocalizations.of(context), isNotNull);
  });
}
