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
  testWidgets('save stays disabled until the required fields are filled',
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

  testWidgets('shows a validation error when a field is cleared', (tester) async {
    await pumpApp(tester, location: Routes.newNote());

    final title = _field('Ex.: Regra de cancelamento de agendamento');
    await tester.enterText(title, 'x');
    await tester.enterText(title, '');
    await tester.pump();
    expect(find.text('Informe um título.'), findsOneWidget);
  });

  testWidgets('the preview follows typing', (tester) async {
    await pumpApp(tester, location: Routes.newNote(svcPath));

    await tester.enterText(
      _field('Ex.: Regra de cancelamento de agendamento'),
      'Horário de almoço da recepção',
    );
    await tester.pump();
    // Once in the field, once in the preview.
    expect(find.text('Horário de almoço da recepção'), findsNWidgets(2));
  });

  testWidgets('saves and returns to the file with the note in the timeline',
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

  testWidgets('a save error keeps the form', (tester) async {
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

  testWidgets('Enter adds a free-typed file path as a chip', (tester) async {
    await pumpApp(tester, location: Routes.newNote());

    final files = _field('+ Adicionar arquivo');
    await tester.enterText(files, 'src/main/java/clinica/Novo.java');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pump();

    expect(find.text('Novo.java'), findsWidgets);
    expect(find.text('Ligue a anotação a pelo menos um arquivo.'),
        findsNothing);
  });
}
