# Changelog

All notable changes to this project will be documented in this file.

## [Unreleased]

## [0.4.1] - 2026-12-09

### Changed

- Requires Dart `^3.14.0` (was `^3.11.4`).
- Every public API element has a doc comment, and the
  `public_member_api_docs` lint keeps it that way.
- The example app imports `package:material_ui` instead of the deprecated
  `package:flutter/material.dart`.

### Fixed

- `WHOLE_WORD_MATCH` anchors every term at both word boundaries. Before, with
  several terms only the first was anchored on the left and only the last on
  the right, so `'fox the'` marked `fox` in `foxes` and `the` in
  `breathe`.
- `trim` adds no `...` to text without matches when nothing was cut.

## [0.4.0] - 2026-12-09

### Added

- `Highlight.highlightRanges(text, ranges)` marks given ranges, such as a
  `searchlight` `SearchHit.matches` entry (`end` exclusive), and builds the
  same `positions`, `HTML` and `trim` output as `highlight`.

### Changed

- **Breaking:** `searchlight_highlight` depends on `searchlight` `^0.4.0`.
  `QUERY_MATCH` highlights `Query.parse(searchTerm).ranges(text)`, so it
  marks what search matches with the default tokenizer, including stemmed
  words (`"runs"` marks `running`), diacritic-folded words (`resume` marks
  `Résumé`), and stop words dropped from a query with other words.
- **Breaking:** `QUERY_MATCH` always folds case; `caseSensitive` applies
  only to the regex strategies.
- `positions` is unmodifiable, so `trim` always works from the ranges the
  last call found.
- `trim` keeps the ranges already found, cut to the excerpt, instead of
  searching the excerpt again. A match cut at the excerpt's edge stays
  marked as far as it shows.
## [0.3.0] - 2026-12-09

### Added

- `highlightStrategy.QUERY_MATCH` (`'queryMatch'`) highlights the words a
  `searchlight` 0.3.0 `Query` matches: whole words, the last word also as a
  prefix unless it is quoted, and quoted or hyphenated words only where they appear
  together and in order. Words split and case folds the way Searchlight's
  `Tokenizer` does (`d12+` highlights `d12`). Stemming, diacritic folding,
  and stop words are not applied; use `SearchHit.matches` when you need the
  exact ranges search found.

### Changed

- **Breaking:** `HighlightOptions.strategy` now defaults to
  `highlightStrategy.QUERY_MATCH` instead of `PARTIAL_MATCH`, so default
  highlighting agrees with `searchlight` 0.3.0 search: `dark` no longer
  highlights inside `Shadowdark`, and `stai` highlights `stair` while
  `tair` does not. Pass `strategy: highlightStrategy.PARTIAL_MATCH` to keep
  substring highlighting.
- The example app uses `searchlight` and `searchlight_parsedoc` `^0.3.0`.

## [0.2.3] - 2026-04-04

### Changed

- Reduced repeated Orama emphasis in the publish-facing docs and package
  metadata while keeping clear attribution.

## [0.2.2] - 2026-03-30

### Changed

- Removed a final round of extraneous package-relationship wording from the
  docs.
- Updated the example app dependency alignment to `searchlight` and
  `searchlight_parsedoc` `^0.2.2`.

## [0.2.1] - 2026-03-30

### Added

- Initial public release of `searchlight_highlight` as the standalone
  highlighting companion package for Searchlight.

### Changed

- Simplified package-role documentation and removed extraneous relationship
  details.
- Finalized the example app dependency alignment with `searchlight` and
  `searchlight_parsedoc` `^0.2.1`.

## [0.2.0] - 2026-03-30

### Added

- Initial public release of `searchlight_highlight` as the standalone
  highlighting companion package for Searchlight.
- Orama-parity `Highlight`, `highlightStrategy`, `HighlightOptions`,
  `HighlightStrategy`, and `Position` APIs.
- HTML output, inclusive positions, stateful trimming behavior, and a Flutter
  validation example app.

### Changed

- Clarified package-role docs for the `searchlight`, `searchlight_parsedoc`,
  and `searchlight_highlight` package stack.
- Aligned the package family version with `searchlight` and
  `searchlight_parsedoc`.
