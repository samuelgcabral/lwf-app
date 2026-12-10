import 'package:flutter/material.dart';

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

/// Converte o trecho da API (com `<mark>`) em spans de texto.
/// Qualquer outra tag é descartada: o HTML nunca é renderizado cru.
List<TextSpan> parseMarkedSnippet(
  String snippet, {
  TextStyle? style,
  TextStyle? highlightStyle,
}) {
  final spans = <TextSpan>[];
  var cursor = 0;
  for (final m in _markPattern.allMatches(snippet)) {
    if (m.start > cursor) {
      spans.add(TextSpan(
        text: _clean(snippet.substring(cursor, m.start)),
        style: style,
      ));
    }
    spans.add(TextSpan(text: _clean(m.group(1) ?? ''), style: highlightStyle));
    cursor = m.end;
  }
  if (cursor < snippet.length) {
    spans.add(TextSpan(text: _clean(snippet.substring(cursor)), style: style));
  }
  return spans.where((s) => (s.text ?? '').isNotEmpty).toList();
}

/// Texto com o termo buscado em negrito e na cor Ciano Texto.
class HighlightedText extends StatelessWidget {
  const HighlightedText(
    this.snippet, {
    super.key,
    this.style,
    this.maxLines = 2,
  });

  final String snippet;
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
          style: base,
          highlightStyle: highlight,
        ),
      ),
      maxLines: maxLines,
      overflow: maxLines == null ? null : TextOverflow.ellipsis,
    );
  }
}
