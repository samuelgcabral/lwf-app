import 'package:flutter_test/flutter_test.dart';
import 'package:libwiki_app/ui/widgets/highlighted_text.dart';

void main() {
  test('separa o trecho em spans e marca só o termo', () {
    final spans = parseMarkedSnippet(
      '…bloqueia novo <mark>agendamento</mark> quando há retorno…',
      highlightStyle: null,
    );
    expect(spans.map((s) => s.text), [
      '…bloqueia novo ',
      'agendamento',
      ' quando há retorno…',
    ]);
  });

  test('descarta outras tags e decodifica entidades', () {
    final spans = parseMarkedSnippet(
      '<b>a</b> &lt;script&gt; <mark>x</mark>',
    );
    final text = spans.map((s) => s.text).join();
    expect(text, 'a <script> x');
    expect(text.contains('<b>'), isFalse);
  });
}
