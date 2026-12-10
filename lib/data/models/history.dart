import '../../core/formatters.dart';

enum HistoryEntryType { commit, note }

/// One timeline item of `GET /history`: a commit or a note.
///
/// The API uses a single shape for both. For `type == "commit"` use
/// [hash], [message] and [ticket]; for `type == "note"` use [id] and [title].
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

  /// Notes.
  final int? id;
  final String? title;

  /// Commits.
  final String? hash;
  final String? message;
  final String? ticket;

  // Optional extensions (not in the contract).
  final String? body;
  final List<String> tags;
  final DateTime? reviewDate;
  final int? filesChanged;
  final int? additions;
  final int? deletions;

  bool get isNote => type == HistoryEntryType.note;

  /// Note title or commit message.
  String get headline => (isNote ? title : message) ?? title ?? message ?? '';

  factory HistoryEntry.fromJson(Map<String, dynamic> json) => HistoryEntry(
        type: json['type'] == 'note'
            ? HistoryEntryType.note
            : HistoryEntryType.commit,
        author: jsonString(json['author']) ?? '',
        date: parseApiDate(json['date']),
        id: jsonInt(json['id']),
        hash: jsonString(json['hash']),
        title: jsonString(json['title']),
        message: jsonString(json['message']),
        ticket: jsonString(json['ticket']),
        body: jsonString(json['body']),
        tags: jsonStringList(json['tags']),
        reviewDate: parseApiDate(json['reviewDate']),
        filesChanged: jsonInt(json['filesChanged']),
        additions: jsonInt(json['additions']),
        deletions: jsonInt(json['deletions']),
      );
}

/// Someone who changed the file, with their commit count.
class Expert {
  const Expert({required this.author, required this.commits});

  final String author;
  final int commits;

  factory Expert.fromJson(Map<String, dynamic> json) => Expert(
        author: jsonString(json['author']) ?? '',
        commits: jsonInt(json['commits']) ?? 0,
      );
}

/// Response of `GET /history?path=`.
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
        path: jsonString(json['path']) ?? '',
        history:
            jsonObjectList(json['history']).map(HistoryEntry.fromJson).toList(),
        experts:
            jsonObjectList(json['experts']).map(Expert.fromJson).toList(),
      );
}
