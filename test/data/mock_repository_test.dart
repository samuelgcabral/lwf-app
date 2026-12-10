import 'package:flutter_test/flutter_test.dart';
import 'package:libwiki_app/core/formatters.dart';
import 'package:libwiki_app/data/mock/mock_data.dart';
import 'package:libwiki_app/data/models/note_input.dart';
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
    test('remove acentos e mantém o comprimento', () {
      const text = 'Anotação de Remarcação';
      expect(normalizeText(text), 'anotacao de remarcacao');
      expect(normalizeText(text).length, text.length);
    });
  });

  group('busca', () {
    test('"agendamento" devolve 47 itens: 28 commits, 11 arquivos, 8 notas',
        () async {
      final results = await repo.search('agendamento');
      int count(ResultType t) => results.where((r) => r.type == t).length;
      expect(results, hasLength(47));
      expect(count(ResultType.commit), 28);
      expect(count(ResultType.file), 11);
      expect(count(ResultType.note), 8);
    });

    test('ignora maiúsculas e acentos', () async {
      final a = await repo.search('REMARCAÇÃO');
      final b = await repo.search('remarcacao');
      expect(a, isNotEmpty);
      expect(a.length, b.length);
    });

    test('envolve o termo com <mark> no trecho', () async {
      final results = await repo.search('agendamento');
      for (final r in results) {
        expect(
          r.snippet.toLowerCase(),
          contains('<mark>agendamento</mark>'),
          reason: r.title,
        );
      }
    });

    test('mark preserva o texto original com acento', () {
      final s = markSnippet('Regra de remarcação', ['remarcacao']);
      expect(s, 'Regra de <mark>remarcação</mark>');
    });

    test('busca por ticket e por autor', () async {
      final byTicket = await repo.search('#128');
      expect(byTicket.first.hash, 'a1b2c3d');
      final byAuthor = await repo.search('Beatriz');
      expect(byAuthor.every((r) => r.type != ResultType.file), isTrue);
      expect(byAuthor, isNotEmpty);
    });

    test('termo sem resultado devolve lista vazia', () async {
      expect(await repo.search('xyzabc'), isEmpty);
    });

    test('"erro" simula falha', () async {
      expect(repo.search('erro'), throwsA(isA<LibwikiException>()));
    });
  });

  group('histórico e relacionados', () {
    test('histórico junta commits e notas, mais recente primeiro', () async {
      final h = await repo.history(svcPath);
      expect(h.commitCount, 17);
      expect(h.noteCount, 4);
      final dates = h.history.map((e) => e.date!).toList();
      for (var i = 1; i < dates.length; i++) {
        expect(dates[i - 1].isBefore(dates[i]), isFalse);
      }
      expect(h.experts.first.author, ana);
    });

    test('relacionados ordenados pela frequência', () async {
      final r = await repo.related(svcPath);
      expect(r.first.path, regraPath);
      expect(r.first.timesChangedTogether, 6);
      expect(r.any((f) => f.path == svcPath), isFalse);
    });

    test('caminho desconhecido devolve histórico vazio', () async {
      final h = await repo.history('src/nao/existe.java');
      expect(h.history, isEmpty);
    });

    test('caminho com "erro" simula falha', () async {
      expect(repo.history('src/erro.java'), throwsA(isA<LibwikiException>()));
    });
  });

  group('criação de nota', () {
    const input = NoteInput(
      title: 'Prazo de devolução de exames',
      body: 'Resultados de exame ficam disponíveis por 90 dias no portal.',
      files: [prontuarioPath],
      tags: ['exames'],
      author: beatriz,
    );

    test('nota criada reaparece na busca e na linha do tempo', () async {
      expect(await repo.search('devolução'), isEmpty);

      final created = await repo.createNote(input);
      expect(created.id, isNotEmpty);

      final results = await repo.search('devolucao');
      expect(results, hasLength(1));
      expect(results.single.type, ResultType.note);
      expect(results.single.id, created.id);

      final h = await repo.history(prontuarioPath);
      expect(h.history.first.title, input.title);
    });

    test('valida campos obrigatórios', () async {
      expect(
        repo.createNote(const NoteInput(
          title: '', body: 'x', files: [svcPath], tags: [], author: ana,
        )),
        throwsA(isA<LibwikiException>()),
      );
    });

    test('título "erro" simula falha ao salvar', () async {
      expect(
        repo.createNote(const NoteInput(
          title: 'Erro', body: 'x', files: [svcPath], tags: [], author: ana,
        )),
        throwsA(isA<LibwikiException>()),
      );
    });
  });
}
