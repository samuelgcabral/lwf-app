import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:libwiki_app/app.dart';
import 'package:libwiki_app/core/theme.dart';
import 'package:libwiki_app/data/repositories/mock_libwiki_repository.dart';

/// Sobe o app com o mock (latência curta) numa janela do tamanho pedido.
Future<MockLibwikiRepository> pumpApp(
  WidgetTester tester, {
  String location = '/',
  Size size = const Size(1440, 1000),
}) async {
  AppFonts.useGoogleFonts = false;
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  final repo = MockLibwikiRepository(
    fixedLatency: const Duration(milliseconds: 10),
  );
  await tester.pumpWidget(
    LibWikiApp(repository: repo, initialLocation: location),
  );
  await settle(tester);
  return repo;
}

/// Os esqueletos animam para sempre, então `pumpAndSettle` não serve:
/// avançamos o relógio o bastante para o mock responder.
Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 6; i++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

/// Rola até o alvo e toca nele.
Future<void> tapVisible(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pump();
  await tester.tap(finder);
}
