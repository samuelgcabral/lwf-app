import '../../core/formatters.dart';

/// A file that usually changes together with another (`GET /related`).
/// It is only an impact hint: it does not prove a dependency.
class RelatedFile {
  const RelatedFile({required this.path, required this.timesChangedTogether});

  final String path;
  final int timesChangedTogether;

  String get fileName => fileNameOf(path);

  factory RelatedFile.fromJson(Map<String, dynamic> json) => RelatedFile(
        path: jsonString(json['path']) ?? '',
        timesChangedTogether: jsonInt(json['timesChangedTogether']) ?? 0,
      );

  /// Parses the `GET /related?path=` response: `{ "path", "related": [] }`.
  static List<RelatedFile> listFromResponse(Map<String, dynamic> json) =>
      jsonObjectList(json['related']).map(RelatedFile.fromJson).toList();
}
