import 'package:flutter_test/flutter_test.dart';
import 'package:libwiki_app/core/formatters.dart';
import 'package:libwiki_app/data/mock/mock_data.dart';
import 'package:libwiki_app/data/models/note.dart';
import 'package:libwiki_app/data/models/search_result.dart';
import 'package:libwiki_app/data/repositories/libwiki_repository.dart';
import 'package:libwiki_app/data/repositories/mock_libwiki_repository.dart';

void main() {
  late MockLibwikiRepository repo;

  setUp(() {
    repo = MockLibwikiRepository(
      fixedLatency: Duration.zero,
      clock: () => DateTime(2026, 12, 9, 10),
    );
  });

  group('normalizeText', () {
    test('removes accents and keeps the length', () {
      const text = 'Anotação de Remarcação';
      expect(normalizeText(text), 'anotacao de remarcacao');
      expect(normalizeText(text).length, text.length);
    });
  });

  group('search', () {
    test('"agendamento" returns 47 items: 28 commits, 11 files, 8 notes',
        () async {
      final response = await repo.search('agendamento');
      final results = response.results;
      int count(ResultType t) => results.where((r) => r.type == t).length;
      expect(response.query, 'agendamento');
      expect(response.total, 47);
      expect(results, hasLength(47));
      expect(count(ResultType.commit), 28);
      expect(count(ResultType.file), 11);
      expect(count(ResultType.note), 8);
    });

    test('response has exactly the contract shape', () {
      final json = repo.searchJson('agendamento');
      expect(json.keys, unorderedEquals(['query', 'total', 'results']));
      const itemKeys = [
        'type', 'id', 'title', 'snippet', 'path', 'author', 'date', 'url',
      ];
      final dateFormat = RegExp(r'^\d{4}-\d{2}-\d{2}$');
      for (final item in json['results'] as List) {
        final map = item as Map<String, dynamic>;
        expect(map.keys, unorderedEquals(itemKeys));
        if (map['type'] == 'note') {
          expect(map['id'], isA<int>());
        } else {
          expect(map['id'], isNull);
        }
        if (map['date'] != null) expect(map['date'], matches(dateFormat));
      }
    });

    test('ignores case and accents', () async {
      final a = await repo.search('REMARCAÇÃO');
      final b = await repo.search('remarcacao');
      expect(a.results, isNotEmpty);
      expect(a.total, b.total);
    });

    test('wraps the term with <mark> in the snippet', () async {
      final response = await repo.search('agendamento');
      for (final r in response.results) {
        expect(
          r.snippet.toLowerCase(),
          contains('<mark>agendamento</mark>'),
          reason: r.title,
        );
      }
    });

    test('<mark> keeps the original accented text', () {
      final s = markSnippet('Regra de remarcação', ['remarcacao']);
      expect(s, 'Regra de <mark>remarcação</mark>');
    });

    test('finds by ticket and by author', () async {
      final byTicket = (await repo.search('#128')).results;
      expect(byTicket.first.hash, 'a1b2c3d');
      expect(byTicket.first.ticket, '#128');
      expect(byTicket.first.title, isNot(contains('#128')));
      final byAuthor = (await repo.search('Beatriz')).results;
      expect(byAuthor, isNotEmpty);
    });

    test('a term with no results returns an empty list', () async {
      final response = await repo.search('xyzabc');
      expect(response.results, isEmpty);
      expect(response.total, 0);
    });

    test('"erro" simulates a 500 without leaking the Spring message', () {
      expect(
        repo.search('erro'),
        throwsA(isA<LibwikiException>()
            .having((e) => e.statusCode, 'statusCode', 500)
            .having((e) => e.message, 'message', serverErrorMessage)),
      );
    });

    test('"offline" simulates no connection', () {
      expect(
        repo.search('offline'),
        throwsA(isA<LibwikiException>()
            .having((e) => e.message, 'message', connectionErrorMessage)),
      );
    });
  });

  group('history and related', () {
    test('history merges commits and notes, most recent first', () async {
      final h = await repo.history(svcPath);
      expect(h.commitCount, 17);
      expect(h.noteCount, 4);
      final dates = h.history.map((e) => e.date!).toList();
      for (var i = 1; i < dates.length; i++) {
        expect(dates[i - 1].isBefore(dates[i]), isFalse);
      }
      expect(h.experts.first.author, ana);
      expect(h.notes.every((n) => n.id != null && n.title != null), isTrue);
      expect(h.commits.every((c) => c.hash != null && c.message != null),
          isTrue);
    });

    test('history entries share one shape', () {
      final json = repo.historyJson(svcPath);
      const keys = [
        'type', 'hash', 'id', 'author', 'date', 'message', 'ticket', 'title',
      ];
      for (final e in json['history'] as List) {
        expect((e as Map).keys, unorderedEquals(keys));
      }
    });

    test('related files are sorted by frequency', () async {
      final r = await repo.related(svcPath);
      expect(r.first.path, regraPath);
      expect(r.first.timesChangedTogether, 6);
      expect(r.any((f) => f.path == svcPath), isFalse);
    });

    test('an unknown path gives 404 "Arquivo não encontrado"', () async {
      final notFound = isA<LibwikiException>()
          .having((e) => e.statusCode, 'statusCode', 404)
          .having((e) => e.message, 'message', 'Arquivo não encontrado');
      expect(repo.history('src/nao/existe.java'), throwsA(notFound));
      expect(repo.related('src/nao/existe.java'), throwsA(notFound));
    });

    test('a path known only from a note is found', () async {
      await repo.createNote(const NoteInput(
        title: 'T', body: 'B', files: ['src/Novo.java'], tags: [],
        author: ana,
      ));
      final h = await repo.history('src/Novo.java');
      expect(h.noteCount, 1);
    });

    test('a path with "erro" simulates a 500', () async {
      expect(
        repo.history('src/erro.java'),
        throwsA(isA<LibwikiException>()
            .having((e) => e.message, 'message', serverErrorMessage)),
      );
    });

    test('error bodies use the backend format', () {
      final body = repo.errorJson(400, 'Validation failed',
          campos: const [(campo: 'title', mensagem: 'Obrigatório.')]);
      expect(body.keys, unorderedEquals(
          ['timestamp', 'status', 'erro', 'mensagem', 'campos']));
      expect(body['campos'], [
        {'campo': 'title', 'mensagem': 'Obrigatório.'},
      ]);
    });
  });

  group('notes', () {
    const input = NoteInput(
      title: 'Prazo de devolução de exames',
      body: 'Resultados de exame ficam disponíveis por 90 dias no portal.',
      files: [prontuarioPath],
      tags: ['exames'],
      author: beatriz,
    );

    test('POST returns the full note', () async {
      final note = await repo.createNote(input);
      expect(note.id, isA<int>());
      expect(note.title, input.title);
      expect(note.body, input.body);
      expect(note.files, input.files);
      expect(note.tags, input.tags);
      expect(note.author, beatriz);
      expect(note.createdAt, DateTime(2026, 12, 9));
    });

    test('a created note shows up in search and in the timeline', () async {
      expect((await repo.search('devolução')).results, isEmpty);

      final created = await repo.createNote(input);

      final results = (await repo.search('devolucao')).results;
      expect(results, hasLength(1));
      expect(results.single.type, ResultType.note);
      expect(results.single.id, created.id);

      final h = await repo.history(prontuarioPath);
      expect(h.history.first.title, input.title);
      expect(h.history.first.id, created.id);
    });

    test('an edited note shows up updated in search and timeline', () async {
      final created = await repo.createNote(input);
      final updated = await repo.updateNote(
        created.id!,
        const NoteInput(
          title: 'Prazo de retirada de laudos',
          body: 'Laudos ficam disponíveis por 120 dias no portal.',
          files: [prontuarioPath, consultaPath],
          tags: ['exames', 'laudos'],
          author: beatriz,
        ),
      );
      expect(updated.id, created.id);
      expect(updated.createdAt, created.createdAt);

      expect((await repo.search('devolucao')).results, isEmpty);
      final results = (await repo.search('laudos')).results
          .where((r) => r.type == ResultType.note)
          .toList();
      expect(results.single.id, created.id);
      expect(results.single.title, 'Prazo de retirada de laudos');

      final h = await repo.history(consultaPath);
      expect(h.notes.map((n) => n.id), contains(created.id));
    });

    test('editing an unknown note fails with 404', () async {
      expect(
        repo.updateNote(9999, input),
        throwsA(isA<LibwikiException>()
            .having((e) => e.statusCode, 'statusCode', 404)),
      );
    });

    test('missing required fields give a 400 with one message per field',
        () async {
      expect(
        repo.createNote(const NoteInput(
          title: '', body: ' ', files: [svcPath], tags: [], author: ana,
        )),
        throwsA(isA<LibwikiException>()
            .having((e) => e.statusCode, 'statusCode', 400)
            .having((e) => e.message, 'message', fieldErrorsMessage)
            .having((e) => e.fieldErrors.keys, 'fields', ['title', 'body'])),
      );
    });

    test('title "erro400" simulates server-side field errors', () async {
      expect(
        repo.createNote(const NoteInput(
          title: 'erro400', body: 'x', files: [svcPath], tags: [], author: ana,
        )),
        throwsA(isA<LibwikiException>().having(
            (e) => e.fieldErrors.keys, 'fields', ['title', 'author'])),
      );
    });

    test('title "erro" simulates a 500 on save', () async {
      expect(
        repo.createNote(const NoteInput(
          title: 'Erro', body: 'x', files: [svcPath], tags: [], author: ana,
        )),
        throwsA(isA<LibwikiException>()
            .having((e) => e.message, 'message', serverErrorMessage)),
      );
    });
  });
}
