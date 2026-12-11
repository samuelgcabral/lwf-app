import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:libwiki_app/core/config.dart';
import 'package:libwiki_app/core/router.dart';
import 'package:libwiki_app/data/repositories/http_libwiki_repository.dart';

import '../helpers.dart';

/// With the real API: the fixed repository name shows, but none of the
/// sample-data search shortcuts.
void main() {
  HttpLibwikiRepository api() => HttpLibwikiRepository(
        apiUrl: 'http://api.test',
        client: MockClient((_) async => http.Response(
              '{"path":"src/main/java/A.java","history":[],"experts":[]}',
              200,
            )),
      );

  testWidgets('start screen shows the repository but no sample searches',
      (tester) async {
    await pumpApp(tester, repository: api());

    expect(find.text(repoName), findsOneWidget); // navbar pill
    expect(find.text('Por onde começar'), findsOneWidget);
    expect(find.textContaining('#128'), findsNothing);
    expect(find.text('agendamento'), findsNothing);
    expect(find.text('Ana Ribeiro'), findsNothing);
    expect(find.textContaining('nome de um arquivo'), findsOneWidget);
  });

  testWidgets('file page breadcrumb starts with the repository name',
      (tester) async {
    await pumpApp(
      tester,
      repository: api(),
      location: Routes.fileWith('src/main/java/A.java'),
    );
    expect(find.text('$repoName / src / main / java /'), findsOneWidget);
  });

  testWidgets('sample data still shows the demo shortcuts', (tester) async {
    await pumpApp(tester);
    expect(find.text(repoName), findsOneWidget);
    expect(find.text('agendamento'), findsOneWidget);
  });
}
