import 'package:flutter/foundation.dart';

import '../data/models/search_result.dart';
import '../data/repositories/libwiki_repository.dart';
import 'load_status.dart';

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

/// Estado da tela de busca. Filtros, ordenação e paginação são no cliente.
class SearchProvider extends ChangeNotifier {
  SearchProvider(this._repo, {this.pageSize = 8, DateTime Function()? clock})
      : _clock = clock ?? DateTime.now;

  final LibwikiRepository _repo;
  final DateTime Function() _clock;
  final int pageSize;

  String _query = '';
  LoadStatus _status = LoadStatus.idle;
  String? _errorMessage;
  List<SearchResult> _results = const [];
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
  DateTime? get indexedAt => _repo.indexedAt;
  ResultType? get typeFilter => _type;
  Set<String> get authorFilter => Set.unmodifiable(_authors);
  PeriodFilter get period => _period;
  SortOrder get sort => _sort;

  /// Total devolvido pela API, sem filtros.
  int get totalCount => _results.length;

  bool get hasActiveFilters =>
      _type != null || _authors.isNotEmpty || _period != PeriodFilter.all;

  /// Faz a busca. Ignora repetições da mesma consulta já carregada,
  /// a menos que [force] seja verdadeiro ou os dados estejam desatualizados.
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
      _status = LoadStatus.idle;
      notifyListeners();
      return;
    }

    _status = LoadStatus.loading;
    _results = const [];
    _errorMessage = null;
    notifyListeners();

    try {
      final results = await _repo.search(q);
      if (id != _requestId) return; // resposta de uma busca antiga
      _results = results;
      _status = results.isEmpty ? LoadStatus.empty : LoadStatus.success;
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

  /// Chamado quando uma nota é criada: a próxima visita refaz a busca.
  void markStale() => _stale = true;

  // ------------------------------------------------------------ filtros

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

  /// Resultados com filtros e ordenação aplicados.
  List<SearchResult> get filtered {
    final list = _apply().toList();
    if (_sort == SortOrder.recent) {
      final epoch = DateTime(1970);
      list.sort((a, b) => (b.date ?? epoch).compareTo(a.date ?? epoch));
    }
    return list;
  }

  List<SearchResult> get visible => filtered.take(_visible).toList();

  /// Contagens por tipo (`null` = Todos), considerando autor e período.
  Map<ResultType?, int> get typeCounts {
    final base = _apply(byType: false).toList();
    return {
      null: base.length,
      for (final t in ResultType.values)
        t: base.where((r) => r.type == t).length,
    };
  }

  /// Autores com contagem, considerando tipo e período. Mais frequentes antes.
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
