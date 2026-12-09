# Searchlight Highlight

[![Pub Version](https://img.shields.io/pub/v/searchlight_highlight)](https://pub.dev/packages/searchlight_highlight)
[![License: Apache 2.0](https://img.shields.io/badge/License-Apache%202.0-blue.svg)](LICENSE)
[![Repository](https://img.shields.io/badge/repository-Jason--Holt--Digital%2Fsearchlight__highlight-24292f)](https://github.com/Jason-Holt-Digital/searchlight_highlight)
[![Publisher](https://img.shields.io/badge/publisher-jasonholtdigital.com-2b7cff)](https://pub.dev/publishers/jasonholtdigital.com)

`searchlight_highlight` is a pure Dart text-highlighting package with zero
runtime dependencies. Pass it a string and a search query to get inclusive
UTF-16 `Position` offsets, `<mark>` HTML markup, and trimmed excerpts centered
on the first match.

It works standalone on plain strings or alongside
[`searchlight`](https://pub.dev/packages/searchlight) `^0.3.0`, without
Flutter, `dart:io`, or the Searchlight plugin system. Its default strategy
(`highlightStrategy.QUERY_MATCH`) mirrors `searchlight` `0.3.0`'s `Query.parse`
word splitting, phrase, hyphen, and trailing-prefix rules.

## Choosing the Right Highlighting Tool

| Need | Use | Output / Offsets |
| --- | --- | --- |
| Highlight matches returned by `Searchlight`, `DiskCollection`, or `SearchIndex` with exact stemming, diacritic folding, and stop words | `hit.matches` from [`searchlight`](https://pub.dev/packages/searchlight) | `Map<String, List<({int start, int end})>>` (`end` **exclusive**) |
| Build trimmed excerpts (`trim`), `<mark>` HTML markup, standalone string highlights, or substring/regex highlights | `Highlight` from `searchlight_highlight` | `List<Position>` (`end` **inclusive**) and `HTML` string |
| Map PDF search hits to page highlight rectangles (works with engines like `pdfrx`, `pdfrx_engine`, `syncfusion_flutter_pdf`) | `matchBoxes` from [`searchlight_pdf`](https://pub.dev/packages/searchlight_pdf) | `List<List<PageRect>>` in unrotated PDF page coordinates |

**Platform support:** All Dart platforms — mobile, desktop, CLI, server, and
web (`dart2js` / `dart2wasm`). No Flutter dependency and no `dart:io`
requirement.

**Public API:** The single entrypoint
(`package:searchlight_highlight/searchlight_highlight.dart`) exports five
symbols: `Highlight`, `HighlightOptions`, `HighlightStrategy`,
`highlightStrategy`, and `Position`.

## Installation

Requires Dart `^3.11.4`. Zero runtime dependencies.

```bash
dart pub add searchlight_highlight

# or in a Flutter project
flutter pub add searchlight_highlight
```

Import the single public entrypoint:

```dart
import 'package:searchlight_highlight/searchlight_highlight.dart';
```

## Quick Start

Highlight a string with the default `QUERY_MATCH` strategy, slice matched words
from `positions`, and generate a trimmed excerpt with `trim`:

```dart
import 'package:searchlight_highlight/searchlight_highlight.dart';

void main() {
  const text = 'The quick brown fox jumps over the lazy dog';
  final highlighted = Highlight().highlight(text, 'brown fox');

  print(highlighted.positions);
  print(highlighted.HTML);

  final words = [
    for (final p in highlighted.positions) text.substring(p.start, p.end + 1),
  ];
  print(words);

  // trim() re-highlights the trimmed excerpt on the same instance.
  print(highlighted.trim(18));
}
```

Output:

```text
[Position(start: 10, end: 14), Position(start: 16, end: 18)]
The quick <mark class="orama-highlight">brown</mark> <mark class="orama-highlight">fox</mark> jumps over the lazy dog
[brown, fox]
...he quick <mark class="orama-highlight">brown</mark> <mark class="orama-highlight">fox</mark>...
```

Three contracts to know up front:

- **`Position.end` is inclusive.** Slice Dart strings with
  `text.substring(p.start, p.end + 1)`. By contrast, `searchlight`'s
  `hit.matches` uses an exclusive `end`.
- **`Highlight` is stateful.** `highlight()` returns `this` and overwrites
  `positions` and `HTML`. When `trim()` shortens matched text, it re-highlights
  the excerpt and mutates `positions` and `HTML` in place.
- **`HTML` is not escaped.** `HTML` wraps slices of your raw input verbatim in
  `<mark class="...">...</mark>`. For untrusted text, build markup from
  `positions` and escape each slice, or sanitize `HTML` with a tag allowlist.
  Do not escape the text before highlighting: a query like `amp` would then
  match inside `&amp;`.

## Matching Strategies (`highlightStrategy`)

| Constant | String value | Matching rule |
| --- | --- | --- |
| `highlightStrategy.QUERY_MATCH` (default) | `'queryMatch'` | Mirrors `searchlight` `0.3.0` `Query` clauses: whole words, last word as prefix unless quoted, quoted and hyphenated phrases |
| `highlightStrategy.PARTIAL_MATCH` | `'partialMatch'` | Substring match for any whitespace-separated term (`RegExp`) |
| `highlightStrategy.WHOLE_WORD_MATCH` | `'wholeWordMatch'` | ASCII `\b` boundary match (`RegExp`) |
| `highlightStrategy.PARTIAL_MATCH_FULL_WORD` | `'partialMatchFullWord'` | Full non-whitespace word containing any whitespace-separated term (`RegExp`) |

### Query Match (`QUERY_MATCH`, Default)

`QUERY_MATCH` mirrors `searchlight` `0.3.0`'s `Query.parse` clauses and
`Tokenizer` word splitting:

- **Whole words by default.** `dark` highlights `dark` in
  `Shadowdark keeps the dark at bay` and leaves `Shadowdark` untouched.
- **Prefix on the last clause only, and only when it is unquoted.** `stai`
  highlights `stair`, while `tair` matches nothing. `quick fo` highlights
  `quick` and `fox`, `qui fox` highlights `fox` only, and `brown "fo"`
  highlights `brown` only.
- **Quoted phrases require adjacency and order.** Straight (`"..."`) and curly
  (`“...”`) quotes form a phrase with prefix matching disabled (an unclosed
  quote runs to the end of the query). Each matched word gets its own
  `Position` and tag: `"brown fox"` highlights `brown` and `fox` separately in
  `brown fox, brown dog` and matches nothing in `fox brown`.
- **Hyphenated words act as phrases and joined forms.** Hyphens (`-`,
  `U+2010`, `U+2011`) between Unicode letters join word runs. In a query,
  `grid-based` is a phrase of its parts and highlights `grid` and `based`
  separately in both `grid-based` and `grid based`, but not in `based grid`
  (when unquoted and last, the final part also prefix-matches, so `grid-ba`
  highlights `grid` and `based`). In text, `grid-based` also exposes the joined
  form `gridbased`, so querying `gridbased` or trailing prefix `grid`
  highlights the whole `grid-based` span including the hyphen.
- **Unicode word splitting and punctuation.** Words are runs of Unicode
  letters, combining marks, and digits (`\p{L}`, `\p{M}`, `\p{N}`).
  Punctuation splits words and is otherwise ignored (`d12+` highlights `d12`;
  `STR/DEX` highlights `STR` and `DEX`; `C++` highlights `C`). Queries with no
  words (such as `'++'`) return empty `positions` and leave text unchanged.
- **Case folding.** Lowercases by default; matches exact case when
  `caseSensitive: true`.
- **Independent clause highlighting.** Each clause highlights even when another
  clause is absent from the text (`'dark tower'` highlights `dark` in
  `'The dark keep'`), so trimmed excerpts retain the matches they still hold.
- **Range ordering.** `positions` are sorted by `start` with overlapping ranges
  merged; ranges that only touch stay separate.

Differences from `searchlight`'s `SearchHit.matches`:

- **No stemming:** `igniting` does not highlight `ignites`.
- **No diacritic folding:** `jeremie` does not highlight `Jérémie`, and
  `strasse` does not highlight `Straße`.
- **No stop-word removal:** `bag of` keeps `of` as the last unquoted prefix
  clause (highlighting `of` and `off`) instead of dropping `of` and
  prefix-matching `bag`.
- **Per-clause matching:** `Highlight` highlights any matching clause in a
  string even when other clauses do not appear, whereas `Searchlight.search`
  requires every clause in one field.
- **No `tokenizeSkipProperties`:** text always splits into words.

When you already ran `Searchlight.search`, `DiskCollection.search`, or
`SearchIndex.search` and need exact ranges reflecting stemming, diacritics, and
stop words, read `hit.matches` directly.

```dart
import 'package:searchlight_highlight/searchlight_highlight.dart';

void main() {
  final highlighter = Highlight();

  print(highlighter.highlight('Shadowdark keeps the dark at bay', 'dark').HTML);
  // Shadowdark keeps the <mark class="orama-highlight">dark</mark> at bay

  print(highlighter.highlight('Climb the stair', 'stai').HTML);
  // Climb the <mark class="orama-highlight">stair</mark>

  print(
    highlighter.highlight('grid-based and grid based maps', 'grid-based').HTML,
  );
  // <mark class="orama-highlight">grid</mark>-<mark class="orama-highlight">based</mark> and <mark class="orama-highlight">grid</mark> <mark class="orama-highlight">based</mark> maps
}
```

### Regex Strategies (`PARTIAL_MATCH`, `WHOLE_WORD_MATCH`, `PARTIAL_MATCH_FULL_WORD`)

```dart
import 'package:searchlight_highlight/searchlight_highlight.dart';

void main() {
  // Omit `const` when using highlightStrategy.* getters.
  final partial = Highlight(
    HighlightOptions(strategy: highlightStrategy.PARTIAL_MATCH),
  );
  print(partial.highlight('Shadowdark keeps the dark at bay', 'dark').HTML);
  // Shadow<mark class="orama-highlight">dark</mark> keeps the <mark class="orama-highlight">dark</mark> at bay

  final fullWord = Highlight(
    HighlightOptions(strategy: highlightStrategy.PARTIAL_MATCH_FULL_WORD),
  );
  print(
    fullWord
        .highlight('The quick brown fox jumps over the lazy dog', 'fo umps ve')
        .HTML,
  );
  // The quick brown <mark class="orama-highlight">fox</mark> <mark class="orama-highlight">jumps</mark> <mark class="orama-highlight">over</mark> the lazy dog
}
```

Contracts and caveats for the three regex strategies:

- All three escape regex metacharacters (`.*+?^${}()|[\]\\`), trim leading and
  trailing whitespace, split on `\s+`, join terms with `|`, and match with
  `RegExp(..., caseSensitive: options.caseSensitive)`. Whitespace-only queries
  return no matches. Quote characters match literally rather than as phrases.
- **`PARTIAL_MATCH`** matches any substring occurrence, including inside words
  and literal symbol sequences (`'C++'` highlights `C++`).
- **`PARTIAL_MATCH_FULL_WORD`** builds `\b[^\s]*($terms)[^\s]*\b`, expanding
  matches to the surrounding non-whitespace word. Because `\b` is ASCII-only
  (`[A-Za-z0-9_]`), the expansion stops at non-ASCII letters and symbols:
  `caf` highlights only `caf` in `café`, and `ber` only `ber` in `Über`.
- **`WHOLE_WORD_MATCH`** builds `\b$terms\b` with ASCII `\b`. Because `\b`
  wraps the joined alternation (`\ba|b|c\b`, not `\b(?:a|b|c)\b`), multi-term
  queries anchor only the first term on the left and the last term on the
  right, and non-ASCII or symbol-bounded terms do not match `\b`. Prefer
  `QUERY_MATCH` for Unicode whole-word matching across multiple terms (quote
  the last word to disable prefix matching).

## Configuration, State, and Trimming

### `HighlightOptions`

| Field | Type | Default | Notes |
| --- | --- | --- | --- |
| `caseSensitive` | `bool` | `false` | Exact case matching when `true` |
| `strategy` | `HighlightStrategy` (`String`) | `'queryMatch'` | One of the `highlightStrategy` values |
| `HTMLTag` | `String` | `'mark'` | Wrapper tag name in `HTML` (uppercase `HTML`) |
| `CSSClass` | `String` | `'orama-highlight'` | `class` attribute in `HTML` (uppercase `CSS`) |

```dart
import 'package:searchlight_highlight/searchlight_highlight.dart';

void main() {
  // Use string literals when you need a `const` HighlightOptions.
  const options = HighlightOptions(
    caseSensitive: true,
    strategy: 'queryMatch',
    HTMLTag: 'span',
    CSSClass: 'match',
  );

  final highlighted = Highlight(options).highlight(
    'Dark shadow in the dark keep',
    'Dark',
  );

  print(highlighted.HTML);
  // <span class="match">Dark</span> shadow in the dark keep
}
```

Watch for two contracts on `HighlightOptions`:

- **`const` construction:** `HighlightStrategy` is a `String` typedef (not an
  `enum`), and `highlightStrategy.*` members are getters rather than
  compile-time constants. Write
  `HighlightOptions(strategy: highlightStrategy.PARTIAL_MATCH)` without `const`,
  or pass the string literal (`const HighlightOptions(strategy: 'partialMatch')`)
  when you need a `const` expression.
- **Invalid strategy:** Passing an unrecognized `strategy` string does not
  throw when constructing `HighlightOptions` or `Highlight`, or when `text` or
  `searchTerm` is `null`, empty, or whitespace-only. Calling `highlight()` with
  non-empty `text` and non-empty `searchTerm` throws
  `StateError('Invalid highlighter strategy')`.

### Stateful `Highlight` and `Position`

- **`Highlight([HighlightOptions options = const HighlightOptions()])`:**
  Creates a reusable stateful highlighter. Before the first `highlight()` call,
  `positions` is `[]` and `HTML` is `''`.
- **`highlight(String? text, String? searchTerm)`:** Returns `this`,
  overwriting `positions` and `HTML`. `null` or empty `text` sets `positions`
  to `[]` and `HTML` to `''`. `null` or empty `searchTerm` sets `positions` to
  `[]` and `HTML` to `text` (or `''` when `text` is `null`).
- **`positions` (`List<Position>`):** UTF-16 code-unit offsets into the most
  recently highlighted string. `Position({required int start, required int end})`
  implements value equality (`==`, `hashCode`), and **`end` is inclusive**
  (`text.substring(p.start, p.end + 1)`).
- **`HTML` (`String`):** The highlighted markup string (uppercase `HTML`).
- **Instance reuse:** Reusing one `Highlight` across items overwrites previous
  results. Read or copy `positions` and `HTML` before calling `highlight()` or
  `trim()` again on the same instance.

### Trimmed Excerpts (`trim`)

`String trim(int trimLength, [bool ellipsis = true])` returns a shortened
highlighted excerpt:

- **When `positions` is non-empty:**
  - If the original text length is `<= trimLength`, returns `HTML` unchanged
    with no ellipsis and no state mutation.
  - Otherwise slices up to `trimLength` UTF-16 code units centered on
    `positions.first.start` (`start = max(firstMatch - trimLength ~/ 2, 0)`,
    `end = min(start + trimLength, text.length)`), prepends `'...'` when
    `start > 0 && ellipsis`, appends `'...'` when `end < text.length && ellipsis`,
    and calls `highlight(trimmedContent, searchTerm)` on the same instance.
  - Re-highlighting updates both `HTML` and `positions` to match the trimmed
    string (`positions` shift to include any leading `'...'`). Trimming cuts by
    character offset rather than word boundaries, so a small `trimLength` can
    split a word or phrase.
- **When `positions` is empty (no matches, or before calling `highlight()`):**
  - Returns `HTML.substring(0, min(trimLength, HTML.length))` plus `'...'`
    whenever `ellipsis` is `true` (even if `HTML.length <= trimLength`),
    without mutating `HTML` or `positions`.
- **Negative `trimLength`:** Throws `RangeError`.

### HTML Output Safety

`HTML` interpolates `text`, `HTMLTag`, and `CSSClass` directly into
`<$HTMLTag class="$CSSClass">...</$HTMLTag>` without escaping or sanitizing
HTML characters. If you pass `HTML` to a browser, WebView, or HTML widget
(works with renderers like `flutter_html`), sanitize it with a tag allowlist,
or build markup from `positions` and escape each slice. Escaping the text
before highlighting does not work: matches can land inside entities such as
`&amp;`.

## Integration Patterns

### With `searchlight`

Combine `searchlight` `0.3.0` with `searchlight_highlight` when you want
trimmed `<mark>` excerpts alongside `hit.matches`:

```dart
import 'package:searchlight/searchlight.dart';
import 'package:searchlight_highlight/searchlight_highlight.dart';

Future<void> main() async {
  final db = Searchlight.create(
    stemming: true,
    useDefaultStopWords: true,
    schema: Schema({
      'title': const TypedField(SchemaType.string),
      'content': const TypedField(SchemaType.string),
    }),
  )..insert({
      'id': 'ember-lance',
      'title': 'Ember Lance',
      'content': 'A focused lance of heat that ignites dry brush at range.',
    });

  const rawQuery = 'lance bru';
  final result = db.search(
    query: Query.parse(rawQuery),
    properties: const ['title', 'content'],
  );

  final highlighter = Highlight(
    const HighlightOptions(CSSClass: 'searchlight-highlight'),
  );

  for (final hit in result.hits) {
    final content = hit.document.getString('content');

    // Exact search-engine ranges (end is exclusive, includes stemming/diacritics):
    final ranges = hit.matches['content'] ?? const <({int start, int end})>[];
    final matchedWords = [
      for (final r in ranges) content.substring(r.start, r.end),
    ];

    // Trimmed HTML excerpt centered on the first match:
    final excerpt = highlighter.highlight(content, rawQuery).trim(30);

    print('${hit.document.getString('title')}: $matchedWords');
    print(excerpt);
  }

  await db.dispose();
}
```

Output:

```text
Ember Lance: [lance, brush]
A focused <mark class="searchlight-highlight">lance</mark> of heat that i...
```

Because `searchlight_highlight` has no dependency on `searchlight`, it works the
same way with plain strings or external search backends like SQLite FTS5.

### With Flutter (`TextSpan`)

`searchlight_highlight` ships no Flutter widgets. Convert inclusive `Position`
ranges into `InlineSpan` items with `position.end + 1`:

```dart
import 'package:flutter/widgets.dart';
import 'package:searchlight_highlight/searchlight_highlight.dart';

List<InlineSpan> buildHighlightSpans(
  String text,
  List<Position> positions, {
  TextStyle highlightStyle = const TextStyle(fontWeight: FontWeight.bold),
}) {
  if (positions.isEmpty || text.isEmpty) {
    return [TextSpan(text: text)];
  }

  final spans = <InlineSpan>[];
  var cursor = 0;

  for (final position in positions) {
    final start = position.start.clamp(cursor, text.length);
    final endExclusive = (position.end + 1).clamp(start, text.length);

    if (start > cursor) {
      spans.add(TextSpan(text: text.substring(cursor, start)));
    }
    if (endExclusive > start) {
      spans.add(
        TextSpan(
          text: text.substring(start, endExclusive),
          style: highlightStyle,
        ),
      );
      cursor = endExclusive;
    }
  }

  if (cursor < text.length) {
    spans.add(TextSpan(text: text.substring(cursor)));
  }

  return spans;
}
```

Keep source rendering separate from highlighting: `HTML` works with HTML
widgets like `flutter_html`, and Markdown bodies work with renderers like
`flutter_markdown_plus`.

### Companion Packages

- **[`searchlight`](https://pub.dev/packages/searchlight)** (`^0.3.0`): Pure
  Dart full-text search with `Query`, `Tokenizer`, in-memory `Searchlight`,
  on-disk `DiskCollection`, context-ranked `SearchIndex`, and exact
  `hit.matches` UTF-16 ranges.
- **[`searchlight_parsedoc`](https://pub.dev/packages/searchlight_parsedoc)**
  (`^0.3.0`): HTML and Markdown extraction helpers (`populate`, `parseFile`,
  `parseMarkdownString`, `parseHtmlString`) that build `Searchlight` records.
- **[`searchlight_pdf`](https://pub.dev/packages/searchlight_pdf)** (`^0.1.0`):
  PDF page text normalization (`normalizePdfPageText`), resumable disk indexing
  (`PdfBookIndexer`), page streaming (`readPdfPages`), and `matchBoxes` for
  mapping search hits to PDF page rectangles (works with engines like `pdfrx`,
  `pdfrx_engine`, `syncfusion_flutter_pdf`).

## Upgrading from 0.2.x to 0.3.0

- **Breaking:** `HighlightOptions.strategy` now defaults to
  `highlightStrategy.QUERY_MATCH` (`'queryMatch'`) instead of
  `highlightStrategy.PARTIAL_MATCH` (`'partialMatch'`).
  - `'dark'` no longer highlights inside `'Shadowdark'`.
  - `'stai'` highlights `'stair'`, while `'tair'` matches nothing.
  - Quoted phrases and hyphenated words highlight only where their words appear
    adjacent and in order.
  - Queries with only punctuation (such as `'++'`) produce no matches under
    `QUERY_MATCH`.
- To keep `0.2.x` substring highlighting, pass `PARTIAL_MATCH` explicitly:

```dart
import 'package:searchlight_highlight/searchlight_highlight.dart';

void main() {
  final highlighter = Highlight(
    HighlightOptions(strategy: highlightStrategy.PARTIAL_MATCH),
  );
  print(highlighter.highlight('Shadowdark', 'dark').HTML);
  // Shadow<mark class="orama-highlight">dark</mark>
}
```

If you also upgraded to `searchlight` `0.3.0` and rely on stemming, diacritic
folding, or stop words, consider reading `hit.matches` directly when you do not
need `trim()` or HTML output.

## Examples

Run the console example from the package root:

```bash
dart run example/searchlight_highlight_example.dart
```

[`example/`](example/README.md) also includes a Flutter validation app
(`cd example && flutter pub get && flutter run -d macos`) with two modes:

- **Standalone highlight:** inspects `TextSpan` rendering from inclusive
  `Position` ranges, `flutter_html` rendering, raw HTML (with `CSSClass`
  overridden to `'searchlight-highlight'`), and `trim(18)` across all four
  strategies and case sensitivity.
- **Parsedoc + highlight:** desktop-only folder picker that loads `.md` and
  `.html` files through `searchlight_parsedoc` into `searchlight`, searches
  with `Query.parse`, highlights matches with `searchlight_highlight`, and
  renders Markdown sources with `flutter_markdown_plus`.

## License

Apache License 2.0. See [LICENSE](LICENSE).

Searchlight Highlight is an independent pure Dart package for the Searchlight
ecosystem. It was inspired by Orama's highlight package and is not affiliated
with or endorsed by the Orama project.
