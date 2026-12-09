# Searchlight Highlight

[![Pub Version](https://img.shields.io/pub/v/searchlight_highlight)](https://pub.dev/packages/searchlight_highlight)
[![License: Apache 2.0](https://img.shields.io/badge/License-Apache%202.0-blue.svg)](LICENSE)
[![Repository](https://img.shields.io/badge/repository-Jason--Holt--Digital%2Fsearchlight__highlight-24292f)](https://github.com/Jason-Holt-Digital/searchlight_highlight)
[![Publisher](https://img.shields.io/badge/publisher-jasonholtdigital.com-2b7cff)](https://pub.dev/publishers/jasonholtdigital.com)

`searchlight_highlight` is a pure Dart text-highlighting package that depends on
[`searchlight`](https://pub.dev/packages/searchlight) `^0.4.0`. Pass a string
and a query to `highlight`, or pass a string and precomputed UTF-16 ranges to
`highlightRanges`, to get inclusive UTF-16 `Position` offsets, `<mark>` HTML
markup, and trimmed excerpts centered on the first match.

It works on plain strings without creating a `Searchlight` index, or alongside
`Searchlight`, `DiskCollection`, and `SearchIndex`. It does not depend on
Flutter, `dart:io`, or the Searchlight plugin system. Its default strategy
(`highlightStrategy.QUERY_MATCH`) highlights the ranges returned by
`Query.parse(searchTerm).ranges(text)` from `searchlight` `^0.4.0`.

## Choosing the Right Highlighting Tool

| Need | Use | Output / Offsets |
| --- | --- | --- |
| Read raw match offsets from `Searchlight`, `DiskCollection`, or `SearchIndex` | `hit.matches` from [`searchlight`](https://pub.dev/packages/searchlight) | `Map<String, List<({int start, int end})>>` (`end` **exclusive**) |
| Build trimmed excerpts (`trim`), `<mark>` HTML markup, inclusive `Position` offsets from `hit.matches` (`highlightRanges`), standalone query highlights (`QUERY_MATCH`), or regex highlights | `Highlight` from `searchlight_highlight` | `List<Position>` (`end` **inclusive**) and `HTML` string |
| Map PDF search hits to page highlight rectangles (works with engines such as `pdfrx`, `pdfrx_engine`, and `syncfusion_flutter_pdf`) | `matchBoxes` from [`searchlight_pdf`](https://pub.dev/packages/searchlight_pdf) | `List<List<PageRect>>` in unrotated PDF page coordinates |

**Platform support.** All Dart platforms (mobile, desktop, CLI, server, and web
with `dart2js` or `dart2wasm`). No Flutter dependency and no `dart:io`
requirement.

**Public API.** The single entrypoint
(`package:searchlight_highlight/searchlight_highlight.dart`) exports five
symbols (`Highlight`, `HighlightOptions`, `HighlightStrategy`,
`highlightStrategy`, and `Position`).

## Installation

Requires Dart `^3.14.0`. Depends on `searchlight` `^0.4.0`.

```bash
dart pub add 'searchlight_highlight@^0.4.0'

# or in a Flutter project
flutter pub add 'searchlight_highlight@^0.4.0'
```

Import the single public entrypoint:

```dart
import 'package:searchlight_highlight/searchlight_highlight.dart';
```

## Quick Start

Highlight a string with the default `QUERY_MATCH` strategy, slice matched words
from `positions`, and build a trimmed excerpt with `trim`:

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

  // trim() keeps the found ranges cut to the excerpt on the same instance.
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
  `hit.matches` and `Highlight.highlightRanges` use an exclusive `end`.
- **`Highlight` is stateful.** `highlight()` and `highlightRanges()` return
  `this` and overwrite `positions` and `HTML`. When `trim()` shortens matched
  text, it clips the stored ranges to the excerpt and mutates `positions` and
  `HTML` in place.
- **`HTML` is not escaped.** `HTML` wraps slices of raw input verbatim in
  `<mark class="...">...</mark>`. For untrusted text, build markup from
  `positions` and escape each slice, or sanitize `HTML` with a tag allowlist.
  Do not escape text before highlighting, because a query like `amp` can then
  match inside `&amp;`.

## Highlighting Precomputed Ranges (`highlightRanges`)

`Highlight.highlightRanges(String text, List<({int start, int end})> ranges)`
marks existing UTF-16 ranges in `text`, such as an entry from `SearchHit.matches`,
`DiskHit.matches`, `SearchIndexHit.matches`, or `Query.ranges`. Each range uses
an inclusive `start` and an exclusive `end`.

Ranges may be unsorted and may overlap. `highlightRanges` sorts them by `start`
and merges overlapping ranges, while keeping ranges that only touch separate.
It returns `this` and builds the same inclusive `positions`, `HTML`, and
`trim()` output as `highlight()`. Passing an empty list leaves `text` unmarked
(`positions` is `[]` and `HTML` is `text`).

Calling `trim()` after `highlightRanges()` keeps the given ranges cut to the
excerpt without searching the text again. If the excerpt edge splits a range,
the visible portion stays marked.

```dart
import 'package:searchlight/searchlight.dart';
import 'package:searchlight_highlight/searchlight_highlight.dart';

void main() {
  final db = Searchlight.create(
    tokenizer: Tokenizer(stemming: true, useDefaultStopWords: true),
    schema: Schema({
      'title': const TypedField(SchemaType.string),
      'content': const TypedField(SchemaType.string),
    }),
  )..insert({
      'id': 'ember-lance',
      'title': 'Ember Lance',
      'content': 'A focused lance of heat that ignites dry brush at range.',
    });

  final result = db.search(
    query: Query.parse('igniting bru'),
    properties: const ['title', 'content'],
  );

  final highlighter = Highlight(
    const HighlightOptions(CSSClass: 'searchlight-highlight'),
  );

  for (final hit in result.hits) {
    final content = hit.document.getString('content');
    final ranges = hit.matches['content'] ?? const <({int start, int end})>[];

    highlighter.highlightRanges(content, ranges);
    print('${hit.document.getString('title')}: ${highlighter.HTML}');
    print(highlighter.trim(29));
  }
}
```

Output:

```text
Ember Lance: A focused lance of heat that <mark class="searchlight-highlight">ignites</mark> dry <mark class="searchlight-highlight">brush</mark> at range.
... of heat that <mark class="searchlight-highlight">ignites</mark> dry <mark class="searchlight-highlight">bru</mark>...
```

Because `highlightRanges` reads the ranges returned by search directly, it works
with any `Tokenizer` configuration (such as non-English languages, disabled
stemming, custom stop words, or `tokenizeSkipProperties`) without analyzing the
text a second time. Use `Highlight.highlight` for plain strings without a
`Searchlight` index or with another search backend such as SQLite FTS5.

## Matching Strategies (`highlightStrategy`)

| Constant | String value | Matching rule |
| --- | --- | --- |
| `highlightStrategy.QUERY_MATCH` (default) | `'queryMatch'` | Highlights `Query.parse(searchTerm).ranges(text)` with `searchlight`'s default tokenizer (English stemming, diacritic folding, case folding, built-in English stop words) |
| `highlightStrategy.PARTIAL_MATCH` | `'partialMatch'` | Substring match for any whitespace-separated term (`RegExp`) |
| `highlightStrategy.WHOLE_WORD_MATCH` | `'wholeWordMatch'` | ASCII `\b` boundary match (`RegExp`) |
| `highlightStrategy.PARTIAL_MATCH_FULL_WORD` | `'partialMatchFullWord'` | Full non-whitespace word containing any whitespace-separated term (`RegExp`) |

### Query Match (`QUERY_MATCH`, Default)

`QUERY_MATCH` highlights the ranges returned by
`Query.parse(searchTerm).ranges(text)` using `Query.parse`'s default tokenizer
(`Tokenizer(stemming: true, useDefaultStopWords: true)`).

- **Whole words by default.** `dark` highlights `dark` in
  `Shadowdark keeps the dark at bay` and leaves `Shadowdark` untouched.
- **Prefix on the last unquoted clause.** `stai` highlights `stair`, while
  `tair` matches nothing. `quick fo` highlights `quick` and `fox`, `qui fox`
  highlights `fox` only, and `brown "fo"` highlights `brown` only. Trailing
  punctuation and dropped stop words keep the prefix on the last real word
  (`bag of` drops `of` and prefix-matches `bag`).
- **Stemming.** Uses English Snowball stemming. `"runs"` highlights `running` in
  `He was running late`, and `igniting` highlights `ignites` in
  `Fire ignites dry brush`.
- **Diacritic folding.** Strips combining marks and folds `ß` to `ss` before
  stemming. `resume` highlights `Résumé`, `jeremie` highlights `Jérémie`, and
  `strasse` highlights `Straße`.
- **Stop words.** Drops built-in English stop words from queries that contain
  other words (`bag of` highlights `bag` in `A bag of holding`). When a query
  contains only stop words (such as `the`), they match as whole words with no
  prefix.
- **Case folding.** Always folds case. `HighlightOptions.caseSensitive` does not
  apply to `QUERY_MATCH`.
- **Quoted phrases require adjacency and order.** Straight (`"..."`) and curly
  (`“...”`) quotes form a phrase with prefix matching disabled, and an unclosed
  quote runs to the end of the query. Dropped stop words still advance word
  position. Each matched word gets its own `Position` and tag, so `"brown fox"`
  highlights `brown` and `fox` separately in `brown fox, brown dog` and matches
  nothing in `fox brown`.
- **Hyphenated words act as phrases and joined forms.** Hyphens (`-`, `U+2010`,
  `U+2011`) between Unicode letters join word runs. In a query, `grid-based` is
  a phrase of its parts and highlights `grid` and `based` separately in both
  `grid-based` and `grid based`, while matching nothing in `based grid`. When
  unquoted and last, the final part prefix-matches, so `grid-ba` highlights
  `grid` and `based`. In text, `grid-based` also exposes the joined form
  `gridbased`, so querying `gridbased` or trailing prefix `grid` highlights the
  whole `grid-based` span including the hyphen.
- **Unicode word splitting and punctuation.** Words are runs of Unicode letters,
  combining marks, and digits (`\p{L}`, `\p{M}`, `\p{N}`). Punctuation splits
  words and is otherwise ignored (`d12+` highlights `d12`, `str/dex` highlights
  `STR` and `DEX`, and `C++` highlights `C`). Queries with no words (such as
  `'++'`) return empty `positions` and leave text unchanged.
- **Independent clause highlighting.** Each clause highlights even when another
  clause is absent from the text (`'dark tower'` highlights `dark` in
  `'The dark keep'`).
- **Range ordering.** `positions` are sorted by `start` with overlapping ranges
  merged. Ranges that only touch stay separate.

Differences from `SearchHit.matches`:

- **Per-clause matching.** `QUERY_MATCH` highlights any matching clause in a
  string even when other clauses do not appear, whereas `Searchlight.search`
  requires every clause in one field.
- **No `tokenizeSkipProperties`.** Text always splits into words.
- **Fixed default tokenizer.** `QUERY_MATCH` always uses `Query.parse`'s default
  tokenizer (`Tokenizer(stemming: true, useDefaultStopWords: true)`). A search
  index configured with a different language, stemming setting, or stop-word
  list can match differently.

When you already ran search or use a non-default tokenizer, pass
`hit.matches[field]` to `highlightRanges`.

```dart
import 'package:searchlight_highlight/searchlight_highlight.dart';

void main() {
  final highlighter = Highlight();

  print(highlighter.highlight('Shadowdark keeps the dark at bay', 'dark').HTML);
  print(highlighter.highlight('Climb the stair', 'stai').HTML);
  print(
    highlighter.highlight('grid-based and grid based maps', 'grid-based').HTML,
  );
  print(highlighter.highlight('He was running late', '"runs"').HTML);
  print(highlighter.highlight('Send your Résumé', 'resume').HTML);
  print(highlighter.highlight('A bag of holding', 'bag of').HTML);
}
```

Output:

```text
Shadowdark keeps the <mark class="orama-highlight">dark</mark> at bay
Climb the <mark class="orama-highlight">stair</mark>
<mark class="orama-highlight">grid</mark>-<mark class="orama-highlight">based</mark> and <mark class="orama-highlight">grid</mark> <mark class="orama-highlight">based</mark> maps
He was <mark class="orama-highlight">running</mark> late
Send your <mark class="orama-highlight">Résumé</mark>
A <mark class="orama-highlight">bag</mark> of holding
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

  final fullWord = Highlight(
    HighlightOptions(strategy: highlightStrategy.PARTIAL_MATCH_FULL_WORD),
  );
  print(
    fullWord
        .highlight('The quick brown fox jumps over the lazy dog', 'fo umps ve')
        .HTML,
  );
}
```

Output:

```text
Shadow<mark class="orama-highlight">dark</mark> keeps the <mark class="orama-highlight">dark</mark> at bay
The quick brown <mark class="orama-highlight">fox</mark> <mark class="orama-highlight">jumps</mark> <mark class="orama-highlight">over</mark> the lazy dog
```

Contracts and caveats for the three regex strategies:

- All three escape regex metacharacters (`.*+?^${}()|[\]\\`), trim leading and
  trailing whitespace, split on `\s+`, join terms with `|`, and match with
  `RegExp(..., caseSensitive: options.caseSensitive)`. Whitespace-only queries
  return no matches. Quote characters match literally rather than as phrases.
- **`PARTIAL_MATCH`.** Matches any substring occurrence, including inside words
  and literal symbol sequences (`'C++'` highlights `C++`).
- **`PARTIAL_MATCH_FULL_WORD`.** Builds `\b[^\s]*($terms)[^\s]*\b`, expanding
  matches to the surrounding non-whitespace word. Because `\b` is ASCII-only
  (`[A-Za-z0-9_]`), the expansion stops at non-ASCII letters and symbols. `caf`
  highlights only `caf` in `café`, and `ber` highlights only `ber` in `Über`.
- **`WHOLE_WORD_MATCH`.** Builds `\b$terms\b` with ASCII `\b`. Because `\b`
  wraps the joined alternation (`\ba|b|c\b`, not `\b(?:a|b|c)\b`), multi-term
  queries anchor only the first term on the left and the last term on the right,
  and non-ASCII or symbol-bounded terms do not match `\b`. Prefer `QUERY_MATCH`
  for Unicode whole-word matching across multiple terms (quote the last word to
  disable prefix matching).

## Configuration, State, and Trimming

### `HighlightOptions`

| Field | Type | Default | Notes |
| --- | --- | --- | --- |
| `caseSensitive` | `bool` | `false` | Exact case matching when `true`; applies only to the regex strategies, not `QUERY_MATCH` |
| `strategy` | `HighlightStrategy` (`String`) | `'queryMatch'` | One of the `highlightStrategy` values |
| `HTMLTag` | `String` | `'mark'` | Wrapper tag name in `HTML` (uppercase `HTML`) |
| `CSSClass` | `String` | `'orama-highlight'` | `class` attribute in `HTML` (uppercase `CSS`) |

```dart
import 'package:searchlight_highlight/searchlight_highlight.dart';

void main() {
  // Use string literals when you need a `const` HighlightOptions.
  const options = HighlightOptions(
    caseSensitive: true,
    strategy: 'wholeWordMatch',
    HTMLTag: 'span',
    CSSClass: 'match',
  );

  final highlighted = Highlight(options).highlight(
    'Dark shadow in the dark keep',
    'Dark',
  );

  print(highlighted.HTML);
}
```

Output:

```text
<span class="match">Dark</span> shadow in the dark keep
```

Two contracts on `HighlightOptions`:

- **`const` construction.** `HighlightStrategy` is a `String` typedef (not an
  `enum`), and `highlightStrategy.*` members are getters rather than
  compile-time constants. Write
  `HighlightOptions(strategy: highlightStrategy.PARTIAL_MATCH)` without `const`,
  or pass the string literal (`const HighlightOptions(strategy: 'partialMatch')`)
  when you need a `const` expression.
- **Invalid strategy.** Passing an unrecognized `strategy` string does not throw
  when constructing `HighlightOptions` or `Highlight`, when calling
  `highlightRanges()`, or when `text` or `searchTerm` is `null`, empty, or
  whitespace-only. Calling `highlight()` with non-empty `text` and a
  `searchTerm` containing non-whitespace characters throws
  `StateError('Invalid highlighter strategy')`.

### Stateful `Highlight` and `Position`

- **`Highlight([HighlightOptions options = const HighlightOptions()])`.**
  Creates a reusable stateful highlighter. Before the first `highlight()` or
  `highlightRanges()` call, `positions` is `[]` and `HTML` is `''`.
- **`highlight(String? text, String? searchTerm)`.** Returns `this`, overwriting
  `positions` and `HTML`. `null` or empty `text` sets `positions` to `[]` and
  `HTML` to `''`. `null` or empty `searchTerm` sets `positions` to `[]` and
  `HTML` to `text` (or `''` when `text` is `null`).
- **`highlightRanges(String text, List<({int start, int end})> ranges)`.**
  Returns `this`, overwriting `positions` and `HTML`. Accepts exclusive `end`
  offsets, sorts and merges overlapping ranges (keeping touching ranges
  separate), and stores inclusive `Position` offsets. An empty list sets
  `positions` to `[]` and `HTML` to `text`.
- **`positions` (`List<Position>`).** UTF-16 code-unit offsets into the most
  recently highlighted string. `Position({required int start, required int end})`
  implements value equality (`==`, `hashCode`), and **`end` is inclusive**
  (`text.substring(p.start, p.end + 1)`).
- **`HTML` (`String`).** The highlighted markup string (uppercase `HTML`).
- **Instance reuse.** Reusing one `Highlight` across items overwrites previous
  results. Read or copy `positions` and `HTML` before calling `highlight()`,
  `highlightRanges()`, or `trim()` again on the same instance.

### Trimmed Excerpts (`trim`)

`String trim(int trimLength, [bool ellipsis = true])` returns a shortened
highlighted excerpt.

- **When `positions` is non-empty:**
  - If the original text length is `<= trimLength`, `trim()` returns `HTML`
    unchanged with no ellipsis and no state mutation.
  - Otherwise it slices up to `trimLength` UTF-16 code units centered on
    `positions.first.start` (`start = max(firstMatch - trimLength ~/ 2, 0)`,
    `end = min(start + trimLength, text.length)`), prepends `'...'` when
    `start > 0 && ellipsis`, and appends `'...'` when
    `end < text.length && ellipsis`.
  - It keeps the ranges already found (from `highlight()` or
    `highlightRanges()`), cut to `[start, end]` and shifted for any leading
    `'...'`, instead of searching the excerpt again. A match cut at the
    excerpt's edge stays marked as far as it shows.
  - It updates `HTML` and `positions` on the same instance (`positions` shift to
    include any leading `'...'`). Trimming cuts by UTF-16 character offset
    rather than word boundaries.
- **When `positions` is empty (no matches, or before calling `highlight()` or `highlightRanges()`):**
  - Returns `HTML.substring(0, min(trimLength, HTML.length))` plus `'...'`
    whenever `ellipsis` is `true` (even if `HTML.length <= trimLength`),
    without mutating `HTML` or `positions`.
- **Negative `trimLength`.** Throws `RangeError`.

### HTML Output Safety

`HTML` interpolates `text`, `HTMLTag`, and `CSSClass` directly into
`<$HTMLTag class="$CSSClass">...</$HTMLTag>` without escaping or sanitizing HTML
characters. Before passing `HTML` to a browser, WebView, or HTML widget (such as
`flutter_html`), sanitize it with a tag allowlist, or build markup from
`positions` and escape each slice. Do not escape text before highlighting,
because matches can land inside entities such as `&amp;`.

## Flutter Integration (`TextSpan`)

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

Keep source rendering separate from highlighting. `HTML` works with HTML widgets
such as `flutter_html`, and Markdown bodies work with renderers such as
`flutter_markdown_plus`.

## Companion Packages

- **[`searchlight`](https://pub.dev/packages/searchlight)** (`^0.4.0`). Pure
  Dart full-text search with `Query`, `Tokenizer`, in-memory `Searchlight`,
  on-disk `DiskCollection`, multi-source `SearchIndex`, and exact `hit.matches`
  UTF-16 ranges.
- **[`searchlight_parsedoc`](https://pub.dev/packages/searchlight_parsedoc)**
  (`^0.4.0`). HTML and Markdown extraction helpers (`populate`, `parseFile`,
  `parseMarkdownString`, `parseHtmlString`) that build `Searchlight` records.
- **[`searchlight_pdf`](https://pub.dev/packages/searchlight_pdf)** (`^0.2.0`).
  Provides `PdfPageIndex` and `matchBoxes` for mapping search hits to PDF page
  rectangles (works with engines such as `pdfrx`, `pdfrx_engine`, and
  `syncfusion_flutter_pdf`).

## Upgrading from 0.3.x to 0.4.0

- **Breaking (`searchlight` dependency and `QUERY_MATCH`).**
  `searchlight_highlight` now depends on `searchlight` `^0.4.0`. `QUERY_MATCH`
  highlights `Query.parse(searchTerm).ranges(text)`, so it marks what search
  matches with the default tokenizer, including stemmed words (`"runs"` marks
  `running`), diacritic-folded words (`resume` marks `Résumé`), and stop words
  dropped from a query with other words (`bag of` drops `of` and prefix-matches
  `bag`).
- **Breaking (`caseSensitive` on `QUERY_MATCH`).** `QUERY_MATCH` always folds
  case. `HighlightOptions.caseSensitive` applies only to `PARTIAL_MATCH`,
  `WHOLE_WORD_MATCH`, and `PARTIAL_MATCH_FULL_WORD`. Pass a regex strategy when
  you need case-sensitive matching:

```dart
import 'package:searchlight_highlight/searchlight_highlight.dart';

void main() {
  final highlighter = Highlight(
    HighlightOptions(
      caseSensitive: true,
      strategy: highlightStrategy.WHOLE_WORD_MATCH,
    ),
  );
  print(highlighter.highlight('Dark shadow in the dark keep', 'Dark').HTML);
}
```

Output:

```text
<mark class="orama-highlight">Dark</mark> shadow in the dark keep
```

- **`trim()` keeps existing ranges.** `trim()` cuts the already-found ranges to
  the excerpt instead of searching the excerpt again. A match cut at the
  excerpt's edge stays marked as far as it shows.
- **`highlightRanges(text, ranges)`.** Pass exclusive-end UTF-16 ranges, such
  as a `searchlight` `SearchHit.matches` entry, directly to `highlightRanges` to
  build the same `positions`, `HTML`, and `trim()` output as `highlight()`.

## Examples

Run the console example from the package root:

```bash
dart run example/searchlight_highlight_example.dart
```

[`example/`](example/README.md) also includes a Flutter validation app
(`cd example && flutter pub get && flutter run -d macos`) with two modes:

- **Standalone highlight.** Inspects `TextSpan` rendering from inclusive
  `Position` ranges, `flutter_html` rendering, raw HTML (with `CSSClass`
  overridden to `'searchlight-highlight'`), and `trim(18)` across all four
  strategies and the case-sensitivity toggle.
- **Parsedoc + highlight.** Desktop-only folder picker that loads `.md` and
  `.html` files through `searchlight_parsedoc` into `searchlight`, searches with
  `Query.parse`, highlights matches with `searchlight_highlight`, and renders
  Markdown sources with `flutter_markdown_plus`.

## License

Apache License 2.0. See [LICENSE](LICENSE).

Searchlight Highlight is an independent pure Dart package for the Searchlight
ecosystem. It was inspired by Orama's highlight package and is not affiliated
with or endorsed by the Orama project.
