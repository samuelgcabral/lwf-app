import 'package:flutter_test/flutter_test.dart';
import 'package:libwiki_app/data/models/history.dart';
import 'package:libwiki_app/data/models/note.dart';
import 'package:libwiki_app/data/models/related.dart';
import 'package:libwiki_app/data/models/search_result.dart';

void main() {
  group('SearchResponse', () {
    test('parses the contract shape', () {
      final r = SearchResponse.fromJson({
        'query': 'agendamento',
        'total': 47,
        'results': [
          {
            'type': 'note',
            'id': 3,
            'title': 'Regra de cancelamento',
            'snippet': 'Cancelar o <mark>agendamento</mark>...',
            'path': 'src/A.java',
            'author': 'Ana Ribeiro',
            'date': '2026-02-10',
            'url': null,
          },
          {
            'type': 'commit',
            'id': null,
            'title': 'Limita agendamentos online (#206)',
            'snippet': '...',
            'path': 'src/B.java',
            'author': 'Carlos Menezes',
            'date': '2026-11-02',
            'url': 'https://git.example/repo/commit/8e7d6c5',
          },
        ],
      });
      expect(r.query, 'agendamento');
      expect(r.total, 47);
      final note = r.results[0];
      expect(note.type, ResultType.note);
      expect(note.id, 3);
      expect(note.date, DateTime(2026, 2, 10));
      expect(note.noteReviewDate, DateTime(2026, 2, 10));

      final commit = r.results[1];
      expect(commit.type, ResultType.commit);
      expect(commit.ticket, '#206');
      expect(commit.title, 'Limita agendamentos online');
      expect(commit.hash, '8e7d6c5');
    });

    test('accepts null in every field', () {
      final r = SearchResponse.fromJson({
        'query': null,
        'total': null,
        'results': [
          {
            'type': null,
            'id': null,
            'title': null,
            'snippet': null,
            'path': null,
            'author': null,
            'date': null,
            'url': null,
          },
        ],
      });
      expect(r.query, '');
      expect(r.total, 1); // falls back to the list length
      final item = r.results.single;
      expect(item.title, '');
      expect(item.snippet, '');
      expect(item.date, isNull);
      expect(item.id, isNull);
    });

    test('accepts a missing results list and invalid dates', () {
      expect(SearchResponse.fromJson({}).results, isEmpty);
      final item = SearchResult.fromJson({'type': 'file', 'date': 'ontem'});
      expect(item.type, ResultType.file);
      expect(item.date, isNull);
    });
  });

  group('FileHistory', () {
    test('parses commits and notes from the single entry shape', () {
      final h = FileHistory.fromJson({
        'path': 'src/A.java',
        'history': [
          {
            'type': 'note',
            'hash': null,
            'id': 7,
            'author': 'Ana Ribeiro',
            'date': '2026-03-01',
            'message': null,
            'ticket': null,
            'title': 'Por que o retorno é gratuito',
          },
          {
            'type': 'commit',
            'hash': 'f3a9c21',
            'id': null,
            'author': 'Carlos Menezes',
            'date': '2026-02-01',
            'message': 'Ajusta regra',
            'ticket': '#214',
            'title': null,
          },
        ],
        'experts': [
          {'author': 'Carlos Menezes', 'commits': 12},
          {'author': null, 'commits': null},
        ],
      });
      expect(h.path, 'src/A.java');
      expect(h.noteCount, 1);
      expect(h.commitCount, 1);
      final note = h.history[0];
      expect(note.isNote, isTrue);
      expect(note.id, 7);
      expect(note.headline, 'Por que o retorno é gratuito');
      final commit = h.history[1];
      expect(commit.hash, 'f3a9c21');
      expect(commit.ticket, '#214');
      expect(commit.headline, 'Ajusta regra');
      expect(h.experts.first.commits, 12);
      expect(h.experts.last.author, '');
      expect(h.experts.last.commits, 0);
      expect(h.lastChange, DateTime(2026, 2, 1));
    });

    test('accepts null lists', () {
      final h = FileHistory.fromJson({
        'path': null,
        'history': null,
        'experts': null,
      });
      expect(h.history, isEmpty);
      expect(h.experts, isEmpty);
      expect(h.lastChange, isNull);
    });
  });

  test('RelatedFile parses the /related response', () {
    final list = RelatedFile.listFromResponse({
      'path': 'src/A.java',
      'related': [
        {'path': 'src/B.java', 'timesChangedTogether': 6},
        {'path': null, 'timesChangedTogether': null},
      ],
    });
    expect(list.first.fileName, 'B.java');
    expect(list.first.timesChangedTogether, 6);
    expect(list.last.timesChangedTogether, 0);
  });

  group('Note', () {
    test('parses the full note returned by POST and PUT', () {
      final n = Note.fromJson({
        'id': 12,
        'title': 'T',
        'body': 'B',
        'files': ['src/A.java'],
        'tags': ['regras'],
        'author': 'Beatriz Lima',
        'reviewDate': '2027-01-15',
        'createdAt': '2026-12-10',
      });
      expect(n.id, 12);
      expect(n.files, ['src/A.java']);
      expect(n.reviewDate, DateTime(2027, 1, 15));
      expect(n.createdAt, DateTime(2026, 12, 10));
    });

    test('accepts null fields', () {
      final n = Note.fromJson({
        'id': null,
        'title': null,
        'body': null,
        'files': null,
        'tags': null,
        'author': null,
        'reviewDate': null,
        'createdAt': null,
      });
      expect(n.id, isNull);
      expect(n.files, isEmpty);
      expect(n.createdAt, isNull);
    });

    test('NoteInput serializes dates as yyyy-MM-dd', () {
      final json = NoteInput(
        title: 'T',
        body: 'B',
        files: const ['src/A.java'],
        tags: const [],
        author: 'Ana',
        reviewDate: DateTime(2027, 3, 5),
      ).toJson();
      expect(json['reviewDate'], '2027-03-05');
      expect(json.keys, unorderedEquals(
          ['title', 'body', 'files', 'tags', 'author', 'reviewDate']));
    });
  });
}
