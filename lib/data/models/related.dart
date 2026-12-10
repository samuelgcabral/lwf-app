import '../../core/formatters.dart';

/// Arquivo que costuma mudar junto (`GET /related`).
/// É só uma pista de impacto: não garante dependência.
class RelatedFile {
  const RelatedFile({required this.path, required this.timesChangedTogether});

  final String path;
  final int timesChangedTogether;

  String get fileName => fileNameOf(path);

  factory RelatedFile.fromJson(Map<String, dynamic> json) => RelatedFile(
        path: json['path'] as String? ?? '',
        timesChangedTogether:
            (json['timesChangedTogether'] as num?)?.toInt() ?? 0,
      );
}
