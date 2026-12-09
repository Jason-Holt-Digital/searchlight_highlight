import 'package:searchlight_highlight/searchlight_highlight.dart';
import 'package:test/test.dart';

void main() {
  const text = 'The quick brown fox jumps over the lazy dog';

  test('marks the given ranges', () {
    final result = Highlight().highlightRanges(text, const [
      (start: 16, end: 19),
      (start: 4, end: 9),
    ]);
    expect(result.positions, const [
      Position(start: 4, end: 8),
      Position(start: 16, end: 18),
    ]);
    expect(
      result.HTML,
      'The <mark class="orama-highlight">quick</mark> brown '
      '<mark class="orama-highlight">fox</mark> jumps over the lazy dog',
    );
    expect(result.positions.clear, throwsUnsupportedError);
  });

  test('merges overlapping ranges', () {
    final result = Highlight().highlightRanges(text, const [
      (start: 4, end: 9),
      (start: 6, end: 15),
    ]);
    expect(result.positions, const [Position(start: 4, end: 14)]);
  });

  test('trims around the first range and keeps the ranges in the excerpt', () {
    final highlighter = Highlight()
      ..highlightRanges(text, const [
        (start: 16, end: 19),
        (start: 40, end: 43),
      ]);
    expect(
      highlighter.trim(10),
      '...rown <mark class="orama-highlight">fox</mark> j...',
    );
    expect(highlighter.positions, const [Position(start: 8, end: 10)]);
  });

  test('marks the part of a range that a trim cuts', () {
    final highlighter = Highlight()
      ..highlightRanges(text, const [(start: 10, end: 19)]);
    expect(
      highlighter.trim(6, false),
      'ck <mark class="orama-highlight">bro</mark>',
    );
  });

  test('no ranges leave the text unmarked', () {
    expect(Highlight().highlightRanges(text, const []).HTML, text);
  });

  test('keeps touching ranges apart', () {
    final result = Highlight().highlightRanges(text, const [
      (start: 4, end: 9),
      (start: 9, end: 15),
    ]);
    expect(result.positions, const [
      Position(start: 4, end: 8),
      Position(start: 9, end: 14),
    ]);
  });

  test('skips empty ranges', () {
    final result = Highlight().highlightRanges(text, const [
      (start: 4, end: 4),
      (start: 4, end: 9),
    ]);
    expect(result.positions, const [Position(start: 4, end: 8)]);
  });

  test('refuses a range outside the text and keeps the last result', () {
    final highlighter = Highlight()
      ..highlightRanges(text, const [(start: 16, end: 19)]);
    for (final bad in const [
      (start: 8, end: 4),
      (start: -1, end: 2),
      (start: 40, end: 99),
    ]) {
      expect(
        () => highlighter.highlightRanges('short', [bad]),
        throwsRangeError,
      );
    }
    expect(highlighter.positions, const [Position(start: 16, end: 18)]);
    expect(highlighter.trim(10), contains('<mark class="orama-highlight">fox'));
  });

  test('an empty list clears the previous result', () {
    final highlighter = Highlight()
      ..highlightRanges(text, const [(start: 16, end: 19)]);
    expect(
      identical(highlighter.highlightRanges(text, const []), highlighter),
      isTrue,
    );
    expect(highlighter.positions, isEmpty);
  });

  test('trim marks the visible part of a word highlight found', () {
    final highlighter = Highlight()..highlight(text, 'brown fox');
    expect(
      highlighter.trim(6, false),
      'ck <mark class="orama-highlight">bro</mark>',
    );
  });
}
