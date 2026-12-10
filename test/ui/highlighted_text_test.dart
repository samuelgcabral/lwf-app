import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:libwiki_app/ui/widgets/highlighted_text.dart';

const _hl = TextStyle(fontWeight: FontWeight.w700);

List<String> _marked(List<TextSpan> spans) =>
    [for (final s in spans) if (s.style == _hl) s.text!];

void main() {
  test('splits the snippet into spans and marks only the term', () {
    final spans = parseMarkedSnippet(
      '…bloqueia novo <mark>agendamento</mark> quando há retorno…',
      highlightStyle: _hl,
    );
    expect(spans.map((s) => s.text), [
      '…bloqueia novo ',
      'agendamento',
      ' quando há retorno…',
    ]);
    expect(_marked(spans), ['agendamento']);
  });

  test('drops other tags and decodes entities', () {
    final spans = parseMarkedSnippet(
      '<b>a</b> &lt;script&gt; <mark>x</mark>',
    );
    final text = spans.map((s) => s.text).join();
    expect(text, 'a <script> x');
    expect(text.contains('<b>'), isFalse);
  });

  test('without <mark>, highlights the query on the client', () {
    final spans = parseMarkedSnippet(
      'Regra de Remarcação: só uma remarcação por consulta.',
      query: 'remarcacao',
      highlightStyle: _hl,
    );
    expect(spans.map((s) => s.text).join(),
        'Regra de Remarcação: só uma remarcação por consulta.');
    expect(_marked(spans), ['Remarcação', 'remarcação']);
  });

  test('with <mark>, the query is ignored', () {
    final spans = parseMarkedSnippet(
      'a <mark>b</mark> c',
      query: 'c',
      highlightStyle: _hl,
    );
    expect(_marked(spans), ['b']);
  });
}
