// ignore_for_file: non_constant_identifier_names

import 'dart:math' as math;

import 'package:searchlight/searchlight.dart';

final class _HighlightStrategyValues {
  const _HighlightStrategyValues();

  String get WHOLE_WORD_MATCH => 'wholeWordMatch';

  String get PARTIAL_MATCH => 'partialMatch';

  String get PARTIAL_MATCH_FULL_WORD => 'partialMatchFullWord';

  /// Highlights the words `Query.parse(searchTerm).ranges(text)` returns:
  /// the words a Searchlight query matches, with the default tokenizer's
  /// stemming, diacritic and case folding, and stop words. Each clause is
  /// highlighted even when another clause has no match in the text.
  /// [HighlightOptions.caseSensitive] does not apply.
  String get QUERY_MATCH => 'queryMatch';
}

const highlightStrategy = _HighlightStrategyValues();

typedef HighlightStrategy = String;

final class HighlightOptions {
  const HighlightOptions({
    this.caseSensitive = false,
    this.strategy = 'queryMatch',
    this.HTMLTag = 'mark',
    this.CSSClass = 'orama-highlight',
  });

  final bool caseSensitive;
  final HighlightStrategy strategy;

  final String HTMLTag;

  final String CSSClass;
}

final class Position {
  const Position({required this.start, required this.end});

  final int start;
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

final class Highlight {
  Highlight([HighlightOptions options = const HighlightOptions()])
    : _options = options;

  final HighlightOptions _options;
  List<Position> _positions = <Position>[];
  String _html = '';
  String _originalText = '';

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

  List<Position> get positions => _positions;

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
