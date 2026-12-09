// ignore_for_file: non_constant_identifier_names

import 'dart:math' as math;

import 'package:searchlight/searchlight.dart';

final class _HighlightStrategyValues {
  const _HighlightStrategyValues();

  /// Highlights each whitespace-separated term where it stands between
  /// ASCII word boundaries (`\b`).
  ///
  /// The boundaries wrap the joined terms (`\ba|b\b`), so with several
  /// terms only the first is anchored on the left and only the last on the
  /// right. Letters outside ASCII do not count as word characters.
  String get WHOLE_WORD_MATCH => 'wholeWordMatch';

  /// Highlights every occurrence of each whitespace-separated term, inside
  /// words too.
  String get PARTIAL_MATCH => 'partialMatch';

  /// Highlights the whole whitespace-delimited word around each occurrence
  /// of a whitespace-separated term, up to the nearest ASCII word boundary.
  String get PARTIAL_MATCH_FULL_WORD => 'partialMatchFullWord';

  /// Highlights the words `Query.parse(searchTerm).ranges(text)` returns:
  /// the words a Searchlight query matches, with the default tokenizer's
  /// stemming, diacritic and case folding, and stop words. Each clause is
  /// highlighted even when another clause has no match in the text.
  /// [HighlightOptions.caseSensitive] does not apply.
  String get QUERY_MATCH => 'queryMatch';
}

/// The names of the strategies [Highlight.highlight] supports, for
/// [HighlightOptions.strategy].
///
/// The members are getters, not constants, so an options object that uses
/// them cannot be `const`. Pass the string value, such as
/// `'partialMatch'`, when you need a `const` [HighlightOptions].
const highlightStrategy = _HighlightStrategyValues();

/// The name of a highlight strategy: one of the [highlightStrategy] values.
typedef HighlightStrategy = String;

/// How a [Highlight] finds and marks matches.
final class HighlightOptions {
  /// Creates options. The defaults are case-insensitive `QUERY_MATCH`
  /// wrapped in `<mark class="orama-highlight">`.
  const HighlightOptions({
    this.caseSensitive = false,
    this.strategy = 'queryMatch',
    this.HTMLTag = 'mark',
    this.CSSClass = 'orama-highlight',
  });

  /// Whether the regex strategies match case exactly. Defaults to false.
  ///
  /// `QUERY_MATCH` always folds case and ignores this.
  final bool caseSensitive;

  /// The strategy [Highlight.highlight] uses, one of the
  /// [highlightStrategy] values. Defaults to `'queryMatch'`.
  ///
  /// An unknown value is not checked here; [Highlight.highlight] throws a
  /// [StateError] when it needs to search with it.
  final HighlightStrategy strategy;

  /// The tag name that wraps each match in [Highlight.HTML]. Defaults to
  /// `'mark'`. It is inserted without escaping.
  final String HTMLTag;

  /// The `class` attribute of each wrapping tag in [Highlight.HTML].
  /// Defaults to `'orama-highlight'`. It is inserted without escaping.
  final String CSSClass;
}

/// A highlighted range of the text, in UTF-16 code units.
///
/// Unlike Searchlight's `SearchHit.matches`, [end] is inclusive: slice the
/// text with `text.substring(p.start, p.end + 1)`.
final class Position {
  /// Creates a position from [start] to [end], both inclusive.
  const Position({required this.start, required this.end});

  /// The offset of the first highlighted code unit.
  final int start;

  /// The offset of the last highlighted code unit (inclusive).
  final int end;

  @override
  bool operator ==(Object other) {
    return other is Position && other.start == start && other.end == end;
  }

  @override
  int get hashCode => Object.hash(start, end);

  @override
  String toString() => 'Position(start: $start, end: $end)';
}

/// Marks matches in a string and builds HTML and trimmed excerpts.
///
/// A [Highlight] is stateful: [highlight] and [highlightRanges] store their
/// result in [positions] and [HTML] and return `this`, and [trim] reads that
/// result. Reusing one instance overwrites the previous result.
///
/// [HTML] is not escaped. For untrusted text, build markup from [positions]
/// and escape each slice, or sanitize [HTML] with a tag allowlist.
///
/// ```dart
/// final h = Highlight().highlight('The quick brown fox', 'brown fox');
/// print(h.positions); // [Position(start: 10, end: 14), Position(start: 16, end: 18)]
/// print(h.HTML);
/// // The quick <mark class="orama-highlight">brown</mark> <mark class="orama-highlight">fox</mark>
/// ```
final class Highlight {
  /// Creates a highlighter with [options]. Before the first call,
  /// [positions] is empty and [HTML] is `''`.
  Highlight([HighlightOptions options = const HighlightOptions()])
    : _options = options;

  final HighlightOptions _options;
  List<Position> _positions = <Position>[];
  String _html = '';
  String _originalText = '';

  /// Highlights the matches of [searchTerm] in [text] and returns `this`.
  ///
  /// The default `QUERY_MATCH` strategy marks
  /// `Query.parse(searchTerm).ranges(text)`: the words a Searchlight query
  /// with the default tokenizer matches, including stemmed and
  /// diacritic-folded forms and a prefix on the last unquoted word. Each
  /// query clause is marked even when another clause is absent. To mark
  /// what a search with another tokenizer matched, pass the hit's ranges to
  /// [highlightRanges] instead.
  ///
  /// A null or empty [text] or [searchTerm] marks nothing. Overlapping
  /// matches are merged into one position.
  ///
  /// Throws a [StateError] when [HighlightOptions.strategy] is not a
  /// [highlightStrategy] value, [text] is not empty and [searchTerm] is not
  /// blank.
  Highlight highlight(String? text, String? searchTerm) {
    final query = searchTerm ?? '';
    final source = text ?? '';
    return _render(
      source,
      query.isEmpty || source.isEmpty
          ? const []
          : _options.strategy == highlightStrategy.QUERY_MATCH
          ? Query.parse(query).ranges(source)
          : _regexRanges(source, query),
    );
  }

  /// Highlights [ranges] of [text], such as a Searchlight
  /// `SearchHit.matches` entry. Each range's `end` is exclusive; ranges
  /// may be unsorted and may overlap, and empty ranges are skipped.
  ///
  /// Throws [RangeError], leaving the previous result in place, when a
  /// range does not fit [text] or ends before it starts.
  Highlight highlightRanges(String text, List<({int start, int end})> ranges) {
    for (final r in ranges) {
      RangeError.checkValidRange(r.start, r.end, text.length);
    }
    return _render(
      text,
      _merged([
        for (final r in ranges)
          if (r.end > r.start) r,
      ]),
    );
  }

  // [ranges] are sorted, non-overlapping and inside [text].
  Highlight _render(String text, List<({int start, int end})> ranges) {
    final positions = <Position>[];
    final highlightedParts = <String>[];

    var lastEnd = 0;
    for (final (:start, :end) in ranges) {
      positions.add(Position(start: start, end: end - 1));
      highlightedParts.add(text.substring(lastEnd, start));
      highlightedParts.add(
        '<${_options.HTMLTag} class="${_options.CSSClass}">'
        '${text.substring(start, end)}'
        '</${_options.HTMLTag}>',
      );
      lastEnd = end;
    }

    highlightedParts.add(text.substring(lastEnd));

    _originalText = text;
    _positions = List.unmodifiable(positions);
    _html = highlightedParts.join();
    return this;
  }

  /// Returns an excerpt of the last highlighted text of at most
  /// [trimLength] UTF-16 code units, with matches marked.
  ///
  /// When there are [positions] and the text is longer than [trimLength],
  /// the excerpt starts `trimLength ~/ 2` code units before the first
  /// match (or at the start of the text). The stored ranges are cut to the
  /// excerpt, so a match split by its edge stays marked as far as it shows.
  /// When [ellipsis] is true, `...` is added at each cut end. This
  /// replaces [positions] and [HTML] with the excerpt's.
  ///
  /// When there are [positions] and the text fits in [trimLength], returns
  /// [HTML] unchanged. When there are no [positions], returns the first [trimLength] code units of
  /// [HTML], followed by `...` when [ellipsis] is true, even if nothing was
  /// cut. Neither case changes the stored result.
  ///
  /// Cuts fall on code-unit offsets, not word boundaries. Throws a
  /// [RangeError] when [trimLength] is negative.
  String trim(int trimLength, [bool ellipsis = true]) {
    if (_positions.isEmpty) {
      final end = math.min(trimLength, _html.length);
      return '${_html.substring(0, end)}${ellipsis ? '...' : ''}';
    }

    if (_originalText.length <= trimLength) {
      return _html;
    }

    final firstMatch = _positions.first.start;
    final start = math.max(firstMatch - (trimLength ~/ 2), 0);
    final end = math.min(start + trimLength, _originalText.length);
    final before = start == 0 || !ellipsis ? '' : '...';
    final trimmedContent =
        '$before${_originalText.substring(start, end)}'
        '${end < _originalText.length && ellipsis ? '...' : ''}';

    // The excerpt keeps the ranges already found, cut to the excerpt, so a
    // word cut at its edge stays marked as far as it shows.
    final shift = before.length - start;
    return _render(trimmedContent, [
      for (final p in _positions)
        if (p.start < end && p.end + 1 > start)
          (
            start: math.max(p.start, start) + shift,
            end: math.min(p.end + 1, end) + shift,
          ),
    ])._html;
  }

  /// The highlighted ranges of the last result, sorted by start, with
  /// overlapping ranges merged. The list is unmodifiable.
  List<Position> get positions => _positions;

  /// The last highlighted text, with each of [positions] wrapped in
  /// `<HTMLTag class="CSSClass">`. Neither the text nor the options are
  /// escaped.
  String get HTML => _html;

  List<({int start, int end})> _regexRanges(String text, String searchTerm) {
    final normalizedSearchTerms = _escapeRegExp(
      _options.caseSensitive ? searchTerm : searchTerm.toLowerCase(),
    ).trim().split(RegExp(r'\s+')).join('|');

    if (normalizedSearchTerms.isEmpty) {
      return const [];
    }

    return [
      for (final match in _buildRegex(normalizedSearchTerms).allMatches(text))
        (start: match.start, end: match.end),
    ];
  }

  RegExp _buildRegex(String searchTerms) {
    final strategy = _options.strategy;
    if (strategy == highlightStrategy.WHOLE_WORD_MATCH) {
      return RegExp(
        '\\b$searchTerms\\b',
        caseSensitive: _options.caseSensitive,
      );
    }
    if (strategy == highlightStrategy.PARTIAL_MATCH) {
      return RegExp(searchTerms, caseSensitive: _options.caseSensitive);
    }
    if (strategy == highlightStrategy.PARTIAL_MATCH_FULL_WORD) {
      return RegExp(
        '\\b[^\\s]*($searchTerms)[^\\s]*\\b',
        caseSensitive: _options.caseSensitive,
      );
    }
    throw StateError('Invalid highlighter strategy');
  }

  String _escapeRegExp(String string) {
    return string.replaceAllMapped(
      RegExp(r'[.*+?^${}()|[\]\\]'),
      (match) => '\\${match[0]}',
    );
  }
}

// Sorted, with overlapping ranges merged; ranges that only touch stay apart.
List<({int start, int end})> _merged(List<({int start, int end})> ranges) {
  final sorted = [...ranges]..sort((a, b) => a.start.compareTo(b.start));
  final merged = <({int start, int end})>[];
  for (final r in sorted) {
    if (merged.isNotEmpty && r.start < merged.last.end) {
      merged.last = (
        start: merged.last.start,
        end: math.max(merged.last.end, r.end),
      );
    } else {
      merged.add(r);
    }
  }
  return merged;
}
