/// Highlights search matches in text for the
/// [Searchlight](https://pub.dev/packages/searchlight) packages.
///
/// [Highlight] marks matches as UTF-16 [Position] ranges, wraps them in HTML
/// tags and builds trimmed excerpts. It can find matches itself with a
/// Searchlight query or a regex strategy ([Highlight.highlight]), or mark
/// ranges a search already returned ([Highlight.highlightRanges]).
library;

import 'src/highlight.dart';

export 'src/highlight.dart';
