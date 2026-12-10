import '../models/history.dart';
import '../models/note.dart';
import '../models/related.dart';
import '../models/search_result.dart';

/// Shown when the API gives no readable error text.
const genericErrorMessage = 'Não foi possível carregar. Tente de novo.';

/// An error already translated into a short Portuguese message for the UI.
class LibwikiException implements Exception {
  const LibwikiException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  @override
  String toString() => 'LibwikiException($statusCode): $message';
}

/// Data access contract, implemented by the mock and by the HTTP client.
/// Every method throws [LibwikiException] on failure.
abstract class LibwikiRepository {
  /// `GET /search?q=`
  Future<SearchResponse> search(String query);

  /// `GET /history?path=`
  Future<FileHistory> history(String path);

  /// `GET /related?path=`
  Future<List<RelatedFile>> related(String path);

  /// `POST /notes`
  Future<Note> createNote(NoteInput input);

  /// `PUT /notes/{id}`
  Future<Note> updateNote(int id, NoteInput input);
}
