import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:libwiki_app/app.dart';
import 'package:libwiki_app/core/theme.dart';
import 'package:libwiki_app/data/repositories/libwiki_repository.dart';
import 'package:libwiki_app/data/repositories/mock_libwiki_repository.dart';

/// Pumps the app in a window of [size], with [repository] or, by default,
/// the mock (short latency).
Future<LibwikiRepository> pumpApp(
  WidgetTester tester, {
  String location = '/',
  Size size = const Size(1440, 1000),
  LibwikiRepository? repository,
}) async {
  AppFonts.useGoogleFonts = false;
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  final repo = repository ??
      MockLibwikiRepository(fixedLatency: const Duration(milliseconds: 10));
  await tester.pumpWidget(
    LibWikiApp(repository: repo, initialLocation: location),
  );
  await settle(tester);
  return repo;
}

/// Skeletons animate forever, so `pumpAndSettle` never settles: advance
/// the clock enough for the mock to answer.
Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 6; i++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

/// Scrolls to the target and taps it.
Future<void> tapVisible(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pump();
  await tester.tap(finder);
}
