import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:libwiki_app/core/config.dart';
import 'package:libwiki_app/core/router.dart';
import 'package:libwiki_app/data/repositories/http_libwiki_repository.dart';

import '../helpers.dart';

/// With the real API: repository name and search shortcuts come from
/// core/config.dart, never from the sample data.
void main() {
  late List<Uri> requests;

  HttpLibwikiRepository api() {
    requests = [];
    return HttpLibwikiRepository(
      apiUrl: 'http://api.test',
      client: MockClient((req) async {
        requests.add(req.url);
        final body = req.url.path == '/search'
            ? '{"query":"owner","total":0,"results":[]}'
            : '{"path":"src/main/java/A.java","history":[],"experts":[]}';
        return http.Response(body, 200);
      }),
    );
  }

  testWidgets('start screen shows the configured repository and searches',
      (tester) async {
    await pumpApp(tester, repository: api());

    expect(find.text(repoName), findsOneWidget); // navbar pill
    expect(find.text('Exemplos de busca no histórico do $repoName:'),
        findsOneWidget);
    for (final term in exampleSearches) {
      expect(find.widgetWithText(ActionChip, term), findsOneWidget);
    }
    // Nothing from the sample data.
    expect(find.textContaining('clinica-vet'), findsNothing);
    expect(find.text('agendamento'), findsNothing);
  });

  testWidgets('a shortcut runs that search on the API', (tester) async {
    await pumpApp(tester, repository: api());

    await tapVisible(tester, find.widgetWithText(ActionChip, 'owner'));
    await settle(tester);

    expect(requests.last.path, '/search');
    expect(requests.last.queryParameters['q'], 'owner');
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

  testWidgets('sample data keeps its own name and shortcuts', (tester) async {
    await pumpApp(tester);
    expect(find.text('clinica-vet'), findsOneWidget);
    expect(find.text('agendamento'), findsOneWidget);
    expect(find.text(repoName), findsNothing);
  });
}
