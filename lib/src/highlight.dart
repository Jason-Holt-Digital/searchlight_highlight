// ignore_for_file: non_constant_identifier_names

import 'dart:math' as math;

final class _HighlightStrategyValues {
  const _HighlightStrategyValues();

  String get WHOLE_WORD_MATCH => 'wholeWordMatch';

  String get PARTIAL_MATCH => 'partialMatch';

  String get PARTIAL_MATCH_FULL_WORD => 'partialMatchFullWord';

  /// Highlights the words a Searchlight `Query` matches: whole words, the
  /// last word also as a prefix unless it is quoted, and quoted or hyphenated
  /// words only where they appear together and in order. Words are split, and
  /// case is folded, the way Searchlight's `Tokenizer` does it. Stemming,
  /// diacritic folding, and stop words are not applied.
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
  String _searchTerm = '';
  String _originalText = '';

  Highlight highlight(String? text, String? searchTerm) {
    _searchTerm = searchTerm ?? '';
    _originalText = text ?? '';

    final ranges = _searchTerm.isEmpty || _originalText.isEmpty
        ? const <(int, int)>[]
        : _options.strategy == highlightStrategy.QUERY_MATCH
        ? _queryRanges()
        : _regexRanges();

    final positions = <Position>[];
    final highlightedParts = <String>[];

    var lastEnd = 0;
    for (final (start, end) in ranges) {
      positions.add(Position(start: start, end: end - 1));
      highlightedParts.add(_originalText.substring(lastEnd, start));
      highlightedParts.add(
        '<${_options.HTMLTag} class="${_options.CSSClass}">'
        '${_originalText.substring(start, end)}'
        '</${_options.HTMLTag}>',
      );
      lastEnd = end;
    }

    highlightedParts.add(_originalText.substring(lastEnd));

    _positions = positions;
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
    final trimmedContent =
        '${start == 0 || !ellipsis ? '' : '...'}'
        '${_originalText.substring(start, end)}'
        '${end < _originalText.length && ellipsis ? '...' : ''}';

    highlight(trimmedContent, _searchTerm);
    return _html;
  }

  List<Position> get positions => _positions;

  String get HTML => _html;

  List<(int, int)> _regexRanges() {
    final normalizedSearchTerms = _escapeRegExp(
      _options.caseSensitive ? _searchTerm : _searchTerm.toLowerCase(),
    ).trim().split(RegExp(r'\s+')).join('|');

    if (normalizedSearchTerms.isEmpty) {
      return const [];
    }

    return [
      for (final match in _buildRegex(
        normalizedSearchTerms,
      ).allMatches(_originalText))
        (match.start, match.end),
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

  // Mirrors searchlight 0.3.0's `Query.parse` clauses and the ranges its
  // `SearchHit.matches` reports, without the tokenizer's stemming, diacritic
  // folding, or stop words. Unlike `SearchHit.matches`, each clause is
  // highlighted even when another clause has no match in the text, so a
  // trimmed excerpt keeps the matches it still holds.
  List<(int, int)> _queryRanges() {
    final termsAt = <int, List<_Word>>{};
    for (final word in _words(_originalText)) {
      (termsAt[word.position] ??= []).add(word);
    }

    final ranges = <(int, int)>{};
    for (final clause in _clauses(_searchTerm)) {
      final first = clause.words.first.position;
      final last = clause.words.length - 1;
      for (final start in termsAt.keys) {
        final found = <_Word>[];
        var all = true;
        for (final (i, word) in clause.words.indexed) {
          final matches = (termsAt[start + word.position - first] ?? const [])
              .where(
                (candidate) => clause.prefix && i == last
                    ? candidate.term.startsWith(word.term)
                    : candidate.term == word.term,
              );
          if (matches.isEmpty) {
            all = false;
            break;
          }
          found.addAll(matches);
        }
        if (all) ranges.addAll([for (final w in found) (w.start, w.end)]);
      }
    }
    return _merged(ranges.toList());
  }

  List<({List<_Word> words, bool prefix})> _clauses(String input) {
    final words = _words(input);
    final groups = <({List<_Word> words, bool quoted})>[];
    for (final segment in _segments(input)) {
      final inSegment = words.where(
        (w) => w.start >= segment.start && w.end <= segment.end,
      );
      if (segment.quoted) {
        groups.add((
          words: [...inSegment.where((w) => !w.joined)],
          quoted: true,
        ));
        continue;
      }
      // A joined word comes just before its parts and spans all of them.
      var hyphenatedEnd = -1;
      for (final word in inSegment) {
        if (word.joined) {
          hyphenatedEnd = word.end;
          groups.add((words: [], quoted: false));
        } else if (word.end <= hyphenatedEnd) {
          groups.last.words.add(word);
        } else {
          groups.add((words: [word], quoted: false));
        }
      }
    }
    groups.removeWhere((group) => group.words.isEmpty);
    return [
      for (final (i, group) in groups.indexed)
        (words: group.words, prefix: i == groups.length - 1 && !group.quoted),
    ];
  }

  // Searchlight's `Tokenizer.analyze` word split: a hyphenated word yields
  // its parts plus the joined word, which shares the first part's position.
  List<_Word> _words(String text) {
    String fold(String word) =>
        _options.caseSensitive ? word : word.toLowerCase();
    final words = <_Word>[];
    var position = 0;
    for (final match in _wordPattern.allMatches(text)) {
      final word = match[0]!;
      if (!word.contains(_hyphen)) {
        words.add((
          term: fold(word),
          start: match.start,
          end: match.end,
          position: position++,
          joined: false,
        ));
        continue;
      }
      words.add((
        term: fold(word.replaceAll(_hyphen, '')),
        start: match.start,
        end: match.end,
        position: position,
        joined: true,
      ));
      var partStart = match.start;
      for (final part in word.split(_hyphen)) {
        words.add((
          term: fold(part),
          start: partStart,
          end: partStart + part.length,
          position: position++,
          joined: false,
        ));
        partStart += part.length + 1;
      }
    }
    return words;
  }
}

typedef _Word = ({String term, int start, int end, int position, bool joined});

final _wordPattern = RegExp(
  r'[\p{L}\p{N}][\p{L}\p{M}\p{N}]*'
  r'(?:(?<=\p{L})[\-\u2010\u2011](?=\p{L})[\p{L}\p{M}\p{N}]+)*',
  unicode: true,
);
final _hyphen = RegExp('[\\-\u2010\u2011]');
final _quote = RegExp('["\u201c\u201d]');

List<({int start, int end, bool quoted})> _segments(String input) {
  final segments = <({int start, int end, bool quoted})>[];
  var quoted = false;
  var start = 0;
  for (final match in _quote.allMatches(input)) {
    segments.add((start: start, end: match.start, quoted: quoted));
    quoted = !quoted;
    start = match.end;
  }
  segments.add((start: start, end: input.length, quoted: quoted));
  return segments;
}

// Sorted, with overlapping ranges merged; ranges that only touch stay apart.
List<(int, int)> _merged(List<(int, int)> ranges) {
  ranges.sort((a, b) => a.$1.compareTo(b.$1));
  final merged = <(int, int)>[];
  for (final (start, end) in ranges) {
    if (merged.isNotEmpty && start < merged.last.$2) {
      merged.last = (merged.last.$1, math.max(merged.last.$2, end));
    } else {
      merged.add((start, end));
    }
  }
  return merged;
}
