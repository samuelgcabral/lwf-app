import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:libwiki_app/ui/widgets/result_card.dart';

import '../helpers.dart';

void main() {
  testWidgets('shows results, counts and paging', (tester) async {
    await pumpApp(tester, location: '/?q=agendamento');

    expect(find.text('47 resultados para “agendamento”'), findsOneWidget);
    expect(find.byType(ResultCard), findsNWidgets(8));
    expect(find.text('Mostrando 8 de 47'), findsOneWidget);

    await tapVisible(tester, find.text('Carregar mais resultados'));
    await tester.pump();
    expect(find.text('Mostrando 16 de 47'), findsOneWidget);
  });

  testWidgets('type filter narrows the results', (tester) async {
    await pumpApp(tester, location: '/?q=agendamento');

    await tapVisible(tester, find.text('Anotações'));
    await tester.pump();
    expect(find.text('8 resultados para “agendamento”'), findsOneWidget);

    await tapVisible(tester, find.text('Limpar filtros'));
    await tester.pump();
    expect(find.text('47 resultados para “agendamento”'), findsOneWidget);
  });

  testWidgets('Enter in the field runs the search', (tester) async {
    await pumpApp(tester);
    expect(find.text('Por onde começar'), findsOneWidget);

    await tester.enterText(find.byType(TextField).first, 'remarcação');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await settle(tester);

    expect(find.textContaining('para “remarcação”'), findsOneWidget);
  });

  testWidgets('empty state', (tester) async {
    await pumpApp(tester, location: '/?q=xyzabc');
    expect(find.text('Nada encontrado'), findsOneWidget);
    expect(find.text('Criar anotação'), findsOneWidget);
  });

  testWidgets('error state with "Tentar de novo"', (tester) async {
    await pumpApp(tester, location: '/?q=erro');
    expect(find.text('Não deu para carregar'), findsOneWidget);
    expect(find.text('Erro no servidor. Tente de novo em instantes.'),
        findsOneWidget);
    expect(find.textContaining('SQL'), findsNothing);
    expect(find.text('Tentar de novo'), findsOneWidget);
  });

  testWidgets('below 900 px the filters move to a drawer', (tester) async {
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

  testWidgets('"Ver histórico do arquivo" opens the file screen',
      (tester) async {
    await pumpApp(tester, location: '/?q=agendamento');

    await tapVisible(tester, find.text('Ver histórico do arquivo').first);
    await settle(tester);

    expect(find.text('Linha do tempo'), findsOneWidget);
    expect(find.text('Voltar aos resultados'), findsOneWidget);
  });

  testWidgets('no connection shows "Sem conexão com o servidor."',
      (tester) async {
    await pumpApp(tester, location: '/?q=offline');
    expect(find.text('Sem conexão com o servidor.'), findsOneWidget);
    expect(find.text('Tentar de novo'), findsOneWidget);
  });
}
