import '../../core/formatters.dart';

/// Corpo de `POST /notes`.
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

/// Resposta `201` de `POST /notes`.
class NoteCreated {
  const NoteCreated({required this.id, this.createdAt});

  final String id;
  final DateTime? createdAt;

  factory NoteCreated.fromJson(Map<String, dynamic> json) => NoteCreated(
        id: json['id'].toString(),
        createdAt: parseApiDate(json['createdAt']),
      );
}
