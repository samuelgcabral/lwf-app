import 'package:flutter_test/flutter_test.dart';
import 'package:libwiki_app/state/session_paths.dart';

void main() {
  test('suggests seen paths, accent-insensitive, most recent first', () {
    final paths = SessionPaths()
      ..add('src/Agendamento.java')
      ..add('src/RemarcacaoService.java')
      ..add('src/AgendamentoDTO.java');
    expect(paths.suggest('AGEND'),
        ['src/AgendamentoDTO.java', 'src/Agendamento.java']);
    expect(paths.suggest('remarcação'), ['src/RemarcacaoService.java']);
    expect(paths.suggest(''), isEmpty);
  });

  test('excludes already chosen paths and ignores blanks', () {
    final paths = SessionPaths()
      ..addAll(['src/A.java', null, '  ', 'src/AB.java']);
    expect(paths.all, hasLength(2));
    expect(paths.suggest('a', exclude: {'src/A.java'}), ['src/AB.java']);
  });

  test('keeps a known url and falls back otherwise', () {
    final paths = SessionPaths(fallbackUrl: (p) => 'fallback/$p')
      ..add('src/A.java', url: 'https://git/A')
      ..add('src/A.java'); // seen again without url
    expect(paths.urlFor('src/A.java'), 'https://git/A');
    expect(paths.urlFor('src/B.java'), 'fallback/src/B.java');
    expect(SessionPaths().urlFor('src/B.java'), isNull);
  });
}
