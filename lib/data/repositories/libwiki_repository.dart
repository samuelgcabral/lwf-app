import '../models/history.dart';
import '../models/note.dart';
import '../models/related.dart';
import '../models/search_result.dart';

/// Shown for any error without a more specific rule.
const genericErrorMessage = 'Não foi possível carregar. Tente de novo.';

/// Shown for HTTP 500.
const serverErrorMessage = 'Erro no servidor. Tente de novo em instantes.';

/// Shown for network failures and timeouts.
const connectionErrorMessage = 'Sem conexão com o servidor.';

/// Shown for a 400 that lists invalid fields.
const fieldErrorsMessage = 'Corrija os campos destacados.';

/// An error already translated into a short Portuguese message for the UI.
class LibwikiException implements Exception {
  const LibwikiException(
    this.message, {
    this.statusCode,
    this.fieldErrors = const {},
  });

  /// Translates the backend error body:
  /// `{ timestamp, status, erro, mensagem, campos: [{ campo, mensagem }] }`.
  ///
  /// - 404: the body's `mensagem` (e.g. "Arquivo não encontrado").
  /// - 400 with `campos`: one message per field, in [fieldErrors].
  /// - 500: [serverErrorMessage]; anything else: [genericErrorMessage].
  ///
  /// Spring's technical texts (`erro`, other `mensagem`s) are never shown.
  factory LibwikiException.fromResponse(int status, Object? body) {
    final json = body is Map ? body : const {};
    // Trust the HTTP status; the body's `status` only fills in if needed.
    final code = status > 0 ? status : (json['status'] as num?)?.toInt() ?? 0;

    if (code == 404) {
      final mensagem = json['mensagem'];
      return LibwikiException(
        mensagem is String && mensagem.trim().isNotEmpty
            ? mensagem.trim()
            : genericErrorMessage,
        statusCode: code,
      );
    }

    if (code == 400) {
      final fields = <String, String>{};
      final campos = json['campos'];
      if (campos is List) {
        for (final c in campos.whereType<Map>()) {
          final campo = c['campo'];
          final mensagem = c['mensagem'];
          if (campo is String && mensagem is String && mensagem.isNotEmpty) {
            fields.putIfAbsent(campo, () => mensagem);
          }
        }
      }
      if (fields.isNotEmpty) {
        return LibwikiException(
          fieldErrorsMessage,
          statusCode: code,
          fieldErrors: fields,
        );
      }
    }

    return LibwikiException(
      code == 500 ? serverErrorMessage : genericErrorMessage,
      statusCode: code,
    );
  }

  /// Network failure or timeout: there is no response.
  const LibwikiException.connection()
      : message = connectionErrorMessage,
        statusCode = null,
        fieldErrors = const {};

  final String message;
  final int? statusCode;

  /// Field name (`title`, `body`, `author`...) to its message, from a 400.
  final Map<String, String> fieldErrors;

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
