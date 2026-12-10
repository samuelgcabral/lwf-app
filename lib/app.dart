import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'core/config.dart';
import 'core/router.dart';
import 'core/theme.dart';
import 'data/repositories/http_libwiki_repository.dart';
import 'data/repositories/libwiki_repository.dart';
import 'data/repositories/mock_libwiki_repository.dart';
import 'state/search_provider.dart';

/// Escolhe a fonte de dados conforme `useMock` (core/config.dart).
LibwikiRepository createRepository() => useMock
    ? MockLibwikiRepository()
    : HttpLibwikiRepository(baseUrl: baseUrl);

class LibWikiApp extends StatefulWidget {
  const LibWikiApp({super.key, this.repository, this.initialLocation});

  /// Injetável nos testes. Padrão: [createRepository].
  final LibwikiRepository? repository;
  final String? initialLocation;

  @override
  State<LibWikiApp> createState() => _LibWikiAppState();
}

class _LibWikiAppState extends State<LibWikiApp> {
  late final LibwikiRepository _repo =
      widget.repository ?? createRepository();
  late final GoRouter _router = createRouter(
    initialLocation: widget.initialLocation ?? Routes.search,
  );

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider<LibwikiRepository>.value(value: _repo),
        ChangeNotifierProvider(create: (_) => SearchProvider(_repo)),
      ],
      child: MaterialApp.router(
        title: 'LibWiki',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light(),
        routerConfig: _router,
        locale: const Locale('pt', 'BR'),
        supportedLocales: const [Locale('pt', 'BR')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
      ),
    );
  }
}
