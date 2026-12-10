/// Funções utilitárias de texto e data usadas por dados e UI.
library;

String _two(int n) => n.toString().padLeft(2, '0');

/// DD/MM/AAAA.
String formatDate(DateTime date) =>
    '${_two(date.day)}/${_two(date.month)}/${date.year}';

/// Formato da API: AAAA-MM-DD.
String toApiDate(DateTime date) =>
    '${date.year}-${_two(date.month)}-${_two(date.day)}';

/// Lê datas da API (`2026-02-02` ou ISO completo). Devolve `null` se inválida.
DateTime? parseApiDate(Object? value) {
  if (value is! String || value.isEmpty) return null;
  return DateTime.tryParse(value);
}

/// Apenas a data (sem hora), para comparações de dia.
DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

String fileNameOf(String path) {
  final i = path.lastIndexOf('/');
  return i < 0 ? path : path.substring(i + 1);
}

/// Pastas do caminho, sem o nome do arquivo.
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

/// Minúsculas e sem acento, preservando o comprimento do texto
/// (cada caractere vira exatamente um), para que os índices de uma
/// busca no texto normalizado valham também no original.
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

/// Divide a consulta em termos normalizados.
List<String> queryTokens(String query) => normalizeText(query)
    .split(RegExp(r'\s+'))
    .where((t) => t.isNotEmpty)
    .toList();
