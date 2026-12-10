import 'dart:math';

import '../../core/config.dart';
import '../../core/formatters.dart';
import '../mock/mock_data.dart';
import '../models/history.dart';
import '../models/note_input.dart';
import '../models/related.dart';
import '../models/search_result.dart';
import 'libwiki_repository.dart';

/// Implementação local, sem rede, com latência simulada.
///
/// Termos especiais (detalhes em docs/README_mock.md):
/// - busca `erro`: falha simulada;
/// - caminho contendo `erro` em /history ou /related: falha simulada;
/// - nota com título `erro`: falha simulada ao salvar.
class MockLibwikiRepository implements LibwikiRepository {
  MockLibwikiRepository({
    this.fixedLatency,
    Random? random,
    DateTime Function()? clock,
  })  : _random = random ?? Random(),
        _clock = clock ?? DateTime.now {
    indexedAt = _clock().subtract(const Duration(minutes: 12));
  }

  /// Quando definido, substitui a latência aleatória de 300 a 700 ms.
  final Duration? fixedLatency;
  final Random _random;
  final DateTime Function() _clock;

  final List<MockCommit> _commits = List.of(mockCommits);
  final List<MockNote> _notes = List.of(mockNotes);
  int _noteSeq = mockNotes.length;

  @override
  late final DateTime? indexedAt;

  Future<void> _delay([int min = 300, int max = 700]) => Future.delayed(
        fixedLatency ??
            Duration(milliseconds: min + _random.nextInt(max - min + 1)),
      );

  // ---------------------------------------------------------------- busca

  @override
  Future<List<SearchResult>> search(String query) async {
    await _delay();
    final tokens = queryTokens(query);
    if (tokens.length == 1 && tokens.single == 'erro') {
      throw const LibwikiException(
        'Não foi possível consultar o índice agora.',
        statusCode: 503,
      );
    }
    return searchNow(query);
  }

  /// Busca síncrona (sem latência), útil para testes.
  List<SearchResult> searchNow(String query) {
    final tokens = queryTokens(query);
    if (tokens.isEmpty) return const [];

    final scored = <({int score, SearchResult result})>[];

    for (final c in _commits) {
      final fields = [c.message, c.body, c.files.join(' '), c.author,
          c.ticket ?? '', c.hash];
      if (!_matchesAll(fields, tokens)) continue;
      final score = _score(tokens, title: c.message, body: c.body,
          paths: c.files, author: c.author, extra: '${c.ticket} ${c.hash}');
      scored.add((
        score: score,
        result: SearchResult(
          type: ResultType.commit,
          title: c.message,
          snippet: _snippetFrom(
            [c.body, c.message, _bestPath(c.files, tokens),
                '${c.ticket ?? ''} · ${c.author}'],
            tokens,
          ),
          path: _bestPath(c.files, tokens),
          author: c.author,
          date: parseApiDate(c.date),
          url: repoCommitUrl(c.hash),
          hash: c.hash,
          ticket: c.ticket,
        ),
      ));
    }

    for (final path in mockFiles) {
      if (!_matchesAll([path], tokens)) continue;
      final commits = _commitsFor(path);
      final experts = _expertsFor(commits);
      scored.add((
        score: _score(tokens, title: fileNameOf(path), paths: [path]),
        result: SearchResult(
          type: ResultType.file,
          title: fileNameOf(path),
          snippet: markSnippet(path, tokens, radius: 400),
          path: path,
          author: experts.isEmpty ? '' : experts.first.author,
          date: commits.isEmpty ? null : parseApiDate(commits.first.date),
          url: repoFileUrl(path),
          commits: commits.length,
        ),
      ));
    }

    for (final n in _notes) {
      final fields = [n.title, n.body, n.tags.join(' '), n.files.join(' '),
          n.author];
      if (!_matchesAll(fields, tokens)) continue;
      scored.add((
        score: _score(tokens, title: n.title, body: '${n.body} '
            '${n.tags.join(' ')}', paths: n.files, author: n.author) + 1,
        result: _noteResult(n, tokens),
      ));
    }

    scored.sort((a, b) {
      final byScore = b.score.compareTo(a.score);
      if (byScore != 0) return byScore;
      final da = a.result.date ?? DateTime(1970);
      final db = b.result.date ?? DateTime(1970);
      return db.compareTo(da);
    });
    return [for (final s in scored) s.result];
  }

  SearchResult _noteResult(MockNote n, List<String> tokens) => SearchResult(
        type: ResultType.note,
        title: n.title,
        snippet: _snippetFrom([n.body, n.title, n.tags.join(' '),
            _bestPath(n.files, tokens)], tokens),
        path: n.files.isEmpty ? '' : _bestPath(n.files, tokens),
        author: n.author,
        date: parseApiDate(n.date),
        id: n.id,
        tags: n.tags,
        reviewDate: parseApiDate(n.reviewDate),
      );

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

  /// Usa o primeiro campo que contém algum termo; se nenhum, o primeiro campo.
  String _snippetFrom(List<String> candidates, List<String> tokens) {
    for (final text in candidates) {
      final n = normalizeText(text);
      if (tokens.any(n.contains)) return markSnippet(text, tokens);
    }
    return markSnippet(candidates.first, tokens);
  }

  // ---------------------------------------------------- histórico e afins

  List<MockCommit> _commitsFor(String path) =>
      _commits.where((c) => c.files.contains(path)).toList()
        ..sort((a, b) => b.date.compareTo(a.date));

  List<Expert> _expertsFor(List<MockCommit> commits) {
    final counts = <String, int>{};
    for (final c in commits) {
      counts[c.author] = (counts[c.author] ?? 0) + 1;
    }
    final list = [
      for (final e in counts.entries) Expert(author: e.key, commits: e.value),
    ]..sort((a, b) => b.commits.compareTo(a.commits));
    return list;
  }

  void _failIfErrorPath(String path) {
    if (normalizeText(path).contains('erro')) {
      throw const LibwikiException(
        'Falha simulada ao carregar o histórico.',
        statusCode: 500,
      );
    }
  }

  @override
  Future<FileHistory> history(String path) async {
    await _delay();
    _failIfErrorPath(path);
    final commits = _commitsFor(path);
    final entries = <HistoryEntry>[
      for (final n in _notes.where((n) => n.files.contains(path)))
        HistoryEntry(
          type: HistoryEntryType.note,
          id: n.id,
          author: n.author,
          date: parseApiDate(n.date),
          title: n.title,
          body: n.body,
          tags: n.tags,
          reviewDate: parseApiDate(n.reviewDate),
        ),
      for (final c in commits)
        HistoryEntry(
          type: HistoryEntryType.commit,
          hash: c.hash,
          author: c.author,
          date: parseApiDate(c.date),
          message: c.message,
          ticket: c.ticket,
          body: c.body,
          filesChanged: c.files.length,
          additions: c.additions,
          deletions: c.deletions,
        ),
    ];
    // Mais recente primeiro; no mesmo dia, a anotação vem antes.
    entries.sort((a, b) {
      final byDate = (b.date ?? DateTime(1970)).compareTo(
        a.date ?? DateTime(1970),
      );
      if (byDate != 0) return byDate;
      return (a.isNote ? 0 : 1).compareTo(b.isNote ? 0 : 1);
    });
    return FileHistory(
      path: path,
      history: entries,
      experts: _expertsFor(commits),
    );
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
    final list = [
      for (final e in counts.entries)
        RelatedFile(path: e.key, timesChangedTogether: e.value),
    ]..sort((a, b) {
        final byCount =
            b.timesChangedTogether.compareTo(a.timesChangedTogether);
        return byCount != 0 ? byCount : a.path.compareTo(b.path);
      });
    return list.take(6).toList();
  }

  // ------------------------------------------------------------- anotações

  @override
  Future<NoteCreated> createNote(NoteInput input) async {
    await _delay();
    if (input.title.trim().isEmpty ||
        input.body.trim().isEmpty ||
        input.files.isEmpty ||
        input.author.trim().isEmpty) {
      throw const LibwikiException(
        'Preencha título, explicação, arquivo e autor.',
        statusCode: 400,
      );
    }
    if (input.body.length > 1000) {
      throw const LibwikiException(
        'A explicação passa de 1000 caracteres.',
        statusCode: 400,
      );
    }
    if (normalizeText(input.title.trim()) == 'erro') {
      throw const LibwikiException(
        'Falha simulada ao salvar a anotação.',
        statusCode: 500,
      );
    }
    final now = _clock();
    final id = 'n${++_noteSeq}';
    _notes.add(MockNote(
      id: id,
      author: input.author.trim(),
      date: toApiDate(now),
      title: input.title.trim(),
      body: input.body.trim(),
      files: List.unmodifiable(input.files),
      tags: List.unmodifiable(input.tags),
      reviewDate:
          input.reviewDate == null ? null : toApiDate(input.reviewDate!),
    ));
    return NoteCreated(id: id, createdAt: now);
  }

  @override
  Future<List<String>> suggestFiles(String query) async {
    await _delay(60, 120);
    final tokens = queryTokens(query);
    return mockFiles
        .where((p) {
          final n = normalizeText(p);
          return tokens.every(n.contains);
        })
        .take(8)
        .toList();
  }
}

/// Recorta [text] ao redor do primeiro termo encontrado e envolve todas as
/// ocorrências dos termos com `<mark>`, como a API fará.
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
    // Evita cortar palavras no meio.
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

  final piece = text.substring(start, end);
  final pieceNorm = norm.substring(start, end);

  // Intervalos marcados, mesclando sobreposições.
  final ranges = <List<int>>[];
  for (final t in tokens) {
    var i = pieceNorm.indexOf(t);
    while (i >= 0) {
      ranges.add([i, i + t.length]);
      i = pieceNorm.indexOf(t, i + t.length);
    }
  }
  ranges.sort((a, b) => a[0].compareTo(b[0]));
  final merged = <List<int>>[];
  for (final r in ranges) {
    if (merged.isNotEmpty && r[0] <= merged.last[1]) {
      merged.last[1] = max(merged.last[1], r[1]);
    } else {
      merged.add([r[0], r[1]]);
    }
  }

  final out = StringBuffer();
  if (start > 0) out.write('…');
  var cursor = 0;
  for (final r in merged) {
    out
      ..write(piece.substring(cursor, r[0]))
      ..write('<mark>')
      ..write(piece.substring(r[0], r[1]))
      ..write('</mark>');
    cursor = r[1];
  }
  out.write(piece.substring(cursor));
  if (end < text.length) out.write('…');
  return out.toString();
}
