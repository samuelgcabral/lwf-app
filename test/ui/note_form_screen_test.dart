import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:libwiki_app/core/router.dart';
import 'package:libwiki_app/data/mock/mock_data.dart';

import '../helpers.dart';

Finder _field(String hint) => find.widgetWithText(TextField, hint);

FilledButton _saveButton(WidgetTester tester) => tester.widget<FilledButton>(
      find.ancestor(
        of: find.text('Salvar anotação'),
        matching: find.byType(FilledButton),
      ),
    );

void main() {
  testWidgets('salvar fica desabilitado até preencher o obrigatório',
      (tester) async {
    await pumpApp(tester, location: Routes.newNote(svcPath));

    expect(find.text('AgendamentoService.java'), findsWidgets);
    expect(_saveButton(tester).onPressed, isNull);
    expect(find.textContaining('Falta preencher'), findsOneWidget);

    await tester.enterText(
        _field('Ex.: Regra de cancelamento de agendamento'), 'Teste');
    await tester.pump();
    expect(_saveButton(tester).onPressed, isNull);
  });

  testWidgets('mostra erro de validação ao apagar um campo', (tester) async {
    await pumpApp(tester, location: Routes.newNote());

    final title = _field('Ex.: Regra de cancelamento de agendamento');
    await tester.enterText(title, 'x');
    await tester.enterText(title, '');
    await tester.pump();
    expect(find.text('Informe um título.'), findsOneWidget);
  });

  testWidgets('prévia acompanha a digitação', (tester) async {
    await pumpApp(tester, location: Routes.newNote(svcPath));

    await tester.enterText(
      _field('Ex.: Regra de cancelamento de agendamento'),
      'Horário de almoço da recepção',
    );
    await tester.pump();
    // Uma vez no campo, outra na prévia.
    expect(find.text('Horário de almoço da recepção'), findsNWidgets(2));
  });

  testWidgets('salva e volta para o arquivo com a nota na linha do tempo',
      (tester) async {
    await pumpApp(tester, location: Routes.newNote(svcPath));

    await tester.enterText(
      _field('Ex.: Regra de cancelamento de agendamento'),
      'Recepção confirma encaixes por telefone',
    );
    await tester.enterText(
      _field('O que a regra diz e, principalmente, por quê.'),
      'Encaixes de emergência só valem depois da ligação da recepção.',
    );
    await tester.enterText(_field('Seu nome'), 'Beatriz Lima');
    await tester.pump();
    expect(_saveButton(tester).onPressed, isNotNull);

    await tapVisible(tester, find.text('Salvar anotação'));
    await settle(tester);
    await settle(tester);

    expect(find.text('Linha do tempo'), findsOneWidget);
    expect(find.text('Recepção confirma encaixes por telefone'),
        findsOneWidget);
    expect(find.textContaining('Anotação salva'), findsOneWidget);
  });

  testWidgets('erro ao salvar mantém o formulário', (tester) async {
    await pumpApp(tester, location: Routes.newNote(svcPath));

    await tester.enterText(
        _field('Ex.: Regra de cancelamento de agendamento'), 'erro');
    await tester.enterText(
        _field('O que a regra diz e, principalmente, por quê.'), 'texto');
    await tester.enterText(_field('Seu nome'), 'Ana Ribeiro');
    await tester.pump();

    await tapVisible(tester, find.text('Salvar anotação'));
    await settle(tester);

    expect(find.text('Falha simulada ao salvar a anotação.'), findsOneWidget);
    expect(find.text('Nova anotação'), findsWidgets);
  });
}
