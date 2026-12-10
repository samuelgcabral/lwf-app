import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:libwiki_app/core/router.dart';
import 'package:libwiki_app/data/mock/mock_data.dart';
import 'package:libwiki_app/ui/widgets/timeline_item.dart';

import '../helpers.dart';

void main() {
  testWidgets('mostra cabeçalho, linha do tempo e painéis laterais',
      (tester) async {
    await pumpApp(tester, location: Routes.fileWith(svcPath));

    expect(find.text('AgendamentoService.java'), findsWidgets);
    expect(find.text('17 commits'), findsOneWidget);
    expect(find.text('4 anotações'), findsOneWidget);
    expect(find.text('Quem conhece este arquivo'), findsOneWidget);
    expect(find.text('Costuma mudar junto'), findsOneWidget);
    expect(
      find.text('Pista de impacto: não garante dependência.'),
      findsOneWidget,
    );
    expect(find.byType(TimelineItem), findsNWidgets(10));
    expect(find.text('Carregar commits mais antigos'), findsOneWidget);
  });

  testWidgets('aba Anotações mostra só as notas', (tester) async {
    await pumpApp(tester, location: Routes.fileWith(svcPath));

    await tapVisible(tester, find.bySemanticsLabel('Anotações, 4'));
    await tester.pump();
    expect(find.byType(TimelineItem), findsNWidgets(4));
    expect(find.text('Regra de cancelamento de agendamento'), findsOneWidget);
  });

  testWidgets('estado de erro', (tester) async {
    await pumpApp(tester, location: Routes.fileWith('src/erro/X.java'));
    expect(find.text('Tentar de novo'), findsOneWidget);
  });

  testWidgets('estado vazio', (tester) async {
    await pumpApp(tester, location: Routes.fileWith('src/nao/Existe.java'));
    expect(find.text('Sem histórico ainda'), findsOneWidget);
  });

  testWidgets('em tela estreita a coluna lateral desce', (tester) async {
    await pumpApp(
      tester,
      location: Routes.fileWith(svcPath),
      size: const Size(800, 1400),
    );
    final timeline = tester.getTopLeft(find.text('Linha do tempo'));
    final experts = tester.getTopLeft(find.text('Quem conhece este arquivo'));
    expect(experts.dy, greaterThan(timeline.dy));
    expect(tester.takeException(), isNull);
    expect(find.byType(Scaffold), findsOneWidget);
  });
}
