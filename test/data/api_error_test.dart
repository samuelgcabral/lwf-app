import 'package:flutter_test/flutter_test.dart';
import 'package:libwiki_app/data/repositories/libwiki_repository.dart';

Map<String, dynamic> _body(
  int status,
  String mensagem, [
  List<Map<String, String>> campos = const [],
]) =>
    {
      'timestamp': '2026-12-10T20:00:00',
      'status': status,
      'erro': 'Some Spring Error',
      'mensagem': mensagem,
      'campos': campos,
    };

void main() {
  test('404 shows the body message', () {
    final e = LibwikiException.fromResponse(
        404, _body(404, 'Arquivo não encontrado'));
    expect(e.message, 'Arquivo não encontrado');
    expect(e.statusCode, 404);
  });

  test('404 without a message falls back to the generic text', () {
    final e = LibwikiException.fromResponse(404, _body(404, ' '));
    expect(e.message, genericErrorMessage);
  });

  test('400 with fields maps each message to its field', () {
    final e = LibwikiException.fromResponse(
      400,
      _body(400, 'Validation failed for object noteRequest', [
        {'campo': 'title', 'mensagem': 'O título é obrigatório.'},
        {'campo': 'author', 'mensagem': 'O autor é obrigatório.'},
      ]),
    );
    expect(e.message, fieldErrorsMessage);
    expect(e.fieldErrors, {
      'title': 'O título é obrigatório.',
      'author': 'O autor é obrigatório.',
    });
  });

  test('400 without fields never shows the Spring message', () {
    final e = LibwikiException.fromResponse(
        400, _body(400, 'Required request parameter q is not present'));
    expect(e.message, genericErrorMessage);
    expect(e.fieldErrors, isEmpty);
  });

  test('500 shows the server error text, never the Spring message', () {
    final e = LibwikiException.fromResponse(
        500, _body(500, 'java.lang.NullPointerException'));
    expect(e.message, serverErrorMessage);
    expect(e.message, 'Erro no servidor. Tente de novo em instantes.');
  });

  test('other statuses show the generic text', () {
    for (final status in [401, 403, 409, 502, 503]) {
      final e = LibwikiException.fromResponse(
          status, _body(status, 'technical detail'));
      expect(e.message, genericErrorMessage, reason: '$status');
    }
  });

  test('tolerates a missing or malformed body', () {
    expect(LibwikiException.fromResponse(500, null).message,
        serverErrorMessage);
    expect(LibwikiException.fromResponse(404, '<html>').message,
        genericErrorMessage);
    expect(
      LibwikiException.fromResponse(400, {'campos': 'x'}).message,
      genericErrorMessage,
    );
  });

  test('connection errors', () {
    const e = LibwikiException.connection();
    expect(e.message, 'Sem conexão com o servidor.');
    expect(e.statusCode, isNull);
  });
}
