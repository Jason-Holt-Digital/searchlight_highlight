import 'package:searchlight_highlight/searchlight_highlight.dart';
import 'package:test/test.dart';

List<String> highlighted(String text, String query) {
  final result = Highlight().highlight(text, query);
  return [for (final p in result.positions) text.substring(p.start, p.end + 1)];
}

void main() {
  test('is the default strategy', () {
    expect(const HighlightOptions().strategy, highlightStrategy.QUERY_MATCH);
    expect(highlightStrategy.QUERY_MATCH, 'queryMatch');
  });

  test('matches whole words, not substrings', () {
    expect(highlighted('Shadowdark keeps the dark at bay', 'dark'), ['dark']);
    expect(highlighted('Shadowdark rules', 'dark'), isEmpty);
    expect(highlighted('Shadowdark rules', 'shadowdark'), ['Shadowdark']);
  });

  test('matches the last word as a prefix', () {
    expect(highlighted('Climb the stair', 'stai'), ['stair']);
    expect(highlighted('Climb the stair', 'tair'), isEmpty);
  });

  test('matches only the last unquoted word as a prefix', () {
    const text = 'The quick brown fox jumps over the lazy dog';
    expect(highlighted(text, 'quick fo'), ['quick', 'fox']);
    expect(highlighted(text, 'qui fox'), ['fox']);
    expect(highlighted(text, 'brown "fo"'), ['brown']);
  });

  test('matches quoted words only together and in order', () {
    expect(highlighted('brown fox, brown dog', '"brown fox"'), [
      'brown',
      'fox',
    ]);
    expect(highlighted('fox brown', '"brown fox"'), isEmpty);
  });

  test('matches a hyphenated word as a phrase of its parts', () {
    expect(highlighted('grid-based maps', 'grid-based'), ['grid', 'based']);
    expect(highlighted('grid-based maps', 'gridbased'), ['grid-based']);
    expect(highlighted('a grid based map', 'grid-based'), ['grid', 'based']);
    expect(highlighted('based grid', 'grid-based'), isEmpty);
  });

  test('splits words on punctuation', () {
    expect(highlighted('Roll a d12+1', 'd12+'), ['d12']);
    expect(highlighted('STR/DEX', 'str/dex'), ['STR', 'DEX']);
  });

  test('folds case, and caseSensitive does not apply', () {
    expect(highlighted('Dark Shadow', 'dark'), ['Dark']);
    final sensitive = Highlight(
      const HighlightOptions(caseSensitive: true),
    ).highlight('Dark Shadow', 'dark');
    expect(sensitive.positions, const [Position(start: 0, end: 3)]);
  });

  test('marks stemmed words', () {
    expect(highlighted('He was running late', '"runs"'), ['running']);
    expect(highlighted('Fire ignites dry brush', 'igniting'), ['ignites']);
  });

  test('folds diacritics', () {
    expect(highlighted('Send your Résumé', 'resume'), ['Résumé']);
  });

  test('drops stop words from a query with other words', () {
    expect(highlighted('A bag of holding', 'bag of'), ['bag']);
  });
  test('highlights each matching word even when another word is missing', () {
    expect(highlighted('The dark keep', 'dark tower'), ['dark']);
  });

  test('returns the text unchanged for a query with no words', () {
    final result = Highlight().highlight('C++ rules', '++');
    expect(result.positions, isEmpty);
    expect(result.HTML, 'C++ rules');
  });
}
