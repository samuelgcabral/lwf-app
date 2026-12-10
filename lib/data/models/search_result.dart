import '../../core/formatters.dart';

/// Tipo de item devolvido por `GET /search`.
enum ResultType {
  commit,
  file,
  note;

  static ResultType parse(Object? value) => switch (value) {
        'file' => ResultType.file,
        'note' => ResultType.note,
        _ => ResultType.commit,
      };
}

/// Item de `GET /search`.
///
/// Campos do contrato: type, title, snippet, path, author, date, url, id.
/// Os campos marcados como "extensão" são opcionais: a UI funciona sem eles
/// e eles precisam ser confirmados com o time do back-end.
class SearchResult {
  const SearchResult({
    required this.type,
    required this.title,
    required this.snippet,
    required this.path,
    required this.author,
    this.date,
    this.url,
    this.id,
    this.ticket,
    this.hash,
    this.reviewDate,
    this.tags = const [],
    this.commits,
  });

  final ResultType type;
  final String title;

  /// Trecho com `<mark>` ao redor do termo. Nunca renderizar como HTML.
  final String snippet;
  final String path;
  final String author;
  final DateTime? date;
  final String? url;

  /// Só preenchido em notas.
  final String? id;

  // Extensões opcionais.
  final String? ticket;
  final String? hash;
  final DateTime? reviewDate;
  final List<String> tags;

  /// Arquivos: total de commits que tocaram o arquivo.
  final int? commits;

  factory SearchResult.fromJson(Map<String, dynamic> json) {
    final type = ResultType.parse(json['type']);
    final url = json['url'] as String?;
    var hash = json['hash'] as String?;
    if (hash == null && type == ResultType.commit && url != null) {
      hash = url.split('/').last;
    }
    return SearchResult(
      type: type,
      title: json['title'] as String? ?? '',
      snippet: json['snippet'] as String? ?? '',
      path: json['path'] as String? ?? '',
      author: json['author'] as String? ?? '',
      date: parseApiDate(json['date']),
      url: url,
      id: json['id']?.toString(),
      ticket: json['ticket'] as String?,
      hash: hash,
      reviewDate: parseApiDate(json['reviewDate']),
      tags: (json['tags'] as List?)?.whereType<String>().toList() ?? const [],
      commits: (json['commits'] as num?)?.toInt(),
    );
  }

  Map<String, dynamic> toJson() => {
        'type': type.name,
        'title': title,
        'snippet': snippet,
        'path': path,
        'author': author,
        'date': date == null ? null : toApiDate(date!),
        'url': url,
        'id': id,
        if (ticket != null) 'ticket': ticket,
        if (hash != null) 'hash': hash,
        if (reviewDate != null) 'reviewDate': toApiDate(reviewDate!),
        if (tags.isNotEmpty) 'tags': tags,
        if (commits != null) 'commits': commits,
      };
}
