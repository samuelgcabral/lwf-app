import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:libwiki_app/ui/widgets/result_card.dart';

import '../helpers.dart';

void main() {
  testWidgets('mostra resultados, contagens e paginação', (tester) async {
    await pumpApp(tester, location: '/?q=agendamento');

    expect(find.text('47 resultados para “agendamento”'), findsOneWidget);
    expect(find.byType(ResultCard), findsNWidgets(8));
    expect(find.text('Mostrando 8 de 47'), findsOneWidget);

    await tapVisible(tester, find.text('Carregar mais resultados'));
    await tester.pump();
    expect(find.text('Mostrando 16 de 47'), findsOneWidget);
  });

  testWidgets('filtro de tipo reduz os resultados', (tester) async {
    await pumpApp(tester, location: '/?q=agendamento');

    await tapVisible(tester, find.text('Anotações'));
    await tester.pump();
    expect(find.text('8 resultados para “agendamento”'), findsOneWidget);

    await tapVisible(tester, find.text('Limpar filtros'));
    await tester.pump();
    expect(find.text('47 resultados para “agendamento”'), findsOneWidget);
  });

  testWidgets('Enter no campo faz a busca', (tester) async {
    await pumpApp(tester);
    expect(find.text('Por onde começar'), findsOneWidget);

    await tester.enterText(find.byType(TextField).first, 'remarcação');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await settle(tester);

    expect(find.textContaining('para “remarcação”'), findsOneWidget);
  });

  testWidgets('estado vazio', (tester) async {
    await pumpApp(tester, location: '/?q=xyzabc');
    expect(find.text('Nada encontrado'), findsOneWidget);
    expect(find.text('Criar anotação'), findsOneWidget);
  });

  testWidgets('estado de erro com "Tentar de novo"', (tester) async {
    await pumpApp(tester, location: '/?q=erro');
    expect(find.text('Não deu para carregar'), findsOneWidget);
    expect(find.text('Tentar de novo'), findsOneWidget);
  });

  testWidgets('abaixo de 900 px os filtros ficam numa gaveta', (tester) async {
    await pumpApp(
      tester,
      location: '/?q=agendamento',
      size: const Size(800, 1200),
    );
    expect(find.text('Filtrar resultados'), findsOneWidget);

    await tester.tap(find.text('Filtrar resultados'));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(Drawer), findsOneWidget);
  });

  testWidgets('"Ver histórico do arquivo" abre a tela do arquivo',
      (tester) async {
    await pumpApp(tester, location: '/?q=agendamento');

    await tapVisible(tester, find.text('Ver histórico do arquivo').first);
    await settle(tester);

    expect(find.text('Linha do tempo'), findsOneWidget);
    expect(find.text('Voltar aos resultados'), findsOneWidget);
  });
}
