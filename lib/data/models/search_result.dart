import '../../core/formatters.dart';

/// Type of an item returned by `GET /search`.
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

/// A ticket reference at the end of a commit title, e.g. `... (#214)`.
final _trailingTicket = RegExp(r'\s*\((#\d+|[A-Z][A-Z0-9]+-\d+)\)\s*$');

/// One item of `GET /search`.
///
/// Contract fields: type, id (notes only), title, snippet, path, author,
/// date, url. Every field may be `null`. The remaining fields are optional
/// extensions: the UI works without them.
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

  /// Excerpt, possibly with `<mark>` around the term. Never render as HTML.
  final String snippet;
  final String path;
  final String author;
  final DateTime? date;
  final String? url;

  /// Notes only.
  final int? id;

  /// Commits: read from a `ticket` field or from a trailing `(#123)` in the
  /// title.
  final String? ticket;

  /// Commits: read from a `hash` field or from the last segment of `url`.
  final String? hash;

  // Optional extensions (not in the contract).
  final DateTime? reviewDate;
  final List<String> tags;

  /// Files: total commits that touched the file.
  final int? commits;

  /// Date for the "Revisar até" pill on notes: the review date when the API
  /// sends one, otherwise the note's date.
  DateTime? get noteReviewDate => reviewDate ?? date;

  factory SearchResult.fromJson(Map<String, dynamic> json) {
    final type = ResultType.parse(json['type']);
    final url = jsonString(json['url']);
    var title = jsonString(json['title']) ?? '';
    var ticket = jsonString(json['ticket']);
    var hash = jsonString(json['hash']);

    if (type == ResultType.commit) {
      final m = _trailingTicket.firstMatch(title);
      if (m != null) {
        ticket ??= m.group(1);
        title = title.substring(0, m.start);
      }
      if (hash == null && url != null && url.contains('/commit/')) {
        hash = url.split('/').last;
      }
    }

    return SearchResult(
      type: type,
      title: title,
      snippet: jsonString(json['snippet']) ?? '',
      path: jsonString(json['path']) ?? '',
      author: jsonString(json['author']) ?? '',
      date: parseApiDate(json['date']),
      url: url,
      id: jsonInt(json['id']),
      ticket: ticket,
      hash: hash,
      reviewDate: parseApiDate(json['reviewDate']),
      tags: jsonStringList(json['tags']),
      commits: jsonInt(json['commits']),
    );
  }
}

/// Response of `GET /search?q=`.
class SearchResponse {
  const SearchResponse({
    required this.query,
    required this.total,
    required this.results,
  });

  final String query;

  /// Total reported by the API. Falls back to `results.length`.
  final int total;
  final List<SearchResult> results;

  factory SearchResponse.fromJson(Map<String, dynamic> json) {
    final results =
        jsonObjectList(json['results']).map(SearchResult.fromJson).toList();
    return SearchResponse(
      query: jsonString(json['query']) ?? '',
      total: jsonInt(json['total']) ?? results.length,
      results: results,
    );
  }
}
