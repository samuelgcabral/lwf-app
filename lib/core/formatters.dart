/// Text and date helpers shared by the data layer and the UI.
library;

import 'dart:math';

String _two(int n) => n.toString().padLeft(2, '0');

/// DD/MM/YYYY, the format shown to users.
String formatDate(DateTime date) =>
    '${_two(date.day)}/${_two(date.month)}/${date.year}';

/// API format: yyyy-MM-dd.
String toApiDate(DateTime date) =>
    '${date.year}-${_two(date.month)}-${_two(date.day)}';

/// Parses API dates (`2026-02-02` or full ISO). Returns `null` when invalid.
DateTime? parseApiDate(Object? value) {
  if (value is! String || value.isEmpty) return null;
  return DateTime.tryParse(value);
}

/// Defensive JSON readers: the contract says any field may be `null`.
String? jsonString(Object? value) => value is String ? value : null;

int? jsonInt(Object? value) => switch (value) {
      int v => v,
      num v => v.toInt(),
      String v => int.tryParse(v),
      _ => null,
    };

List<String> jsonStringList(Object? value) =>
    value is List ? value.whereType<String>().toList() : const [];

List<Map<String, dynamic>> jsonObjectList(Object? value) => value is List
    ? value.whereType<Map>().map((m) => m.cast<String, dynamic>()).toList()
    : const [];

/// Date only (no time), for day comparisons.
DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

String fileNameOf(String path) {
  final i = path.lastIndexOf('/');
  return i < 0 ? path : path.substring(i + 1);
}

/// Folders of a path, without the file name.
List<String> dirSegmentsOf(String path) {
  final parts = path.split('/').where((p) => p.isNotEmpty).toList();
  if (parts.isNotEmpty) parts.removeLast();
  return parts;
}

String initialsOf(String name) {
  final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty);
  if (parts.isEmpty) return '?';
  final first = parts.first[0];
  final last = parts.length > 1 ? parts.last[0] : '';
  return (first + last).toUpperCase();
}

String plural(int n, String singular, String pluralForm) =>
    '$n ${n == 1 ? singular : pluralForm}';

const _accented = 'áàâãäåéèêëíìîïóòôõöúùûüçñ';
const _plain = 'aaaaaaeeeeiiiiooooouuuucn';
const _accentedAll = '$_accented'
    'ÁÀÂÃÄÅÉÈÊËÍÌÎÏÓÒÔÕÖÚÙÛÜÇÑ';
const _plainAll = _plain + _plain;

/// Lowercase and accent-free, keeping the text length (each character maps
/// to exactly one), so indexes found in the normalized text are valid in the
/// original too.
String normalizeText(String input) {
  final out = StringBuffer();
  for (final unit in input.codeUnits) {
    var ch = String.fromCharCode(unit);
    final i = _accentedAll.indexOf(ch);
    if (i >= 0) {
      ch = _plainAll[i];
    } else {
      final lower = ch.toLowerCase();
      if (lower.length == 1) ch = lower;
    }
    out.write(ch);
  }
  return out.toString();
}

/// Splits a query into normalized terms.
List<String> queryTokens(String query) => normalizeText(query)
    .split(RegExp(r'\s+'))
    .where((t) => t.isNotEmpty)
    .toList();

/// Ranges `[start, end)` of every occurrence of [tokens] in [text]
/// (accent- and case-insensitive), sorted and merged.
List<(int, int)> termRanges(String text, List<String> tokens) {
  final norm = normalizeText(text);
  final ranges = <(int, int)>[];
  for (final t in tokens) {
    if (t.isEmpty) continue;
    var i = norm.indexOf(t);
    while (i >= 0) {
      ranges.add((i, i + t.length));
      i = norm.indexOf(t, i + t.length);
    }
  }
  ranges.sort((a, b) => a.$1.compareTo(b.$1));
  final merged = <(int, int)>[];
  for (final r in ranges) {
    if (merged.isNotEmpty && r.$1 <= merged.last.$2) {
      final last = merged.removeLast();
      merged.add((last.$1, max(last.$2, r.$2)));
    } else {
      merged.add(r);
    }
  }
  return merged;
}

/// Wraps every occurrence of [tokens] in [text] with `<mark>`.
String wrapTerms(String text, List<String> tokens) {
  final out = StringBuffer();
  var cursor = 0;
  for (final (start, end) in termRanges(text, tokens)) {
    out
      ..write(text.substring(cursor, start))
      ..write('<mark>')
      ..write(text.substring(start, end))
      ..write('</mark>');
    cursor = end;
  }
  out.write(text.substring(cursor));
  return out.toString();
}
