import '../core/formatters.dart';

/// File paths seen during this session (in searches and file histories).
///
/// The backend has no file list endpoint, so the "Arquivos ligados"
/// autocomplete suggests from here. It also remembers the `url` of file
/// search items, used by "Abrir no repositório".
class SessionPaths {
  SessionPaths({this.fallbackUrl});

  /// Used when no `url` was seen for a path (e.g. mock repository links).
  final String? Function(String path)? fallbackUrl;

  // Insertion-ordered: the most recently seen paths are moved to the end.
  final Map<String, String?> _urls = {};

  List<String> get all => _urls.keys.toList().reversed.toList();

  void add(String? path, {String? url}) {
    if (path == null || path.trim().isEmpty) return;
    final previous = _urls.remove(path);
    _urls[path] = url ?? previous;
  }

  void addAll(Iterable<String?> paths) => paths.forEach(add);

  String? urlFor(String path) => _urls[path] ?? fallbackUrl?.call(path);

  /// Paths containing every term of [query] (accent- and case-insensitive),
  /// most recently seen first.
  List<String> suggest(String query, {Set<String> exclude = const {}, int limit = 8}) {
    final tokens = queryTokens(query);
    if (tokens.isEmpty) return const [];
    return all
        .where((p) => !exclude.contains(p))
        .where((p) {
          final n = normalizeText(p);
          return tokens.every(n.contains);
        })
        .take(limit)
        .toList();
  }
}
