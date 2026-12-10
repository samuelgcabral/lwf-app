import 'package:flutter/material.dart';

import '../../core/formatters.dart';
import '../../core/theme.dart';

final _markPattern = RegExp(r'<mark>(.*?)</mark>', dotAll: true);
final _anyTag = RegExp(r'<[^>]*>');

String _clean(String s) => s
    .replaceAll(_anyTag, '')
    .replaceAll('&lt;', '<')
    .replaceAll('&gt;', '>')
    .replaceAll('&quot;', '"')
    .replaceAll('&#39;', "'")
    .replaceAll('&amp;', '&');

/// Turns an API snippet into text spans.
///
/// - With `<mark>`: the marked parts get [highlightStyle]. Any other tag is
///   dropped: HTML is never rendered raw.
/// - Without `<mark>`: the terms of [query] are highlighted on the client,
///   accent- and case-insensitive.
List<TextSpan> parseMarkedSnippet(
  String snippet, {
  String query = '',
  TextStyle? style,
  TextStyle? highlightStyle,
}) {
  final spans = <TextSpan>[];

  if (_markPattern.hasMatch(snippet)) {
    var cursor = 0;
    for (final m in _markPattern.allMatches(snippet)) {
      if (m.start > cursor) {
        spans.add(TextSpan(
          text: _clean(snippet.substring(cursor, m.start)),
          style: style,
        ));
      }
      spans.add(
        TextSpan(text: _clean(m.group(1) ?? ''), style: highlightStyle),
      );
      cursor = m.end;
    }
    if (cursor < snippet.length) {
      spans.add(
        TextSpan(text: _clean(snippet.substring(cursor)), style: style),
      );
    }
  } else {
    final text = _clean(snippet);
    var cursor = 0;
    for (final (start, end) in termRanges(text, queryTokens(query))) {
      if (start > cursor) {
        spans.add(TextSpan(text: text.substring(cursor, start), style: style));
      }
      spans.add(
        TextSpan(text: text.substring(start, end), style: highlightStyle),
      );
      cursor = end;
    }
    if (cursor < text.length) {
      spans.add(TextSpan(text: text.substring(cursor), style: style));
    }
  }

  return spans.where((s) => (s.text ?? '').isNotEmpty).toList();
}

/// Text with the searched term in bold and in the Ciano Texto color.
class HighlightedText extends StatelessWidget {
  const HighlightedText(
    this.snippet, {
    super.key,
    this.query = '',
    this.style,
    this.maxLines = 2,
  });

  final String snippet;

  /// Used only when [snippet] has no `<mark>`.
  final String query;
  final TextStyle? style;
  final int? maxLines;

  @override
  Widget build(BuildContext context) {
    final base = style ?? AppFonts.body(14, color: AppColors.textMuted);
    final highlight = base.copyWith(
      fontWeight: FontWeight.w700,
      color: AppColors.cyanText,
    );
    return Text.rich(
      TextSpan(
        children: parseMarkedSnippet(
          snippet,
          query: query,
          style: base,
          highlightStyle: highlight,
        ),
      ),
      maxLines: maxLines,
      overflow: maxLines == null ? null : TextOverflow.ellipsis,
    );
  }
}
