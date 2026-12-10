import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:libwiki_app/data/models/note.dart';
import 'package:libwiki_app/data/repositories/http_libwiki_repository.dart';
import 'package:libwiki_app/data/repositories/libwiki_repository.dart';

http.Response _json(Object body, int status) => http.Response.bytes(
      utf8.encode(jsonEncode(body)),
      status,
      headers: {'content-type': 'application/json'},
    );

const _input = NoteInput(
  title: 'T',
  body: 'B',
  files: ['src/A.java'],
  tags: [],
  author: 'Ana',
);

void main() {
  test('search escapes the query and decodes UTF-8', () async {
    late Uri seen;
    final repo = HttpLibwikiRepository(
      apiUrl: 'http://api.test/',
      client: MockClient((req) async {
        seen = req.url;
        return _json({
          'query': 'remarcação',
          'total': 1,
          'results': [
            {'type': 'file', 'title': 'Remarcação.java', 'path': 'a b/R.java'},
          ],
        }, 200);
      }),
    );
    final r = await repo.search('remarcação & cia');
    expect(seen.path, '/search');
    expect(seen.queryParameters['q'], 'remarcação & cia');
    expect(r.results.single.title, 'Remarcação.java');
  });

  test('history sends the path as an escaped query parameter', () async {
    late Uri seen;
    final repo = HttpLibwikiRepository(
      apiUrl: 'http://api.test',
      client: MockClient((req) async {
        seen = req.url;
        return _json({'path': 'src/a b.java', 'history': [], 'experts': []},
            200);
      }),
    );
    await repo.history('src/a b.java');
    expect(seen.queryParameters['path'], 'src/a b.java');
    expect(seen.toString(), isNot(contains(' ')));
  });

  test('POST /notes sends JSON and accepts 201', () async {
    late http.Request seen;
    final repo = HttpLibwikiRepository(
      apiUrl: 'http://api.test',
      client: MockClient((req) async {
        seen = req;
        return _json({'id': 5, 'title': 'T', 'createdAt': '2026-12-10'}, 201);
      }),
    );
    final note = await repo.createNote(_input);
    expect(seen.method, 'POST');
    expect(seen.headers['Content-Type'], startsWith('application/json'));
    expect(jsonDecode(seen.body)['files'], ['src/A.java']);
    expect(note.id, 5);
  });

  test('PUT /notes/{id} returns the note', () async {
    late http.Request seen;
    final repo = HttpLibwikiRepository(
      apiUrl: 'http://api.test',
      client: MockClient((req) async {
        seen = req;
        return _json({'id': 5, 'title': 'Novo'}, 200);
      }),
    );
    final note = await repo.updateNote(5, _input);
    expect(seen.method, 'PUT');
    expect(seen.url.path, '/notes/5');
    expect(note.title, 'Novo');
  });

  group('errors', () {
    Future<LibwikiException> failWith(http.Response response) async {
      final repo = HttpLibwikiRepository(
        apiUrl: 'http://api.test',
        client: MockClient((_) async => response),
      );
      try {
        await repo.search('x');
      } on LibwikiException catch (e) {
        return e;
      }
      fail('expected LibwikiException');
    }

    Map<String, dynamic> body(int status, String mensagem,
            [List<Map<String, String>> campos = const []]) =>
        {
          'timestamp': '2026-12-10T20:00:00',
          'status': status,
          'erro': 'Spring',
          'mensagem': mensagem,
          'campos': campos,
        };

    test('404 shows "mensagem"', () async {
      final e =
          await failWith(_json(body(404, 'Arquivo não encontrado'), 404));
      expect(e.message, 'Arquivo não encontrado');
      expect(e.statusCode, 404);
    });

    test('400 with "campos" gives per-field messages', () async {
      final e = await failWith(_json(
        body(400, 'Validation failed', [
          {'campo': 'body', 'mensagem': 'A explicação é obrigatória.'},
        ]),
        400,
      ));
      expect(e.fieldErrors, {'body': 'A explicação é obrigatória.'});
    });

    test('500 shows the server text, not the Spring message', () async {
      final e = await failWith(
          _json(body(500, 'java.lang.IllegalStateException'), 500));
      expect(e.message, serverErrorMessage);
    });

    test('a non-JSON error body falls back by status', () async {
      final e = await failWith(http.Response('<html>oops</html>', 502));
      expect(e.message, genericErrorMessage);
    });

    test('network failure', () async {
      final repo = HttpLibwikiRepository(
        apiUrl: 'http://api.test',
        client: MockClient((_) async => throw http.ClientException('down')),
      );
      expect(
        repo.search('x'),
        throwsA(isA<LibwikiException>()
            .having((e) => e.message, 'message', connectionErrorMessage)),
      );
    });

    test('timeout', () async {
      final repo = HttpLibwikiRepository(
        apiUrl: 'http://api.test',
        timeout: const Duration(milliseconds: 10),
        client: MockClient((_) => Completer<http.Response>().future),
      );
      expect(
        repo.search('x'),
        throwsA(isA<LibwikiException>()
            .having((e) => e.message, 'message', connectionErrorMessage)),
      );
    });

    test('default timeout is 15 seconds', () {
      expect(HttpLibwikiRepository(apiUrl: 'x').timeout,
          const Duration(seconds: 15));
    });
  });
}
