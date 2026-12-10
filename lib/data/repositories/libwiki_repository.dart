import '../models/history.dart';
import '../models/note_input.dart';
import '../models/related.dart';
import '../models/search_result.dart';

/// Erro já traduzido para uma mensagem curta em português.
/// Na API, vem de `{ "error": "mensagem curta" }`.
class LibwikiException implements Exception {
  const LibwikiException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  @override
  String toString() => 'LibwikiException($statusCode): $message';
}

/// Contrato de acesso a dados. Implementado pelo mock e pela API HTTP.
abstract class LibwikiRepository {
  /// `GET /search?q=`
  Future<List<SearchResult>> search(String query);

  /// `GET /history?path=`
  Future<FileHistory> history(String path);

  /// `GET /related?path=`
  Future<List<RelatedFile>> related(String path);

  /// `POST /notes`
  Future<NoteCreated> createNote(NoteInput input);

  /// Arquivos indexados para o autocomplete de "Arquivos ligados".
  Future<List<String>> suggestFiles(String query);

  /// Quando o índice foi atualizado pela última vez (`null` = desconhecido).
  DateTime? get indexedAt;
}
