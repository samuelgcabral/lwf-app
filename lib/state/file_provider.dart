import 'package:flutter/foundation.dart';

import '../data/models/history.dart';
import '../data/models/related.dart';
import '../data/repositories/libwiki_repository.dart';
import 'load_status.dart';
import 'session_paths.dart';

enum TimelineTab {
  all('Tudo'),
  commits('Commits'),
  notes('Anotações');

  const TimelineTab(this.label);
  final String label;
}

/// File page state: history plus related files.
class FileProvider extends ChangeNotifier {
  FileProvider(
    this._repo,
    this.path, {
    this.pageSize = 10,
    SessionPaths? sessionPaths,
  }) : _paths = sessionPaths;

  final SessionPaths? _paths;

  final LibwikiRepository _repo;
  final String path;
  final int pageSize;

  LoadStatus _status = LoadStatus.idle;
  String? _errorMessage;
  FileHistory? _history;
  List<RelatedFile> _related = const [];
  TimelineTab _tab = TimelineTab.all;
  late int _visible = pageSize;
  bool _disposed = false;

  LoadStatus get status => _status;
  String? get errorMessage => _errorMessage;
  FileHistory? get history => _history;
  List<RelatedFile> get related => _related;
  TimelineTab get tab => _tab;

  Future<void> load() async {
    _status = LoadStatus.loading;
    _errorMessage = null;
    _notify();
    try {
      final results = await Future.wait<Object>([
        _repo.history(path),
        _repo.related(path),
      ]);
      _history = results[0] as FileHistory;
      _related = results[1] as List<RelatedFile>;
      _paths
        ?..add(path)
        ..addAll(_related.map((r) => r.path));
      _status = _history!.history.isEmpty
          ? LoadStatus.empty
          : LoadStatus.success;
    } on LibwikiException catch (e) {
      _status = LoadStatus.error;
      _errorMessage = e.message;
    } catch (_) {
      _status = LoadStatus.error;
      _errorMessage = genericErrorMessage;
    }
    _notify();
  }

  int countFor(TimelineTab tab) {
    final h = _history;
    if (h == null) return 0;
    return switch (tab) {
      TimelineTab.all => h.history.length,
      TimelineTab.commits => h.commitCount,
      TimelineTab.notes => h.noteCount,
    };
  }

  List<HistoryEntry> get _entries {
    final h = _history;
    if (h == null) return const [];
    return switch (_tab) {
      TimelineTab.all => h.history,
      TimelineTab.commits => h.commits.toList(),
      TimelineTab.notes => h.notes.toList(),
    };
  }

  List<HistoryEntry> get visibleEntries => _entries.take(_visible).toList();
  bool get hasMore => _entries.length > _visible;

  void setTab(TimelineTab tab) {
    _tab = tab;
    _visible = pageSize;
    _notify();
  }

  void loadMore() {
    _visible += pageSize;
    _notify();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
