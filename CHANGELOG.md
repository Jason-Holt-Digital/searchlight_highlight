# Changelog

All notable changes to this project will be documented in this file.

## [Unreleased]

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
