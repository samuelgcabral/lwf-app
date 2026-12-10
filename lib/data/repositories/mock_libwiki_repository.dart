import 'dart:math';

import '../../core/config.dart';
import '../../core/formatters.dart';
import '../mock/mock_data.dart';
import '../models/history.dart';
import '../models/note.dart';
import '../models/related.dart';
import '../models/search_result.dart';
import 'libwiki_repository.dart';

/// Local implementation, no network, with simulated latency.
///
/// Every response is first built as a JSON map in the exact shape of the
/// API contract and then parsed with the same `fromJson` used by the HTTP
/// client, so the demo exercises the real parsing code.
///
/// Errors use the backend body `{ timestamp, status, erro, mensagem, campos }`
/// and go through [LibwikiException.fromResponse], like the HTTP client.
///
/// Special inputs (details in docs/README_mock.md):
/// - search `erro`: 500; search `offline`: no connection;
/// - a path containing `erro` in /history or /related: 500;
/// - a path with no commits and no notes: 404 "Arquivo não encontrado";
/// - a note titled `erro`: 500 on save; titled `erro400`: 400 with fields.
class MockLibwikiRepository implements LibwikiRepository {
  MockLibwikiRepository({
    this.fixedLatency,
    Random? random,
    DateTime Function()? clock,
  })  : _random = random ?? Random(),
        _clock = clock ?? DateTime.now;

  /// When set, replaces the random 300 to 700 ms latency.
  final Duration? fixedLatency;
  final Random _random;
  final DateTime Function() _clock;

  final List<MockCommit> _commits = List.of(mockCommits);
  final List<MockNote> _notes = List.of(mockNotes);
  late int _noteSeq = _notes.map((n) => n.id).fold(0, max);

  Future<void> _delay() => Future.delayed(
        fixedLatency ?? Duration(milliseconds: 300 + _random.nextInt(401)),
      );

  // ------------------------------------------------------------- errors

  /// Error body in the backend format.
  Map<String, dynamic> errorJson(
    int status,
    String mensagem, {
    List<({String campo, String mensagem})> campos = const [],
  }) =>
      {
        'timestamp': _clock().toIso8601String(),
        'status': status,
        'erro': switch (status) {
          400 => 'Bad Request',
          404 => 'Not Found',
          _ => 'Internal Server Error',
        },
        'mensagem': mensagem,
        'campos': [
          for (final c in campos) {'campo': c.campo, 'mensagem': c.mensagem},
        ],
      };

  Never _fail(
    int status,
    String mensagem, {
    List<({String campo, String mensagem})> campos = const [],
  }) =>
      throw LibwikiException.fromResponse(
        status,
        errorJson(status, mensagem, campos: campos),
      );

  // ------------------------------------------------------------- search

  @override
  Future<SearchResponse> search(String query) async {
    await _delay();
    final tokens = queryTokens(query);
    if (tokens.length == 1 && tokens.single == 'erro') {
      // A technical Spring message: the UI must never show it.
      _fail(500, 'could not execute statement; SQL [n/a]');
    }
    if (tokens.length == 1 && tokens.single == 'offline') {
      throw const LibwikiException.connection();
    }
    return SearchResponse.fromJson(searchJson(query));
  }

  /// Synchronous `GET /search` body (no latency), useful in tests.
  Map<String, dynamic> searchJson(String query) {
    final tokens = queryTokens(query);
    final scored = <({int score, DateTime date, Map<String, dynamic> item})>[];

    void add(int score, String? date, Map<String, dynamic> item) => scored.add(
          (
            score: score,
            date: parseApiDate(date) ?? DateTime(1970),
            item: item,
          ),
        );

    if (tokens.isNotEmpty) {
      for (final c in _commits) {
        final fields = [c.message, c.body, c.files.join(' '), c.author,
            c.ticket ?? '', c.hash];
        if (!_matchesAll(fields, tokens)) continue;
        final path = _bestPath(c.files, tokens);
        add(
          _score(tokens, title: c.message, body: c.body, paths: c.files,
              author: c.author, extra: '${c.ticket} ${c.hash}'),
          c.date,
          {
            'type': 'commit',
            'id': null,
            // Commit subject as Git stores it: the ticket goes at the end.
            'title': c.ticket == null ? c.message : '${c.message} (${c.ticket})',
            'snippet': _snippetFrom(
              [c.body, c.message, path, '${c.ticket ?? ''} · ${c.author}'],
              tokens,
            ),
            'path': path,
            'author': c.author,
            'date': c.date,
            'url': mockRepoCommitUrl(c.hash),
          },
        );
      }

      for (final path in mockFiles) {
        if (!_matchesAll([path], tokens)) continue;
        final commits = _commitsFor(path);
        final experts = _expertsFor(commits);
        final lastDate = commits.isEmpty ? null : commits.first.date;
        add(
          _score(tokens, title: fileNameOf(path), paths: [path]),
          lastDate,
          {
            'type': 'file',
            'id': null,
            'title': fileNameOf(path),
            'snippet': markSnippet(path, tokens, radius: 400),
            'path': path,
            'author': experts.isEmpty ? null : experts.first.author,
            'date': lastDate,
            'url': mockRepoFileUrl(path),
          },
        );
      }

      for (final n in _notes) {
        final fields = [n.title, n.body, n.tags.join(' '), n.files.join(' '),
            n.author];
        if (!_matchesAll(fields, tokens)) continue;
        add(
          _score(tokens, title: n.title, body: '${n.body} ${n.tags.join(' ')}',
                  paths: n.files, author: n.author) +
              1,
          n.date,
          {
            'type': 'note',
            'id': n.id,
            'title': n.title,
            'snippet': _snippetFrom(
              [n.body, n.title, n.tags.join(' '), _bestPath(n.files, tokens)],
              tokens,
            ),
            'path': n.files.isEmpty ? null : _bestPath(n.files, tokens),
            'author': n.author,
            'date': n.date,
            'url': null,
          },
        );
      }
    }

    scored.sort((a, b) {
      final byScore = b.score.compareTo(a.score);
      return byScore != 0 ? byScore : b.date.compareTo(a.date);
    });
    return {
      'query': query,
      'total': scored.length,
      'results': [for (final s in scored) s.item],
    };
  }

  bool _matchesAll(List<String> fields, List<String> tokens) {
    final hay = normalizeText(fields.join(' '));
    return tokens.every(hay.contains);
  }

  int _score(
    List<String> tokens, {
    required String title,
    String body = '',
    List<String> paths = const [],
    String author = '',
    String extra = '',
  }) {
    final t = normalizeText(title);
    final b = normalizeText(body);
    final p = normalizeText(paths.join(' '));
    final a = normalizeText('$author $extra');
    var score = 0;
    for (final token in tokens) {
      if (t.contains(token)) score += 5;
      if (b.contains(token)) score += 2;
      if (p.contains(token)) score += 1;
      if (a.contains(token)) score += 3;
    }
    return score;
  }

  String _bestPath(List<String> paths, List<String> tokens) {
    if (paths.isEmpty) return '';
    for (final p in paths) {
      final n = normalizeText(p);
      if (tokens.any(n.contains)) return p;
    }
    return paths.first;
  }

  /// Uses the first field that contains a term, or the first field.
  String _snippetFrom(List<String> candidates, List<String> tokens) {
    for (final text in candidates) {
      final n = normalizeText(text);
      if (tokens.any(n.contains)) return markSnippet(text, tokens);
    }
    return markSnippet(candidates.first, tokens);
  }

  // ------------------------------------------------- history and related

  List<MockCommit> _commitsFor(String path) =>
      _commits.where((c) => c.files.contains(path)).toList()
        ..sort((a, b) => b.date.compareTo(a.date));

  List<({String author, int commits})> _expertsFor(List<MockCommit> commits) {
    final counts = <String, int>{};
    for (final c in commits) {
      counts[c.author] = (counts[c.author] ?? 0) + 1;
    }
    return [
      for (final e in counts.entries) (author: e.key, commits: e.value),
    ]..sort((a, b) => b.commits.compareTo(a.commits));
  }

  void _failIfErrorPath(String path) {
    if (normalizeText(path).contains('erro')) {
      _fail(500, 'java.lang.NullPointerException: GitIndex.history');
    }
    final known = _commits.any((c) => c.files.contains(path)) ||
        _notes.any((n) => n.files.contains(path));
    if (!known) _fail(404, 'Arquivo não encontrado');
  }

  @override
  Future<FileHistory> history(String path) async {
    await _delay();
    _failIfErrorPath(path);
    return FileHistory.fromJson(historyJson(path));
  }

  /// Synchronous `GET /history` body, useful in tests.
  Map<String, dynamic> historyJson(String path) {
    final commits = _commitsFor(path);
    // Same shape for commits and notes, as in the contract.
    final entries = <Map<String, dynamic>>[
      for (final n in _notes.where((n) => n.files.contains(path)))
        {
          'type': 'note',
          'hash': null,
          'id': n.id,
          'author': n.author,
          'date': n.date,
          'message': null,
          'ticket': null,
          'title': n.title,
        },
      for (final c in commits)
        {
          'type': 'commit',
          'hash': c.hash,
          'id': null,
          'author': c.author,
          'date': c.date,
          'message': c.message,
          'ticket': c.ticket,
          'title': null,
        },
    ];
    // Most recent first; on the same day, notes come first.
    entries.sort((a, b) {
      final byDate = (b['date'] as String).compareTo(a['date'] as String);
      if (byDate != 0) return byDate;
      int rank(Map<String, dynamic> e) => e['type'] == 'note' ? 0 : 1;
      return rank(a).compareTo(rank(b));
    });
    return {
      'path': path,
      'history': entries,
      'experts': [
        for (final e in _expertsFor(commits))
          {'author': e.author, 'commits': e.commits},
      ],
    };
  }

  @override
  Future<List<RelatedFile>> related(String path) async {
    await _delay();
    _failIfErrorPath(path);
    final counts = <String, int>{};
    for (final c in _commitsFor(path)) {
      for (final other in c.files) {
        if (other == path) continue;
        counts[other] = (counts[other] ?? 0) + 1;
      }
    }
    final list = counts.entries.toList()
      ..sort((a, b) {
        final byCount = b.value.compareTo(a.value);
        return byCount != 0 ? byCount : a.key.compareTo(b.key);
      });
    return RelatedFile.listFromResponse({
      'path': path,
      'related': [
        for (final e in list.take(6))
          {'path': e.key, 'timesChangedTogether': e.value},
      ],
    });
  }

  // --------------------------------------------------------------- notes

  /// Mirrors the server: title, body and author are required.
  void _validate(NoteInput input) {
    final campos = [
      if (input.title.trim().isEmpty)
        (campo: 'title', mensagem: 'O título é obrigatório.'),
      if (input.body.trim().isEmpty)
        (campo: 'body', mensagem: 'A explicação é obrigatória.'),
      if (input.author.trim().isEmpty)
        (campo: 'author', mensagem: 'O autor é obrigatório.'),
    ];
    if (campos.isNotEmpty) _fail(400, 'Validation failed', campos: campos);

    final title = normalizeText(input.title.trim());
    if (title == 'erro400') {
      // Server-side rules the front-end can't check.
      _fail(400, 'Validation failed', campos: const [
        (campo: 'title', mensagem: 'Já existe uma anotação com este título.'),
        (campo: 'author', mensagem: 'Autor não encontrado no repositório.'),
      ]);
    }
    if (title == 'erro') {
      _fail(500, 'org.hibernate.exception.JDBCConnectionException');
    }
  }

  MockNote _toMock(int id, String createdAt, NoteInput input) => MockNote(
        id: id,
        author: input.author.trim(),
        date: createdAt,
        title: input.title.trim(),
        body: input.body.trim(),
        files: List.unmodifiable(input.files),
        tags: List.unmodifiable(input.tags),
        reviewDate:
            input.reviewDate == null ? null : toApiDate(input.reviewDate!),
      );

  Map<String, dynamic> _noteJson(MockNote n) => {
        'id': n.id,
        'title': n.title,
        'body': n.body,
        'files': n.files,
        'tags': n.tags,
        'author': n.author,
        'reviewDate': n.reviewDate,
        'createdAt': n.date,
      };

  @override
  Future<Note> createNote(NoteInput input) async {
    await _delay();
    _validate(input);
    final note = _toMock(++_noteSeq, toApiDate(_clock()), input);
    _notes.add(note);
    return Note.fromJson(_noteJson(note));
  }

  @override
  Future<Note> updateNote(int id, NoteInput input) async {
    await _delay();
    final i = _notes.indexWhere((n) => n.id == id);
    if (i < 0) _fail(404, 'Anotação não encontrada');
    _validate(input);
    final note = _toMock(id, _notes[i].date, input);
    _notes[i] = note;
    return Note.fromJson(_noteJson(note));
  }
}

/// Crops [text] around the first term found and wraps every occurrence of
/// the terms with `<mark>`, as the API might do.
String markSnippet(String text, List<String> tokens, {int radius = 70}) {
  final norm = normalizeText(text);
  var first = -1;
  for (final t in tokens) {
    final i = norm.indexOf(t);
    if (i >= 0 && (first < 0 || i < first)) first = i;
  }

  var start = 0;
  var end = text.length;
  if (first >= 0) {
    start = max(0, first - radius);
    end = min(text.length, first + radius * 2);
    // Avoid cutting words in half.
    if (start > 0) {
      final space = text.indexOf(' ', start);
      if (space >= 0 && space < first) start = space + 1;
    }
    if (end < text.length) {
      final space = text.lastIndexOf(' ', end);
      if (space > first) end = space;
    }
  } else if (text.length > radius * 3) {
    end = text.lastIndexOf(' ', radius * 3);
    if (end <= 0) end = radius * 3;
  }

  return '${start > 0 ? '…' : ''}'
      '${wrapTerms(text.substring(start, end), tokens)}'
      '${end < text.length ? '…' : ''}';
}
