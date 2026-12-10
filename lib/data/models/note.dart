import '../../core/formatters.dart';

/// Body of `POST /notes` and `PUT /notes/{id}`.
class NoteInput {
  const NoteInput({
    required this.title,
    required this.body,
    required this.files,
    required this.tags,
    required this.author,
    this.reviewDate,
  });

  final String title;
  final String body;
  final List<String> files;
  final List<String> tags;
  final String author;
  final DateTime? reviewDate;

  Map<String, dynamic> toJson() => {
        'title': title,
        'body': body,
        'files': files,
        'tags': tags,
        'author': author,
        'reviewDate': reviewDate == null ? null : toApiDate(reviewDate!),
      };
}

/// Full note, as returned by `POST /notes` and `PUT /notes/{id}`.
class Note {
  const Note({
    required this.id,
    required this.title,
    required this.body,
    required this.files,
    required this.tags,
    required this.author,
    this.reviewDate,
    this.createdAt,
  });

  /// `null` only if the API omits it, which the contract allows.
  final int? id;
  final String title;
  final String body;
  final List<String> files;
  final List<String> tags;
  final String author;
  final DateTime? reviewDate;

  /// Date only (yyyy-MM-dd).
  final DateTime? createdAt;

  factory Note.fromJson(Map<String, dynamic> json) => Note(
        id: jsonInt(json['id']),
        title: jsonString(json['title']) ?? '',
        body: jsonString(json['body']) ?? '',
        files: jsonStringList(json['files']),
        tags: jsonStringList(json['tags']),
        author: jsonString(json['author']) ?? '',
        reviewDate: parseApiDate(json['reviewDate']),
        createdAt: parseApiDate(json['createdAt']),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'body': body,
        'files': files,
        'tags': tags,
        'author': author,
        'reviewDate': reviewDate == null ? null : toApiDate(reviewDate!),
        'createdAt': createdAt == null ? null : toApiDate(createdAt!),
      };
}
