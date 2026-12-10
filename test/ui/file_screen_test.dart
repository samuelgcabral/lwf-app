import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:libwiki_app/core/router.dart';
import 'package:libwiki_app/data/mock/mock_data.dart';
import 'package:libwiki_app/ui/widgets/timeline_item.dart';

import '../helpers.dart';

void main() {
  testWidgets('shows header, timeline and side panels',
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

  testWidgets('the Anotações tab shows only notes', (tester) async {
    await pumpApp(tester, location: Routes.fileWith(svcPath));

    await tapVisible(tester, find.bySemanticsLabel('Anotações, 4'));
    await tester.pump();
    expect(find.byType(TimelineItem), findsNWidgets(4));
    expect(find.text('Regra de cancelamento de agendamento'), findsOneWidget);
  });

  testWidgets('error state', (tester) async {
    await pumpApp(tester, location: Routes.fileWith('src/erro/X.java'));
    expect(
      find.text('Erro no servidor. Tente de novo em instantes.'),
      findsOneWidget,
    );
    expect(find.text('Tentar de novo'), findsOneWidget);
  });

  testWidgets('404 shows the backend message', (tester) async {
    await pumpApp(tester, location: Routes.fileWith('src/nao/Existe.java'));
    expect(find.text('Arquivo não encontrado'), findsOneWidget);
  });

  testWidgets('on a narrow screen the side column moves below', (tester) async {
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
