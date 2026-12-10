import '../../core/formatters.dart';

enum HistoryEntryType { commit, note }

/// Item da linha do tempo de `GET /history`: commit ou anotação.
class HistoryEntry {
  const HistoryEntry({
    required this.type,
    required this.author,
    this.date,
    this.id,
    this.hash,
    this.title,
    this.message,
    this.ticket,
    this.body,
    this.tags = const [],
    this.reviewDate,
    this.filesChanged,
    this.additions,
    this.deletions,
  });

  final HistoryEntryType type;
  final String author;
  final DateTime? date;

  /// Notas.
  final String? id;
  final String? title;

  /// Commits.
  final String? hash;
  final String? message;
  final String? ticket;

  // Extensões opcionais (fora do contrato mínimo).
  final String? body;
  final List<String> tags;
  final DateTime? reviewDate;
  final int? filesChanged;
  final int? additions;
  final int? deletions;

  bool get isNote => type == HistoryEntryType.note;

  /// Título da nota ou mensagem do commit.
  String get headline => title ?? message ?? '';

  factory HistoryEntry.fromJson(Map<String, dynamic> json) => HistoryEntry(
        type: json['type'] == 'note'
            ? HistoryEntryType.note
            : HistoryEntryType.commit,
        author: json['author'] as String? ?? '',
        date: parseApiDate(json['date']),
        id: json['id']?.toString(),
        hash: json['hash'] as String?,
        title: json['title'] as String?,
        message: json['message'] as String?,
        ticket: json['ticket'] as String?,
        body: json['body'] as String?,
        tags: (json['tags'] as List?)?.whereType<String>().toList() ??
            const [],
        reviewDate: parseApiDate(json['reviewDate']),
        filesChanged: (json['filesChanged'] as num?)?.toInt(),
        additions: (json['additions'] as num?)?.toInt(),
        deletions: (json['deletions'] as num?)?.toInt(),
      );
}

/// Quem mais mexeu no arquivo.
class Expert {
  const Expert({required this.author, required this.commits});

  final String author;
  final int commits;

  factory Expert.fromJson(Map<String, dynamic> json) => Expert(
        author: json['author'] as String? ?? '',
        commits: (json['commits'] as num?)?.toInt() ?? 0,
      );
}

/// Resposta de `GET /history?path=`.
class FileHistory {
  const FileHistory({
    required this.path,
    required this.history,
    required this.experts,
  });

  final String path;
  final List<HistoryEntry> history;
  final List<Expert> experts;

  String get fileName => fileNameOf(path);

  Iterable<HistoryEntry> get commits =>
      history.where((e) => e.type == HistoryEntryType.commit);
  Iterable<HistoryEntry> get notes => history.where((e) => e.isNote);

  int get commitCount => commits.length;
  int get noteCount => notes.length;

  int get authorCount => experts.isNotEmpty
      ? experts.length
      : commits.map((e) => e.author).toSet().length;

  DateTime? get lastChange {
    DateTime? latest;
    for (final c in commits) {
      final d = c.date;
      if (d != null && (latest == null || d.isAfter(latest))) latest = d;
    }
    return latest;
  }

  factory FileHistory.fromJson(Map<String, dynamic> json) => FileHistory(
        path: json['path'] as String? ?? '',
        history: ((json['history'] as List?) ?? const [])
            .whereType<Map<String, dynamic>>()
            .map(HistoryEntry.fromJson)
            .toList(),
        experts: ((json['experts'] as List?) ?? const [])
            .whereType<Map<String, dynamic>>()
            .map(Expert.fromJson)
            .toList(),
      );
}
