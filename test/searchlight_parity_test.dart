import 'package:searchlight/searchlight.dart';
import 'package:searchlight_highlight/searchlight_highlight.dart';
import 'package:test/test.dart';

const _texts = [
  'Shadowdark keeps the dark at bay',
  'Climb the stair to the tower',
  'The quick brown fox jumps over the lazy dog',
  'A brown dog and a red fox',
  'Grid-based maps use a grid based layout',
  'Roll a d12+1 for STR/DEX checks',
  'Qui is quiet like a fox',
  'A brown fo and a brown fox',
  'He kept running',
  'Send your Résumé',
  'A bag of holding',
];

const _queries = [
  'dark',
  'shadowdark',
  'stai',
  'tair',
  'quick fo',
  'qui fox',
  '"brown fox"',
  'brown "fo"',
  'brown fox',
  'grid-based',
  'gridbased',
  'grid',
  'Shadow',
  '"qui',
  'd12+',
  'str/dex',
  'the',
  '"runs"',
  'resume',
  'bag of',
];

void main() {
  // Query.parse reads the query with this tokenizer by default.
  final db = Searchlight.create(
    tokenizer: Tokenizer(stemming: true, useDefaultStopWords: true),
    schema: Schema({'content': const TypedField(SchemaType.string)}),
  );
  for (final (i, text) in _texts.indexed) {
    db.insert({'id': '$i', 'content': text});
  }

  for (final query in _queries) {
    test('highlights what searchlight search matches for "$query"', () {
      final result = db.search(query: Query.parse(query), limit: _texts.length);
      final hits = {for (final hit in result.hits) hit.id: hit};
      for (final (i, text) in _texts.indexed) {
        final positions = Highlight().highlight(text, query).positions;
        final hit = hits['$i'];
        if (hit == null) {
          // Highlight marks each word on its own, so a multi-word query can
          // highlight in text that search rejects as a whole.
          if (Query.parse(query).clauses.length == 1) {
            expect(positions, isEmpty, reason: text);
          }
          continue;
        }
        final ranges = hit.matches['content']!;
        expect(positions, [
          for (final r in ranges) Position(start: r.start, end: r.end - 1),
        ], reason: text);
        expect(
          Highlight().highlightRanges(text, ranges).HTML,
          Highlight().highlight(text, query).HTML,
          reason: text,
        );
      }
    });
  }
}
