import 'package:flutter/foundation.dart';

import '../data/models/search_result.dart';
import '../data/repositories/libwiki_repository.dart';
import 'load_status.dart';
import 'session_paths.dart';

enum SortOrder {
  relevance('Mais relevantes'),
  recent('Mais recentes');

  const SortOrder(this.label);
  final String label;
}

enum PeriodFilter {
  all('Todo o histórico', null),
  last30Days('Últimos 30 dias', 30),
  last6Months('Últimos 6 meses', 183),
  lastYear('Último ano', 365);

  const PeriodFilter(this.label, this.days);
  final String label;
  final int? days;
}

/// Search screen state. Filters, counts, sorting and paging are client-side:
/// the backend only returns `{ query, total, results }`.
class SearchProvider extends ChangeNotifier {
  SearchProvider(
    this._repo, {
    this.pageSize = 8,
    SessionPaths? sessionPaths,
    DateTime Function()? clock,
  })  : _paths = sessionPaths,
        _clock = clock ?? DateTime.now;

  final LibwikiRepository _repo;
  final SessionPaths? _paths;
  final DateTime Function() _clock;
  final int pageSize;

  String _query = '';
  LoadStatus _status = LoadStatus.idle;
  String? _errorMessage;
  List<SearchResult> _results = const [];
  int _total = 0;
  bool _stale = false;
  int _requestId = 0;

  ResultType? _type;
  final Set<String> _authors = {};
  PeriodFilter _period = PeriodFilter.all;
  SortOrder _sort = SortOrder.relevance;
  late int _visible = pageSize;

  String get query => _query;
  LoadStatus get status => _status;
  String? get errorMessage => _errorMessage;
  ResultType? get typeFilter => _type;
  Set<String> get authorFilter => Set.unmodifiable(_authors);
  PeriodFilter get period => _period;
  SortOrder get sort => _sort;

  /// Total reported by the API (`total`), before client-side filters.
  int get totalCount => _total;

  bool get hasActiveFilters =>
      _type != null || _authors.isNotEmpty || _period != PeriodFilter.all;

  /// Runs the search. Skips a repeat of the query already loaded,
  /// unless [force] is true or the data is stale.
  Future<void> search(String rawQuery, {bool force = false}) async {
    final q = rawQuery.trim();
    final alreadyLoaded = q == _query &&
        (_status == LoadStatus.success ||
            _status == LoadStatus.empty ||
            _status == LoadStatus.loading);
    if (!force && !_stale && alreadyLoaded) return;

    _query = q;
    _stale = false;
    _resetFilters();
    final id = ++_requestId;

    if (q.isEmpty) {
      _results = const [];
      _total = 0;
      _status = LoadStatus.idle;
      notifyListeners();
      return;
    }

    _status = LoadStatus.loading;
    _results = const [];
    _total = 0;
    _errorMessage = null;
    notifyListeners();

    try {
      final response = await _repo.search(q);
      if (id != _requestId) return; // response to an older search
      final results = response.results;
      _total = response.total;
      _results = results;
      _status = results.isEmpty ? LoadStatus.empty : LoadStatus.success;
      _rememberPaths(results);
    } on LibwikiException catch (e) {
      if (id != _requestId) return;
      _status = LoadStatus.error;
      _errorMessage = e.message;
    } catch (_) {
      if (id != _requestId) return;
      _status = LoadStatus.error;
      _errorMessage = genericErrorMessage;
    }
    notifyListeners();
  }

  Future<void> retry() => search(_query, force: true);

  void _rememberPaths(List<SearchResult> results) {
    final paths = _paths;
    if (paths == null) return;
    for (final r in results) {
      // Only file items carry the file's own `url`.
      paths.add(r.path, url: r.type == ResultType.file ? r.url : null);
    }
  }

  /// Called when a note is saved: the next visit runs the search again.
  void markStale() => _stale = true;

  // ------------------------------------------------------------ filters

  bool _inPeriod(SearchResult r) {
    final days = _period.days;
    if (days == null) return true;
    final date = r.date;
    if (date == null) return false;
    return !date.isBefore(_clock().subtract(Duration(days: days)));
  }

  Iterable<SearchResult> _apply({bool byType = true, bool byAuthor = true}) =>
      _results.where(
        (r) =>
            (!byType || _type == null || r.type == _type) &&
            (!byAuthor || _authors.isEmpty || _authors.contains(r.author)) &&
            _inPeriod(r),
      );

  /// Results with filters and sorting applied.
  List<SearchResult> get filtered {
    final list = _apply().toList();
    if (_sort == SortOrder.recent) {
      final epoch = DateTime(1970);
      list.sort((a, b) => (b.date ?? epoch).compareTo(a.date ?? epoch));
    }
    return list;
  }

  List<SearchResult> get visible => filtered.take(_visible).toList();

  /// Counts per type (`null` = Todos), honoring the author and period filters.
  Map<ResultType?, int> get typeCounts {
    final base = _apply(byType: false).toList();
    return {
      null: base.length,
      for (final t in ResultType.values)
        t: base.where((r) => r.type == t).length,
    };
  }

  /// Authors with counts, honoring the type and period filters. Most frequent first.
  List<MapEntry<String, int>> get authorCounts {
    final counts = <String, int>{};
    for (final r in _apply(byAuthor: false)) {
      if (r.author.isEmpty) continue;
      counts[r.author] = (counts[r.author] ?? 0) + 1;
    }
    for (final a in _authors) {
      counts.putIfAbsent(a, () => 0);
    }
    return counts.entries.toList()
      ..sort((a, b) {
        final byCount = b.value.compareTo(a.value);
        return byCount != 0 ? byCount : a.key.compareTo(b.key);
      });
  }

  void setType(ResultType? type) {
    _type = type;
    _visible = pageSize;
    notifyListeners();
  }

  void toggleAuthor(String author) {
    if (!_authors.remove(author)) _authors.add(author);
    _visible = pageSize;
    notifyListeners();
  }

  void setPeriod(PeriodFilter period) {
    _period = period;
    _visible = pageSize;
    notifyListeners();
  }

  void setSort(SortOrder sort) {
    _sort = sort;
    _visible = pageSize;
    notifyListeners();
  }

  void clearFilters() {
    _resetFilters();
    notifyListeners();
  }

  void loadMore() {
    _visible += pageSize;
    notifyListeners();
  }

  void _resetFilters() {
    _type = null;
    _authors.clear();
    _period = PeriodFilter.all;
    _visible = pageSize;
  }
}
