import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:libwiki_app/core/router.dart';
import 'package:libwiki_app/data/repositories/http_libwiki_repository.dart';

import '../helpers.dart';

/// With the real API, nothing from the sample data may show up.
void main() {
  HttpLibwikiRepository api() => HttpLibwikiRepository(
        apiUrl: 'http://api.test',
        client: MockClient((_) async => http.Response(
              '{"path":"src/main/java/A.java","history":[],"experts":[]}',
              200,
            )),
      );

  testWidgets('start screen has no sample repository or searches',
      (tester) async {
    await pumpApp(tester, repository: api());

    expect(find.text('Por onde começar'), findsOneWidget);
    expect(find.textContaining('clinica-vet'), findsNothing);
    expect(find.textContaining('#128'), findsNothing);
    expect(find.text('agendamento'), findsNothing);
    expect(find.text('Ana Ribeiro'), findsNothing);
    expect(find.textContaining('nome de um arquivo'), findsOneWidget);
  });

  testWidgets('file page breadcrumb has no sample repository name',
      (tester) async {
    await pumpApp(
      tester,
      repository: api(),
      location: Routes.fileWith('src/main/java/A.java'),
    );
    expect(find.text('src / main / java /'), findsOneWidget);
    expect(find.textContaining('clinica-vet'), findsNothing);
  });

  testWidgets('sample data still shows the demo shortcuts', (tester) async {
    await pumpApp(tester);
    expect(find.text('clinica-vet'), findsOneWidget);
    expect(find.text('agendamento'), findsOneWidget);
  });
}
